function data = getNeuralTurnHandDir(data, varargin)
%GETNEURALTURNHANDDIR cut the hand path at the neural turns and compare the
% direction decoded at every neural turn with two directions of the hand
% segment that starts there.
%
% data = getNeuralTurnHandDir(data)
% data = getNeuralTurnHandDir(data, 'HandLag', 0, 'InitWin', 0.1, 'MinDist', 0.2)
%
% On every trial iTrial, within the movement period (onset of target 2,
% data.targon_t(:, 2), to the time the last target is reached,
% data.targreached_t(:, nReach+1)):
% 1) the neural turns of the period (data.neural_turnId_singleTrial) cut the
%    hand path into segments: segment k goes from neural turn k to neural
%    turn k+1 (times shifted by 'HandLag' for the hand, to allow the hand
%    to follow the neural turn with a delay; 0 = the neural turn times).
% 2) the NEURAL direction of segment k is the direction decoded at neural
%    turn k (data.neural_dir, deg: reach angle of the closest manifold point).
% 3) two HAND directions of segment k (from data.hand_x, data.hand_y):
%    - initDir  : INITIAL direction = direction of the hand displacement
%                 over the first 'InitWin' seconds of the segment (or the
%                 whole segment if it is shorter). A displacement over a
%                 short window rather than the instantaneous direction
%                 data.hand_dir, which is noisy at the low speed of a turn.
%    - chordDir : START-TO-END direction = direction of the straight line
%                 from the hand position at the start of the segment to the
%                 hand position at its end (next neural turn).
%    A direction is NaN when the hand moves less than 'MinDist' cm.
%
% OPTIONS (name-value):
% - 'HandLag' : (s) delay of the hand segment relative to the neural turns (default 0)
% - 'InitWin' : (s) window of the initial direction (default 0.1)
% - 'MinDist' : (cm) smallest hand displacement for a direction (default 0.2)
%
% REQUIRES: data.neural_turnId_singleTrial (getNeuralTurns), data.neural_dir
%           (getNeuralDirection), data.neural_t, data.hand_x, data.hand_y,
%           data.behav_t, data.targon_t, data.targreached_t, data.nReach
% ADDS data.turnHandDir with the parameters (params) and vectors, one
% element per segment:
% - trial, t1, t2         : trial, start and end of the segment (s, neural turn times)
% - neuralDir             : direction decoded at the start turn (deg, 0-359)
% - initDir, chordDir     : hand directions (deg, 0-360, NaN if undefined)
% - initDist, chordDist   : the corresponding hand displacements (cm)

    p = inputParser;
    addParameter(p, 'HandLag', 0);
    addParameter(p, 'InitWin', 0.1);
    addParameter(p, 'MinDist', 0.2);
    parse(p, varargin{:});
    prm = p.Results;
    t = data.neural_t(:)';

    s = struct('trial', [], 't1', [], 't2', [], 'neuralDir', [], 'initDir', [], 'chordDir', [], ...
        'initDist', [], 'chordDist', []);
    for iTrial = 1:data.nTrial
        tStart = data.targon_t(iTrial, 2);
        tEnd = data.targreached_t(iTrial, data.nReach+1);
        if isnan(tStart) || isnan(tEnd)
            continue
        end
        ind_turns = find(data.neural_turnId_singleTrial(iTrial, :) & t >= tStart & t <= tEnd);
        for k = 1:length(ind_turns)-1
            t1 = t(ind_turns(k));
            t2 = t(ind_turns(k+1));
            % hand positions: start, end of the initial window, end
            tq = [t1, min(t1 + prm.InitWin, t2), t2] + prm.HandLag;
            hx = interp1(data.behav_t, data.hand_x(iTrial, :), tq);
            hy = interp1(data.behav_t, data.hand_y(iTrial, :), tq);
            [initDir, initDist] = displacementDir(hx([1 2]), hy([1 2]), prm.MinDist);
            [chordDir, chordDist] = displacementDir(hx([1 3]), hy([1 3]), prm.MinDist);

            s.trial(end+1, 1) = iTrial;
            s.t1(end+1, 1) = t1;
            s.t2(end+1, 1) = t2;
            s.neuralDir(end+1, 1) = data.neural_dir(ind_turns(k), iTrial);
            s.initDir(end+1, 1) = initDir;
            s.chordDir(end+1, 1) = chordDir;
            s.initDist(end+1, 1) = initDist;
            s.chordDist(end+1, 1) = chordDist;
        end
    end

    s.params = prm;
    data.turnHandDir = s;

end

function [dir, dist] = displacementDir(x, y, minDist)
% Direction (deg, 0-360) and length of the displacement from (x(1), y(1))
% to (x(2), y(2)); NaN direction if shorter than minDist
    dist = hypot(x(2) - x(1), y(2) - y(1));
    dir = mod(atan2d(y(2) - y(1), x(2) - x(1)), 360);
    if isnan(dist) || dist < minDist
        dir = nan;
    end
end
