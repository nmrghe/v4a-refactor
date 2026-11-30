function data = getTurnSegments(data, maxLag, period)
%GETTURNSEGMENTS for every neural turn, its position relative to the IC
% manifold, the direction decoded at the turn, and the hand movement
% segment that follows the synchronized hand turn.
%
% data = getTurnSegments(data)
% data = getTurnSegments(data, maxLag, period)
% - maxLag : (s) a hand turn is synchronized with a neural turn if it is
%            the closest hand turn and within +/- maxLag (default 0.2)
% - period : period of the trial in which neural turns are taken, see
%            getTurnCounts (default 'movement')
%
% For every neural turn in the period:
% - its state in the prep subspace is compared with the IC manifold:
%   distance to the closest manifold point, and radius ratio = distance to
%   the manifold centroid / distance of the closest manifold point to the
%   centroid (1 = on the manifold, < 1 inside, > 1 outside)
% - the decoded direction is the angle of the closest manifold point (as
%   in getNeuralDirection)
% - the hand segment goes from the synchronized hand turn to the next hand
%   turn of the trial (if both exist and the segment ends within the
%   period); its direction is that of the hand displacement over the segment
%
% REQUIRES: data.neural_turnId_singleTrial, data.hand_turnId_singleTrial
%           (getNeuralTurns), data.proj2D_singletrial_state, data.manifold,
%           data.neural_t, data.behav_t, data.hand_x, data.hand_y
% ADDS data.turnSeg, with one element per neural turn in the vectors:
% - trial, t_neural          : trial and time (s) of the neural turn
% - state [nTurn x 2]        : neural state at the turn (prep subspace)
% - decoded_dir              : decoded direction (deg, 0-359)
% - dist_manifold, radius_ratio : position relative to the manifold
% - t_hand, lag              : synchronized hand turn time and lag
%                              t_hand - t_neural (NaN if none)
% - t_hand_next              : time of the next hand turn (NaN if none)
% - hand_dir                 : direction of the hand segment (deg, 0-359; NaN if no segment)
% and turnSeg.all (all neural states of the period, for comparison):
% - all.trial, all.state, all.dist_manifold, all.radius_ratio
% and the parameters turnSeg.maxLag, turnSeg.period

    if nargin < 2 || isempty(maxLag)
        maxLag = 0.2;
    end
    if nargin < 3
        period = 'movement';
    end

    data = getTurnCounts(data, period); % period window of every trial
    win = data.turnCount.win;
    centroid = mean(data.manifold, 1);

    ts = struct('trial', [], 't_neural', [], 'state', zeros(0, 2), 'decoded_dir', [], ...
        'dist_manifold', [], 'radius_ratio', [], 't_hand', [], 'lag', [], ...
        't_hand_next', [], 'hand_dir', []);
    allStates = struct('trial', [], 'state', zeros(0, 2), 'dist_manifold', [], 'radius_ratio', []);

    for iTrial = 1:data.nTrial
        if any(isnan(win(iTrial, :)))
            continue
        end
        inWin = (data.neural_t' >= win(iTrial, 1)) & (data.neural_t' <= win(iTrial, 2));
        states = data.proj2D_singletrial_state(:, :, iTrial);
        t_handTurns = data.neural_t(data.hand_turnId_singleTrial(iTrial, :));

        % All states of the period (reference distribution)
        [~, d_all, r_all] = manifoldPosition(data.manifold, centroid, states(inWin, :));
        allStates.trial = [allStates.trial; iTrial*ones(sum(inWin), 1)];
        allStates.state = [allStates.state; states(inWin, :)];
        allStates.dist_manifold = [allStates.dist_manifold; d_all];
        allStates.radius_ratio = [allStates.radius_ratio; r_all];

        for ind = find(data.neural_turnId_singleTrial(iTrial, :) & inWin)
            t_neural = data.neural_t(ind);
            [k, d, r] = manifoldPosition(data.manifold, centroid, states(ind, :));

            % Synchronized hand turn, next hand turn and the segment between them
            [t_hand, t_next, seg_dir] = deal(nan);
            if ~isempty(t_handTurns)
                [lag, iClosest] = min(abs(t_handTurns - t_neural));
                if lag <= maxLag
                    t_hand = t_handTurns(iClosest);
                    if iClosest < length(t_handTurns) && t_handTurns(iClosest+1) <= win(iTrial, 2)
                        t_next = t_handTurns(iClosest+1);
                        seg_dir = segmentDirection(data, iTrial, t_hand, t_next);
                    end
                end
            end

            ts.trial(end+1, 1) = iTrial;
            ts.t_neural(end+1, 1) = t_neural;
            ts.state(end+1, :) = states(ind, :);
            ts.decoded_dir(end+1, 1) = k - 1; % manifold point k encodes angle k-1 deg
            ts.dist_manifold(end+1, 1) = d;
            ts.radius_ratio(end+1, 1) = r;
            ts.t_hand(end+1, 1) = t_hand;
            ts.lag(end+1, 1) = t_hand - t_neural;
            ts.t_hand_next(end+1, 1) = t_next;
            ts.hand_dir(end+1, 1) = seg_dir;
        end
    end

    ts.all = allStates;
    ts.maxLag = maxLag;
    ts.period = period;
    data.turnSeg = ts;

end

function [k, d, r] = manifoldPosition(manifold, centroid, states)
% Closest manifold point k, distance d to it, and radius ratio r of every state
    [k, d] = dsearchn(manifold, states);
    r = sqrt(sum((states - centroid).^2, 2)) ./ sqrt(sum((manifold(k, :) - centroid).^2, 2));
end

function dir = segmentDirection(data, iTrial, t1, t2)
% Direction (deg, 0-359) of the hand displacement between times t1 and t2
    i1 = findIndex(t1, data.behav_t);
    i2 = findIndex(t2, data.behav_t);
    dx = data.hand_x(iTrial, i2) - data.hand_x(iTrial, i1);
    dy = data.hand_y(iTrial, i2) - data.hand_y(iTrial, i1);
    dir = mod(atan2d(dy, dx), 360);
end
