function data = getNeuralHeading(data, varargin)
%GETNEURALHEADING between consecutive neural turns, when does the 2D neural
% trajectory start heading toward the upcoming turn, and how early does
% its heading predict the direction of the upcoming hand segment?
%
% data = getNeuralHeading(data)
% data = getNeuralHeading(data, 'Turns', 'synced', 'SyncWin', 0.06, ...
%                         'AlignThresh', 30, 'MinSpeedFrac', 0.2, 'MaxBack', 0.4, 'MinSegBins', 4)
%
% On every trial iTrial, within the movement period (onset of target 2 to
% the time the last target is reached), the neural turns
% (data.neural_turnId_singleTrial; 'Turns' = 'all', or 'synced': only
% those paired with a hand turn within +/- 'SyncWin', as in
% getNeuralTurnHandDir) cut the neural trajectory
% (data.proj2D_singletrial_state) into segments: segment k goes from turn
% k-1 to turn k (the UPCOMING turn).
% 1) GEOMETRY (decoder-free), at every neural bin t of segment k:
%    - start-end vector S = state(turn k) - state(turn k-1)
%    - instantaneous direction of the trajectory v(t) = state(t+1) -
%      state(t-1) (central difference)
%    - alpha(t) = angle between v(t) and S (deg, 0-180; 0 = heading along S)
%    Alignment onset: the first bin from which alpha stays below
%    'AlignThresh' until the upcoming turn, ignoring the slow bins (speed
%    < 'MinSpeedFrac' x the peak speed of the segment): turns are speed
%    minima, so close to a turn the direction of the trajectory is mostly
%    noise. Reported as the lead before the
%    turn (s) and as the fraction of the segment elapsed (0 = aligned from
%    the start, e.g. a straight segment; close to 1 = aligned only just
%    before the turn, e.g. a curved segment). Straightness of the segment =
%    |S| / path length.
% 2) DECODING the upcoming direction at every bin t of segment k, with two
%    decoders that use the IC manifold (data.manifold, 360 points, point j
%    encoding angle j-1 deg):
%    - POSITION: data.neural_dir(t), the direction encoded by the closest
%      manifold point to the current state (where the state IS)
%    - HEADING : follow the current direction of the trajectory, from the
%      current state along v(t), until it crosses the manifold (first
%      crossing ahead); the decoded direction is the angle of that crossing
%      point (where the state is GOING). NaN if the ray never crosses it.
%    Targets, i.e. what should be decoded:
%    - handNext : direction of the upcoming hand segment, from the hand
%      position at turn k to the hand position at turn k+1 (H1 of
%      getNeuralTurnHandDir); NaN if there is no turn k+1
%    - turnDir  : direction decoded at the upcoming turn itself,
%      data.neural_dir(turn k)
%    Bins are kept up to 'MaxBack' s before the upcoming turn.
%
% OPTIONS (name-value):
% - 'Turns'       : 'all' (default) or 'synced'
% - 'SyncWin'     : (s) for 'synced' (default 0.06)
% - 'AlignThresh' : (deg) alignment criterion (default 30)
% - 'MinSpeedFrac': bins slower than this fraction of the segment's peak
%                   speed are ignored for the alignment onset (default 0.2)
% - 'MaxBack'     : (s) bins kept before the upcoming turn (default 0.4)
% - 'MinSegBins'  : shortest segment, in neural bins (default 4)
%
% REQUIRES: data.proj2D_singletrial_state, data.manifold, data.neural_dir,
%           data.neural_turnId_singleTrial, data.hand_turnId_singleTrial
%           (getNeuralTurns), data.neural_t, data.hand_x, data.hand_y,
%           data.behav_t, data.targon_t, data.targreached_t, data.nReach
% ADDS data.neuralHeading with the parameters (params) and:
% - seg  : one element per segment (vectors): trial, tStart, tEnd (s, turn
%          k-1 and turn k), straightness, chordLength (|S|, PC units),
%          alignOnset_lead (s before the
%          turn, NaN if never aligned), alignOnset_frac (0-1), handNext,
%          turnDir (deg)
% - bins : one element per neural bin of the segments (vectors): seg
%          (index in seg), tToTurn (s, <= 0), frac (0-1, fraction of the
%          segment elapsed), alpha (deg), decPosition, decHeading (deg)

    p = inputParser;
    addParameter(p, 'Turns', 'all');
    addParameter(p, 'SyncWin', 0.06);
    addParameter(p, 'AlignThresh', 30);
    addParameter(p, 'MinSpeedFrac', 0.2);
    addParameter(p, 'MaxBack', 0.4);
    addParameter(p, 'MinSegBins', 4);
    parse(p, varargin{:});
    prm = p.Results;
    t = data.neural_t(:)';

    sg = struct('trial', [], 'tStart', [], 'tEnd', [], 'straightness', [], 'chordLength', [], 'alignOnset_lead', [], ...
        'alignOnset_frac', [], 'handNext', [], 'turnDir', []);
    bn = struct('seg', [], 'tToTurn', [], 'frac', [], 'alpha', [], 'decPosition', [], 'decHeading', []);
    for iTrial = 1:data.nTrial
        tStart = data.targon_t(iTrial, 2);
        tEnd = data.targreached_t(iTrial, data.nReach+1);
        if isnan(tStart) || isnan(tEnd)
            continue
        end
        inPeriod = t >= tStart & t <= tEnd;
        indN = find(data.neural_turnId_singleTrial(iTrial, :) & inPeriod);
        if strcmp(prm.Turns, 'synced')
            indH = find(data.hand_turnId_singleTrial(iTrial, :) & inPeriod);
            indN = sort(indN(pairTurns(t(indN), t(indH), prm.SyncWin)));
        elseif ~strcmp(prm.Turns, 'all')
            error('''Turns'' must be ''all'' or ''synced''.')
        end
        states = data.proj2D_singletrial_state(:, :, iTrial);
        nTime = size(states, 1);

        for k = 2:length(indN)
            i0 = indN(k-1); i1 = indN(k);
            if i1 - i0 < prm.MinSegBins
                continue
            end
            % ---- 1) geometry
            S = states(i1, :) - states(i0, :);
            seg = states(i0:i1, :);
            pathLength = sum(sqrt(sum(diff(seg).^2, 2)));
            bins = (i0+1):(i1-1); % bins strictly between the two turns
            bins = bins(bins > 1 & bins < nTime);
            v = states(bins+1, :) - states(bins-1, :);
            speed = sqrt(sum(v.^2, 2));
            alpha = acosd(max(-1, min(1, (v*S')./(speed*norm(S)))));
            fast = speed >= prm.MinSpeedFrac*max(speed);
            above = find(~(alpha < prm.AlignThresh) & fast, 1, 'last'); % last fast bin not aligned
            if isempty(above)
                onsetBin = bins(1);            % aligned from the start
            elseif above < length(bins)
                onsetBin = bins(above + 1);
            else
                onsetBin = nan;                % not aligned before the turn
            end

            % ---- 2) decoding: position and heading
            decPosition = data.neural_dir(bins, iTrial);
            decHeading = nan(length(bins), 1);
            for b = 1:length(bins)
                decHeading(b) = rayManifoldAngle(states(bins(b), :), v(b, :), data.manifold);
            end

            % targets
            handNext = nan;
            if k < length(indN)
                hx = interp1(data.behav_t, data.hand_x(iTrial, :), t([i1 indN(k+1)]));
                hy = interp1(data.behav_t, data.hand_y(iTrial, :), t([i1 indN(k+1)]));
                if hypot(diff(hx), diff(hy)) > 0
                    handNext = mod(atan2d(diff(hy), diff(hx)), 360);
                end
            end

            sg.trial(end+1, 1) = iTrial;
            sg.tStart(end+1, 1) = t(i0);
            sg.tEnd(end+1, 1) = t(i1);
            sg.straightness(end+1, 1) = norm(S)/max(pathLength, eps);
            sg.chordLength(end+1, 1) = norm(S);
            if isnan(onsetBin)
                sg.alignOnset_lead(end+1, 1) = nan;
                sg.alignOnset_frac(end+1, 1) = nan;
            else
                sg.alignOnset_lead(end+1, 1) = t(i1) - t(onsetBin);
                sg.alignOnset_frac(end+1, 1) = (t(onsetBin) - t(i0))/(t(i1) - t(i0));
            end
            sg.handNext(end+1, 1) = handNext;
            sg.turnDir(end+1, 1) = data.neural_dir(i1, iTrial);

            keep = t(bins) >= t(i1) - prm.MaxBack - 1e-9;
            nb = sum(keep);
            bn.seg = [bn.seg; length(sg.trial)*ones(nb, 1)];
            bn.tToTurn = [bn.tToTurn; t(bins(keep))' - t(i1)];
            bn.frac = [bn.frac; (t(bins(keep))' - t(i0))/(t(i1) - t(i0))];
            bn.alpha = [bn.alpha; alpha(keep)];
            bn.decPosition = [bn.decPosition; decPosition(keep)];
            bn.decHeading = [bn.decHeading; decHeading(keep)];
        end
    end

    data.neuralHeading.params = prm;
    data.neuralHeading.seg = sg;
    data.neuralHeading.bins = bn;

end

function ang = rayManifoldAngle(x, d, manifold)
% Angle (deg, 0-360) encoded where the ray x + s*d (s > 0) first crosses the
% closed manifold curve (manifold point j encodes the angle j-1, linear
% interpolation along an edge); NaN if it never crosses it
    ang = nan;
    if any(isnan(x)) || any(isnan(d)) || all(d == 0)
        return
    end
    P = manifold;
    Q = manifold([2:end 1], :);                  % edge j goes from P(j) to Q(j)
    E = Q - P;
    % solve x + s*d = P + u*E for every edge (2x2 system, Cramer's rule)
    den = d(1)*(-E(:, 2)) - d(2)*(-E(:, 1));
    rx = P(:, 1) - x(1); ry = P(:, 2) - x(2);
    s = (rx.*(-E(:, 2)) - ry.*(-E(:, 1)))./den;
    u = (d(1)*ry - d(2)*rx)./den;
    ok = abs(den) > 1e-12 & s > 0 & u >= 0 & u <= 1;
    if ~any(ok)
        return
    end
    j = find(ok);
    [~, first] = min(s(j));
    j = j(first);
    ang = mod((j - 1) + u(j), 360);
end

function iN = pairTurns(tN, tH, maxLag)
% Indices (into tN) of the neural turns paired one to one with a hand turn
% within +/- maxLag, pairs accepted from the smallest |lag| up
    iN = zeros(0, 1);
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
        end
    end
end
