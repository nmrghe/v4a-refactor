function data = getStateAlignedPerTarg(data, alignment, win)

    data.state_perTarg_win.(alignment) = win;
    data.state_perTarg_t.(alignment) = win(1):data.neural_wbin:win(2);

    % Compute behavioral and neural states aligned to target onset
    % but only for constrained reaches
    for iMove = 1:data.nMove
        for iTrial = 1:data.nTrial
            switch alignment
                case 'alignedTarg'
                    trigger_t = data.targon_t(iTrial, iMove+1);
                case 'alignedMove'
                    trigger_t = data.targon_t(iTrial, iMove+1)+data.RT(iTrial, iMove);
            end

            t_targ_reached = data.targreached_t(iTrial, iMove+1);
            RT = data.RT(iTrial, iMove);
    
            % For all times, store the corresponding state value
            for ii = 1:length(data.state_perTarg_t.(alignment))
                tt = data.state_perTarg_t.(alignment)(ii);
                t_curr = trigger_t + tt;
                ind_t_neural = findIndex(t_curr, data.neural_t);
                ind_t_behav = findIndex(t_curr, data.behav_t);
                data.proj2D_singletrial_perTarg.(alignment){iMove}(ii, :, iTrial) = data.proj2D_singletrial_state(ind_t_neural, :, iTrial);
                data.projPCs_singletrial_perTarg.(alignment){iMove}(ii, :, iTrial) = data.projPCs_singletrial_state(ind_t_neural, :, iTrial);
                % data.state_neural_mapped_perTarg{iTarg}(ii, :, iTrial)= ...
                % data.proj2D_singletrial_state(ind_t_neural, :, iTrial)*data.transform.T + data.transform.c(1, :);
                data.hand_x_perTarg.(alignment){iMove}(iTrial, ii) = data.hand_x(iTrial, ind_t_behav);
                data.hand_y_perTarg.(alignment){iMove}(iTrial, ii) = data.hand_y(iTrial, ind_t_behav);
                data.eye_x_perTarg.(alignment){iMove}(iTrial, ii) = data.eye_x(iTrial, ind_t_behav);
                data.eye_y_perTarg.(alignment){iMove}(iTrial, ii) = data.eye_y(iTrial, ind_t_behav);
                data.state_postRT_perTarg.(alignment){iMove}(ii, iTrial) = (tt>=RT);
                data.state_preTargReached_perTarg.(alignment){iMove}(ii, iTrial) = (t_curr<t_targ_reached);
                data.hand_dir_perTarg.(alignment){iMove}(iTrial, ii) = data.hand_dir(iTrial, ind_t_behav);
            end
        end
    end
 
end
