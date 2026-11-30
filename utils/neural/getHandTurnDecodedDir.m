function data = getHandTurnDecodedDir(data, maxLag, minSpeed)
%GETHANDTURNDECODEDDIR for every hand (behavioral) turn, the direction
% decoded from the neural state at the closest neural turn in time.
%
% data = getHandTurnDecodedDir(data)
% data = getHandTurnDecodedDir(data, maxLag, minSpeed)
% - maxLag   : (s) the closest neural turn is used only if it is within
%              +/- maxLag of the hand turn (default 0.2); otherwise the hand
%              turn gets no decoded direction (NaN)
% - minSpeed : (cm/s) one hand turn is kept per dip of the hand speed
%              between two movements, i.e. between two consecutive peaks
%              of hand speed above minSpeed: the hand turn with the lowest
%              speed in the dip (default 5 cm/s). This removes the many
%              speed minima caused by tracking jitter while the hand rests
%              on a target (one turn per stop is kept), and the turns before
%              the first / after the last movement. 0 keeps all hand turns.
%
% Turns are the speed minima found by getNeuralTurns (both on neural_t).
% The decoded direction at a neural turn is data.neural_dir (angle of the
% closest point of the IC manifold, 0-359 deg, 0 = rightward, counterclockwise).
%
% REQUIRES: data.hand_turnId_singleTrial, data.neural_turnId_singleTrial,
%           data.neural_dir, data.neural_t, data.behav_t, data.hand_x,
%           data.hand_y, data.hand_vel
% ADDS data.handTurnDir with one element per hand turn in the vectors:
% - trial, t_hand      : trial and time of the hand turn (s, trial clock)
% - x, y               : hand position at the turn (cm, screen coordinates)
% - t_neural, lag      : time of the closest neural turn and t_neural - t_hand (NaN if none)
% - decoded_dir        : decoded direction at that neural turn (deg, NaN if none)
% and the parameters handTurnDir.maxLag, .minSpeed

    if nargin < 2 || isempty(maxLag)
        maxLag = 0.2;
    end
    if nargin < 3 || isempty(minSpeed)
        minSpeed = 5;
    end

    h = struct('trial', [], 't_hand', [], 'x', [], 'y', [], 't_neural', [], 'lag', [], 'decoded_dir', []);
    for iTrial = 1:data.nTrial
        t_handTurns = data.neural_t(data.hand_turnId_singleTrial(iTrial, :));
        if minSpeed > 0
            t_handTurns = oneTurnPerDip(data, iTrial, t_handTurns, minSpeed);
        end
        ind_neuralTurns = find(data.neural_turnId_singleTrial(iTrial, :));
        t_neuralTurns = data.neural_t(ind_neuralTurns);
        for t_hand = t_handTurns(:)'
            ind_behav = findIndex(t_hand, data.behav_t);
            [t_neural, dir] = deal(nan);
            if ~isempty(t_neuralTurns)
                [lag, k] = min(abs(t_neuralTurns - t_hand));
                if lag <= maxLag
                    t_neural = t_neuralTurns(k);
                    dir = data.neural_dir(ind_neuralTurns(k), iTrial);
                end
            end
            h.trial(end+1, 1) = iTrial;
            h.t_hand(end+1, 1) = t_hand;
            h.x(end+1, 1) = data.hand_x(iTrial, ind_behav);
            h.y(end+1, 1) = data.hand_y(iTrial, ind_behav);
            h.t_neural(end+1, 1) = t_neural;
            h.lag(end+1, 1) = t_neural - t_hand;
            h.decoded_dir(end+1, 1) = dir;
        end
    end
    h.maxLag = maxLag;
    h.minSpeed = minSpeed;
    data.handTurnDir = h;

end

function t_kept = oneTurnPerDip(data, iTrial, t_turns, minSpeed)
% Among the hand turns t_turns, keep the one with the lowest hand speed
% between every two consecutive speed peaks above minSpeed
    v = data.hand_vel(iTrial, :);
    v_noNan = v;
    v_noNan(isnan(v_noNan)) = 0;
    [pk, loc] = findpeaks(v_noNan);
    t_peaks = data.behav_t(loc(pk > minSpeed));
    v_turns = v(findIndices(t_turns, data.behav_t));
    t_kept = [];
    for iPeak = 1:length(t_peaks)-1
        inDip = find(t_turns > t_peaks(iPeak) & t_turns < t_peaks(iPeak+1));
        if ~isempty(inDip)
            [~, iMin] = min(v_turns(inDip));
            t_kept(end+1) = t_turns(inDip(iMin));
        end
    end
end
