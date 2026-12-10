function data = getNeuralTurnHandDir(data, varargin)
%GETNEURALTURNHANDDIR at every neural turn, the direction decoded from the
% neural state and four candidate hand directions (hypotheses H1-H4).
%
% data = getNeuralTurnHandDir(data)
% data = getNeuralTurnHandDir(data, 'Turns', 'synced', 'SyncWin', 0.06, ...
%                             'HandLag', 0, 'InitBins', 3, 'MinDist', 0.2, 'MinDistInit', 0.05)
%
% On every trial iTrial, within the movement period (onset of target 2,
% data.targon_t(:, 2), to the time the last target is reached,
% data.targreached_t(:, nReach+1)):
% 1) TURNS. The neural turns of the period (data.neural_turnId_singleTrial):
%    'Turns' = 'all'    -> all of them
%    'Turns' = 'synced' -> only those synchronized with a hand turn
%                (data.hand_turnId_singleTrial) within +/- 'SyncWin': pairs
%                accepted from the smallest lag up, one to one (as in
%                getSegmentGeometry). The neural turn at movement onset,
%                which has no hand turn, is then left out.
%    The selected turns cut the hand path into segments (turn k -> turn
%    k+1). Hand times are shifted by 'HandLag' (0 = the neural turn times).
% 2) NEURAL direction at turn k: data.neural_dir (deg, reach angle of the
%    closest manifold point).
% 3) HAND directions at turn k (from data.hand_x, data.hand_y), with P(k) =
%    hand position at turn k:
%    H1 startEnd : from P(k) to P(k+1), the hand position at the next turn
%    H2 initial  : average hand direction over the 'InitBins' neural bins
%                  (20 ms) following the turn: direction of the hand
%                  displacement in each bin, averaged on the circle (mean of
%                  the unit vectors)
%    H3 center   : from P(k) to the center of a circle fitted to the two
%                  segments joined at turn k (hand path from turn k-1 to turn
%                  k+1, positions every 10 ms, least squares)
%    H4 tangent  : tangent of that circle at P(k), i.e. perpendicular to H3,
%                  oriented in the direction of travel (from P(k-1) to P(k+1))
%    H3 and H4 need the previous and the next turn; H1 the next turn.
%    A direction is NaN when the hand moves less than 'MinDist' cm (H1, and
%    path of H3-H4), or less than 'MinDistInit' cm over the InitBins bins (H2:
%    the hand is slow right after a turn).
%
% OPTIONS (name-value):
% - 'Turns'    : 'all' (default) or 'synced'
% - 'SyncWin'  : (s) max |neural turn - hand turn| for 'synced' (default 0.06)
% - 'HandLag'  : (s) delay of the hand relative to the neural turns (default 0)
% - 'InitBins' : number of 20-ms bins of H2 (default 3)
% - 'MinDist'  : (cm) smallest hand displacement for H1, H3, H4 (default 0.2)
% - 'MinDistInit' : (cm) smallest hand displacement over the InitBins bins for H2 (default 0.05)
%
% REQUIRES: data.neural_turnId_singleTrial, data.hand_turnId_singleTrial
%           (getNeuralTurns), data.neural_dir (getNeuralDirection),
%           data.neural_t, data.neural_wbin, data.hand_x, data.hand_y,
%           data.behav_t, data.targon_t, data.targreached_t, data.nReach
% ADDS data.turnHandDir with the parameters (params) and vectors, one
% element per selected neural turn:
% - trial, t, tPrev, tNext : trial, time of the turn, of the previous and of
%                            the next selected turn (s; NaN if none)
% - lagHand                : neural turn - synchronized hand turn (s, 'synced' only)
% - neuralDir              : decoded direction (deg, 0-359)
% - startEnd, initial, center, tangent : H1-H4 (deg, 0-360, NaN if undefined)
% - radius                 : radius of the fitted circle (cm)
% - straightness           : chord / path length of the two joined segments (1 = straight)

    p = inputParser;
    addParameter(p, 'Turns', 'all');
    addParameter(p, 'SyncWin', 0.06);
    addParameter(p, 'HandLag', 0);
    addParameter(p, 'InitBins', 3);
    addParameter(p, 'MinDist', 0.2);
    addParameter(p, 'MinDistInit', 0.05);
    parse(p, varargin{:});
    prm = p.Results;
    t = data.neural_t(:)';
    wbin = data.neural_t(2) - data.neural_t(1);

    s = struct('trial', [], 't', [], 'tPrev', [], 'tNext', [], 'lagHand', [], 'neuralDir', [], ...
        'startEnd', [], 'initial', [], 'center', [], 'tangent', [], 'radius', [], 'straightness', []);
    for iTrial = 1:data.nTrial
        tStart = data.targon_t(iTrial, 2);
        tEnd = data.targreached_t(iTrial, data.nReach+1);
        if isnan(tStart) || isnan(tEnd)
            continue
        end
        inPeriod = t >= tStart & t <= tEnd;
        indN = find(data.neural_turnId_singleTrial(iTrial, :) & inPeriod);

        % ---- 1) selected neural turns
        lagHand = nan(size(indN));
        switch prm.Turns
            case 'all'
            case 'synced'
                indH = find(data.hand_turnId_singleTrial(iTrial, :) & inPeriod);
                [iN, iH] = pairTurns(t(indN), t(indH), prm.SyncWin);
                [iN, order] = sort(iN);
                lagHand = t(indN(iN)) - t(indH(iH(order)));
                indN = indN(iN);
            otherwise
                error('''Turns'' must be ''all'' or ''synced''.')
        end
        tTurns = t(indN);

        % hand position at any time (shifted by HandLag)
        handAt = @(tq) [interp1(data.behav_t, data.hand_x(iTrial, :), tq + prm.HandLag); ...
                        interp1(data.behav_t, data.hand_y(iTrial, :), tq + prm.HandLag)]';

        for k = 1:length(indN)
            tk = tTurns(k);
            tPrev = nan; tNext = nan;
            if k > 1, tPrev = tTurns(k-1); end
            if k < length(indN), tNext = tTurns(k+1); end
            Pk = handAt(tk);

            % H1: start-to-end
            dirH1 = nan;
            if ~isnan(tNext)
                dirH1 = displacementDir(Pk, handAt(tNext), prm.MinDist);
            end

            % H2: mean direction of the displacement in each of the next InitBins bins
            edges = handAt(tk + (0:prm.InitBins)*wbin);
            v = diff(edges);
            v = v(hypot(v(:, 1), v(:, 2)) > 0, :);
            dirH2 = nan;
            if ~isempty(v) && hypot(edges(end, 1) - edges(1, 1), edges(end, 2) - edges(1, 2)) >= prm.MinDistInit
                u = v./hypot(v(:, 1), v(:, 2)); % unit vectors
                dirH2 = mod(atan2d(mean(u(:, 2)), mean(u(:, 1))), 360);
            end

            % H3, H4: circle fitted to the two segments joined at turn k
            [dirH3, dirH4, radius, straightness] = deal(nan);
            if ~isnan(tPrev) && ~isnan(tNext)
                path = handAt(unique([tPrev:0.01:tNext, tk, tNext]));
                [center, radius, straightness] = fitCircle(path, prm.MinDist);
                if ~isnan(radius)
                    dirH3 = mod(atan2d(center(2) - Pk(2), center(1) - Pk(1)), 360);
                    travel = handAt(tNext) - handAt(tPrev);
                    dirH4 = mod(dirH3 + 90, 360); % one of the two tangents...
                    if cosd(dirH4)*travel(1) + sind(dirH4)*travel(2) < 0
                        dirH4 = mod(dirH3 - 90, 360); % ... the one along the travel
                    end
                end
            end

            s.trial(end+1, 1) = iTrial;
            s.t(end+1, 1) = tk;
            s.tPrev(end+1, 1) = tPrev;
            s.tNext(end+1, 1) = tNext;
            s.lagHand(end+1, 1) = lagHand(k);
            s.neuralDir(end+1, 1) = data.neural_dir(indN(k), iTrial);
            s.startEnd(end+1, 1) = dirH1;
            s.initial(end+1, 1) = dirH2;
            s.center(end+1, 1) = dirH3;
            s.tangent(end+1, 1) = dirH4;
            s.radius(end+1, 1) = radius;
            s.straightness(end+1, 1) = straightness;
        end
    end

    s.params = prm;
    data.turnHandDir = s;

end

function dir = displacementDir(P1, P2, minDist)
% Direction (deg, 0-360) from P1 to P2; NaN if they are closer than minDist
    d = P2 - P1;
    dir = mod(atan2d(d(2), d(1)), 360);
    if any(isnan(d)) || hypot(d(1), d(2)) < minDist
        dir = nan;
    end
end

function [center, radius, straightness] = fitCircle(P, minDist)
% Circle fitted to the path P [nPoint x 2] by least squares (Kasa:
% x^2 + y^2 + D x + E y + F = 0, linear in D, E, F; center (-D/2, -E/2)),
% on centered coordinates. Also returns chord / path length. NaN if the
% path is shorter than minDist or its points are collinear.
    [center, radius, straightness] = deal(nan);
    P = P(all(~isnan(P), 2), :);
    if size(P, 1) < 3
        return
    end
    pathLength = sum(hypot(diff(P(:, 1)), diff(P(:, 2))));
    if pathLength < minDist
        return
    end
    straightness = hypot(P(end, 1) - P(1, 1), P(end, 2) - P(1, 2))/pathLength;
    P0 = mean(P, 1);
    C = P - P0;
    M = [C ones(size(C, 1), 1)];
    if rcond(M'*M) < 1e-12
        return
    end
    coef = M \ -(C(:, 1).^2 + C(:, 2).^2);
    c = -coef(1:2)'/2;
    radius = sqrt(max(sum(c.^2) - coef(3), 0));
    center = c + P0;
end

function [iN, iH] = pairTurns(tN, tH, maxLag)
% One-to-one pairs of neural turns (times tN) and hand turns (times tH)
% with |lag| <= maxLag, accepted from the smallest |lag| up
    iN = zeros(0, 1);
    iH = zeros(0, 1);
    if isempty(tN) || isempty(tH)
        return
    end
    lag = abs(tN(:) - tH(:)');
    [lagSorted, order] = sort(lag(:));
    usedN = false(length(tN), 1);
    usedH = false(length(tH), 1);
    for j = 1:length(order)
        if lagSorted(j) > maxLag + 1e-9
            break
        end
        [n, h] = ind2sub(size(lag), order(j));
        if ~usedN(n) && ~usedH(h)
            usedN(n) = true;
            usedH(h) = true;
            iN(end+1, 1) = n; %#ok<AGROW>
            iH(end+1, 1) = h; %#ok<AGROW>
        end
    end
end
