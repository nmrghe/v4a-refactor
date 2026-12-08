function data = getSegmentGeometry(data, varargin)
%GETSEGMENTGEOMETRY shape of the 2D neural trajectory and of the hand path
% between synchronized turns, without decoding a neural direction.
%
% data = getSegmentGeometry(data)
% data = getSegmentGeometry(data, 'SyncWin', 0.06, 'Shifts', -1:2, 'MinSegBins', 5)
%
% 1) ANCHORS. On every trial iTrial, within the movement period (onset of
%    target 2, data.targon_t(:, 2), to the time the last target is reached,
%    data.targreached_t(:, nReach+1)), every neural turn
%    (data.neural_turnId_singleTrial) is paired with a hand turn
%    (data.hand_turnId_singleTrial) if they are within +/- 'SyncWin'.
%    Pairs are accepted from the smallest lag up, one to one (a turn is used
%    in one pair at most). The accepted pairs are the anchors, in time order.
%    Neural or hand turns without a partner are ignored (they do not cut
%    the segments, they are only counted in nUnpairedNeural/nUnpairedHand).
% 2) SEGMENTS. Segment m of a trial goes from anchor m to anchor m+1: the
%    NEURAL segment is the 2D state data.proj2D_singletrial_state from the
%    neural turn of anchor m to the neural turn of anchor m+1, the HAND
%    segment is the hand path (data.hand_x, data.hand_y interpolated on
%    data.neural_t) from the hand turn of anchor m to the hand turn of
%    anchor m+1. Segments shorter than 'MinSegBins' neural bins are
%    dropped.
% 3) GEOMETRY of every neural and hand segment (same measures for both):
%    - straight : chord / path length (1 = straight line, < 1 = curved)
%    - rot      : rotation within the segment (deg, signed, -180 to 180):
%                 heading over the last quarter of the path length minus
%                 heading over the first quarter (0 = straight; for an arc
%                 of circle that turns by A deg, rot = 3/4 A)
%    - chordDir : direction of the chord, start -> end (deg, 0-360)
%    - cornerIn : turn at the start anchor (deg, signed): chordDir of this
%                 segment minus chordDir of the previous segment (NaN if the
%                 previous segment is missing)
% 4) PAIRS. Neural segment m is paired with hand segment m + shift of the
%    same trial, for every shift in 'Shifts'. shift = +1 is the matching
%    "neural turn N-1 -> N with hand turn N -> N+1": the neural transition
%    that precedes a submovement. shift = 0 is the concurrent hand segment.
%    A pair also requires that the two segments are consecutive in their
%    trial (no dropped segment between).
%
% OPTIONS (name-value):
% - 'SyncWin'    : (s) max |neural turn time - hand turn time| of an anchor (default 0.06)
% - 'Shifts'     : hand segment index - neural segment index of the pairs (default -1:2)
% - 'MinSegBins' : shortest segment, in neural bins, on either side (default 5, i.e. 100 ms)
%
% REQUIRES: data.proj2D_singletrial_state, data.neural_turnId_singleTrial,
%           data.hand_turnId_singleTrial (getNeuralTurns), data.hand_x,
%           data.hand_y, data.behav_t, data.neural_t, data.targon_t,
%           data.targreached_t, data.nReach
% ADDS data.segGeom with fields:
% - params
% - anchors : vectors, one element per anchor: trial, k (index in its
%             trial), iNeural, iHand (neural_t indices), lag (s, neural turn
%             time - hand turn time)
% - seg     : vectors, one element per segment: trial, k (index of its start
%             anchor in the trial), iNeural1, iNeural2, iHand1, iHand2
%             (neural_t indices), duration_neural, duration_hand (s),
%             nUnpairedNeural, nUnpairedHand (turns inside the segment),
%             neural_straight, neural_rot, neural_chordDir, neural_cornerIn,
%             hand_straight, hand_rot, hand_chordDir, hand_cornerIn
% - nTurnsNeural, nTurnsHand : [nTrial x 1] number of turns in the period
%             (to see which fraction of the turns are anchors)
% - shifts  : the shifts
% - pairs   : {1 x nShift}, [nPair x 2] indices into seg: [neural, hand]

    p = inputParser;
    addParameter(p, 'SyncWin', 0.06);
    addParameter(p, 'Shifts', -1:2);
    addParameter(p, 'MinSegBins', 5);
    parse(p, varargin{:});
    prm = p.Results;
    t = data.neural_t(:)';

    % hand position on the neural time base: [nTrial x nTimeNeural]
    handX = interp1(data.behav_t(:), data.hand_x', t)';
    handY = interp1(data.behav_t(:), data.hand_y', t)';

    an = struct('trial', [], 'k', [], 'iNeural', [], 'iHand', [], 'lag', []);
    sg = struct('trial', [], 'k', [], 'iNeural1', [], 'iNeural2', [], 'iHand1', [], 'iHand2', [], ...
        'duration_neural', [], 'duration_hand', [], 'nUnpairedNeural', [], 'nUnpairedHand', [], ...
        'neural_straight', [], 'neural_rot', [], 'neural_chordDir', [], 'neural_cornerIn', [], ...
        'hand_straight', [], 'hand_rot', [], 'hand_chordDir', [], 'hand_cornerIn', []);

    nTurnsNeural = nan(data.nTrial, 1);
    nTurnsHand = nan(data.nTrial, 1);
    for iTrial = 1:data.nTrial
        t0 = data.targon_t(iTrial, 2);
        t1 = data.targreached_t(iTrial, data.nReach+1);
        if isnan(t0) || isnan(t1)
            continue
        end
        inPeriod = t >= t0 & t <= t1;
        indN = find(data.neural_turnId_singleTrial(iTrial, :) & inPeriod);
        indH = find(data.hand_turnId_singleTrial(iTrial, :) & inPeriod);
        nTurnsNeural(iTrial) = length(indN);
        nTurnsHand(iTrial) = length(indH);

        % ---- 1) anchors: one-to-one pairs, smallest lag first
        [pairN, pairH] = pairTurns(t(indN), t(indH), prm.SyncWin);
        aN = indN(pairN);
        aH = indH(pairH);
        [aN, order] = sort(aN);
        aH = aH(order);
        nAnchor = length(aN);
        an.trial = [an.trial; iTrial*ones(nAnchor, 1)];
        an.k = [an.k; (1:nAnchor)'];
        an.iNeural = [an.iNeural; aN(:)];
        an.iHand = [an.iHand; aH(:)];
        an.lag = [an.lag; (t(aN) - t(aH))'];

        % ---- 2-3) segments between consecutive anchors
        states = data.proj2D_singletrial_state(:, :, iTrial);
        hand = [handX(iTrial, :)' handY(iTrial, :)'];
        prevDir = [nan nan]; % chordDir of the previous segment [neural hand]
        for k = 1:nAnchor-1
            bN = aN(k):aN(k+1);
            bH = aH(k):aH(k+1);
            [sN, rN, dN] = pathGeometry(states(bN, :));
            [sH, rH, dH] = pathGeometry(hand(bH, :));
            if length(bN) < prm.MinSegBins || length(bH) < prm.MinSegBins || isnan(sN) || isnan(sH)
                prevDir = [nan nan];
                continue
            end
            sg.trial(end+1, 1) = iTrial;
            sg.k(end+1, 1) = k;
            sg.iNeural1(end+1, 1) = aN(k);
            sg.iNeural2(end+1, 1) = aN(k+1);
            sg.iHand1(end+1, 1) = aH(k);
            sg.iHand2(end+1, 1) = aH(k+1);
            sg.duration_neural(end+1, 1) = t(aN(k+1)) - t(aN(k));
            sg.duration_hand(end+1, 1) = t(aH(k+1)) - t(aH(k));
            sg.nUnpairedNeural(end+1, 1) = sum(indN > aN(k) & indN < aN(k+1));
            sg.nUnpairedHand(end+1, 1) = sum(indH > aH(k) & indH < aH(k+1));
            sg.neural_straight(end+1, 1) = sN;
            sg.neural_rot(end+1, 1) = rN;
            sg.neural_chordDir(end+1, 1) = dN;
            sg.neural_cornerIn(end+1, 1) = wrap180(dN - prevDir(1));
            sg.hand_straight(end+1, 1) = sH;
            sg.hand_rot(end+1, 1) = rH;
            sg.hand_chordDir(end+1, 1) = dH;
            sg.hand_cornerIn(end+1, 1) = wrap180(dH - prevDir(2));
            prevDir = [dN dH];
        end
    end

    % ---- 4) pairs: neural segment m with hand segment m + shift (same trial)
    pairs = cell(1, length(prm.Shifts));
    key = sg.trial*1e4 + sg.k; % unique id of a segment: trial and start anchor
    for iShift = 1:length(prm.Shifts)
        [found, iHandSeg] = ismember(key + prm.Shifts(iShift), key);
        iNeuralSeg = find(found);
        pairs{iShift} = [iNeuralSeg(:) iHandSeg(found)];
    end

    data.segGeom.params = prm;
    data.segGeom.anchors = an;
    data.segGeom.seg = sg;
    data.segGeom.nTurnsNeural = nTurnsNeural;
    data.segGeom.nTurnsHand = nTurnsHand;
    data.segGeom.shifts = prm.Shifts;
    data.segGeom.pairs = pairs;

end

function [iN, iH] = pairTurns(tN, tH, maxLag)
% One-to-one pairs of neural turns (times tN) and hand turns (times tH)
% with |lag| <= maxLag, accepted from the smallest |lag| up.
% Returns the indices into tN and tH of the accepted pairs.
    iN = [];
    iH = [];
    if isempty(tN) || isempty(tH)
        return
    end
    lag = abs(tN(:) - tH(:)');          % [nNeural x nHand]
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

function [straight, rot, chordDir] = pathGeometry(P)
% Geometry of a path P [nPoint x 2]:
% - straight : chord length / path length
% - rot      : heading over the last quarter of the path length minus heading
%              over the first quarter (deg, -180 to 180)
% - chordDir : direction start -> end (deg, 0-360)
    straight = nan; rot = nan; chordDir = nan;
    P = P(all(~isnan(P), 2), :);
    if size(P, 1) < 3
        return
    end
    step = sqrt(sum(diff(P).^2, 2));
    keep = [true; step > 0];             % drop repeated points (zero-length steps)
    P = P(keep, :);
    s = [0; cumsum(step(step > 0))];     % arc length
    L = s(end);
    if L == 0 || size(P, 1) < 3
        return
    end
    chord = P(end, :) - P(1, :);
    straight = norm(chord)/L;
    chordDir = mod(atan2d(chord(2), chord(1)), 360);
    Q = interp1(s, P, [0 0.25 0.75 1]*L); % points at 0, 1/4, 3/4 and all of the path length
    head1 = atan2d(Q(2, 2) - Q(1, 2), Q(2, 1) - Q(1, 1));
    head2 = atan2d(Q(4, 2) - Q(3, 2), Q(4, 1) - Q(3, 1));
    rot = wrap180(head2 - head1);
end

function a = wrap180(a)
% Wrap angles (deg) to [-180, 180)
    a = mod(a + 180, 360) - 180;
end
