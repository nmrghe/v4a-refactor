function data = getInitialConditions(data)
%GETINITIALCONDITIONS neural "initial condition" (IC) of every movement:
% the state of the 2D neural trajectory at its main turn.
%
% data = getInitialConditions(data)
%
% REQUIRES: data.neural_turn_t_perTarg (see getNeuralTurns),
%           data.proj2D_singletrial_perTarg.alignedTarg, data.state_perTarg_t.alignedTarg
% ADDS, for every movement iMove:
% - IC_per_trial{iMove} : [nTrial x 2] single-trial IC
% - IC{iMove}           : [nCond x 2 x nBoot] condition-averaged IC for
%                         each bootstrap resample of the trials (nBoot = 100)

    nBoot = 100;
    t = data.state_perTarg_t.alignedTarg;

    for iMove = 1:data.nMove
        % Single-trial ICs: state at the time of the main neural turn
        traj = data.proj2D_singletrial_perTarg.alignedTarg{iMove}; % time x 2 x trial
        ind_turn = findIndices(data.neural_turn_t_perTarg(:, iMove), t);
        IC_trial = nan(data.nTrial, 2);
        for iTrial = 1:data.nTrial
            IC_trial(iTrial, :) = traj(ind_turn(iTrial), 1:2, iTrial);
        end
        data.IC_per_trial{iMove} = IC_trial;

        % Condition-averaged ICs, bootstrapped across trials
        for iCond = 1:data.nCond
            indCond = find(data.cond == iCond);
            for iBoot = 1:nBoot
                indCond_boot = datasample(indCond, length(indCond));
                data.IC{iMove}(iCond, :, iBoot) = nanmean(IC_trial(indCond_boot, :), 1);
            end
        end
    end

end
