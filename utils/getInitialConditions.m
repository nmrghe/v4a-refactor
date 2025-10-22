function data = getInitialConditions(data)

    % Compute the IC and initial hand dir for all targets using bootstrap
    nBoot = 100;
    for iMove = 1:data.nMove
        for iTrial = 1:data.nTrial            
            t_dir_change = data.neural_turn_t_perTarg(iTrial, iMove);
            ind_dirChange_trial = findIndex(t_dir_change, data.state_perTarg_t.alignedTarg);
            data.IC_per_trial{iMove}(iTrial, :) = ...
                [data.proj2D_singletrial_perTarg.alignedTarg{iMove}(ind_dirChange_trial, 1, iTrial), ...
                data.proj2D_singletrial_perTarg.alignedTarg{iMove}(ind_dirChange_trial, 2, iTrial)];
        end
        % Here define IC based on the single-trial trajectory
        for iCond = 1:data.nCond
            indCond = find(data.cond == iCond);
            for iBoot = 1:nBoot
                indCond_boot = datasample(indCond, length(indCond));
                M = [];
                for iTrial_boot = indCond_boot'
                    t_dir_change = data.neural_turn_t_perTarg(iTrial_boot, iMove);
                    ind_dirChange_trial = findIndex(t_dir_change, data.state_perTarg_t.alignedTarg);
                    M = [M; data.proj2D_singletrial_perTarg.alignedTarg{iMove}(ind_dirChange_trial, 1, iTrial_boot), ...
                            data.proj2D_singletrial_perTarg.alignedTarg{iMove}(ind_dirChange_trial, 2, iTrial_boot)];
                end
                data.IC{iMove}(iCond, :, iBoot) = nanmean(M, 1);
            end
        end
        % % Here define IC based on the trial-avg trajectory
        % for iCond = 1:data.nCond
        %     indCond = find(data.cond == iCond);
        %     ind_dir_change = find(data.state_perTarg_t.alignedTarg == data.neural_turn_t_avgCond_perTarg(iCond, iMove), 1);
        %     for iBoot = 1:nBoot
        %         indCond_boot = datasample(indCond, length(indCond));
        %         data.IC{iMove}(iCond, :, iBoot) = ...
        %         [nanmean(data.proj2D_singletrial_perTarg.alignedTarg{iMove}(ind_dir_change, 1, indCond_boot), 3), ...
        %         nanmean(data.proj2D_singletrial_perTarg.alignedTarg{iMove}(ind_dir_change, 2, indCond_boot), 3)];
        %     end
        % end
    end
end

