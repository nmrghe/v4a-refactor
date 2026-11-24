function data = getNeuralTurns(data)
%GETNEURALTURNS find the "turns" of the neural trajectories (local minima
% of neural speed) and of the hand (local minima of hand speed), and tag
% the main neural turn of every movement.
%
% data = getNeuralTurns(data)
%
% The speed of the 2D neural trajectory (prep subspace) is computed with
% getNeuralKinematics. Hand speed is resampled on neural_t.
%
% REQUIRES: data.proj2D_singletrial_state, data.proj2D_singletrial_perTarg.alignedTarg,
%           data.state_perTarg_t.alignedTarg (see getStateAlignedPerTarg),
%           data.hand_vel, data.RT, data.cond
% ADDS:
% - neural_vel, neural_accel : [nTimeNeural x nTrial] speed/accel of the trajectory
% - neural_turnId_singleTrial, neural_vel_peakId_singleTrial,
%   hand_turnId_singleTrial, hand_vel_peakId_singleTrial :
%   [nTrial x nTimeNeural] true at speed minima (turns) / maxima (peaks)
% For every movement iMove (trajectories aligned on target onset):
% - neural_turnId_perTarg{iMove}        : [nTrial x nT] true at neural turns
% - neural_turnId_avgCond_perTarg{iMove}: [nCond x nT] same, condition-averaged trajectory
% - neural_turn_t_perTarg (iTrial, iMove)        : main turn = the turn closest to the RT
% - neural_turn_t_avgCond_perTarg (iCond, iMove) : same, closest to the mean RT
%   (time in s from target onset, NaN if no turn)

    nTime = length(data.neural_t);
    data.neural_turnId_singleTrial = false(data.nTrial, nTime);
    data.neural_vel_peakId_singleTrial = false(data.nTrial, nTime);
    data.hand_turnId_singleTrial = false(data.nTrial, nTime);
    data.hand_vel_peakId_singleTrial = false(data.nTrial, nTime);

    % ---- Turns along the whole trial
    for iTrial = 1:data.nTrial
        traj = data.proj2D_singletrial_state(:, :, iTrial);
        [velocity, acceleration] = getNeuralKinematics(traj(:, 1), traj(:, 2));
        data.neural_vel(:, iTrial) = velocity;
        data.neural_accel(:, iTrial) = acceleration;
        [data.neural_vel_peakId_singleTrial(iTrial, :), data.neural_turnId_singleTrial(iTrial, :)] = ...
            speedExtrema(velocity, nTime);

        hand_velocity = interp1(data.behav_t, data.hand_vel(iTrial, :), data.neural_t);
        [data.hand_vel_peakId_singleTrial(iTrial, :), data.hand_turnId_singleTrial(iTrial, :)] = ...
            speedExtrema(hand_velocity, nTime);
    end

    % ---- Main turn of each movement (trajectories aligned on target onset)
    t = data.state_perTarg_t.alignedTarg; % time from target onset
    for iMove = 1:data.nMove
        traj_perTarg = data.proj2D_singletrial_perTarg.alignedTarg{iMove}; % time x 2 x trial

        % Condition-averaged trajectories: turn closest to the mean RT
        data.neural_turnId_avgCond_perTarg{iMove} = false(data.nCond, length(t));
        for iCond = 1:data.nCond
            traj = nanmean(traj_perTarg(:, :, data.cond == iCond), 3);
            ind_turns = trajectoryTurns(traj);
            data.neural_turnId_avgCond_perTarg{iMove}(iCond, ind_turns) = true;
            data.neural_turn_t_avgCond_perTarg(iCond, iMove) = ...
                turnClosestTo(t(ind_turns), nanmean(data.RT(:, iMove)));
        end

        % Single trials: turn closest to the trial's RT
        data.neural_turnId_perTarg{iMove} = false(data.nTrial, length(t));
        for iTrial = 1:data.nTrial
            ind_turns = trajectoryTurns(traj_perTarg(:, :, iTrial));
            data.neural_turnId_perTarg{iMove}(iTrial, ind_turns) = true;
            data.neural_turn_t_perTarg(iTrial, iMove) = ...
                turnClosestTo(t(ind_turns), data.RT(iTrial, iMove));
        end
    end

end

function [isPeak, isTrough] = speedExtrema(speed, nTime)
% Logical masks of the local maxima (peaks) and minima (turns) of a speed profile
    isPeak = false(1, nTime);
    isTrough = false(1, nTime);
    [~, ind_peaks] = findpeaks(speed);
    [~, ind_troughs] = findpeaks(-speed);
    isPeak(ind_peaks) = true;
    isTrough(ind_troughs) = true;
end

function ind_turns = trajectoryTurns(traj)
% Indices of the speed minima of a 2D trajectory [nTime x 2]
    velocity = getNeuralKinematics(traj(:, 1), traj(:, 2));
    [~, ind_turns] = findpeaks(-velocity);
end

function t_turn = turnClosestTo(t_turns, t_ref)
% Turn time closest to t_ref (NaN if there is no turn)
    [~, ind_min] = min(abs(t_turns - t_ref));
    t_turn = t_turns(ind_min);
    if isempty(t_turn)
        t_turn = nan;
    end
end
