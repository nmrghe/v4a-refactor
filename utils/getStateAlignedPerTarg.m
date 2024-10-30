function data = getStateAlignedPerTarg(data)

    % Create a time vector from -100 ms before Targ onset up to the min of 
    % the average time (across target) it takes to reach the next target
    % following its appearance, plus a 100-ms buffer
    t_min = -0.1; % 
    t_max = round(min(mean(data.targreached_t(:, 2:(data.nMove+1))-data.targon_t(:, 2:(data.nMove+1)), 1)), 2);
    data.state_t_perTarg = t_min:data.neural_wbin:(t_max+0.1);

    % Compute behavioral and neural states aligned to target onset
    % but only for constrained reaches
    for iMove = 1:data.nMove
        for iTrial = 1:data.nTrial
            t_targ_on = data.targon_t(iTrial, iMove+1);
            t_targ_reached = data.targreached_t(iTrial, iMove+1);
            RT = data.RT(iTrial, iMove);
    
            % For all times, store the corresponding state value
            for ii = 1:length(data.state_t_perTarg)
                tt = data.state_t_perTarg(ii);
                t_curr = t_targ_on + tt;
                ind_t_neural = findIndex(t_curr, data.neural_t);
                ind_t_behav = findIndex(t_curr, data.behav_t);
                data.state_neural_perTarg{iMove}(ii, :, iTrial) = data.proj2D_singletrial_state(ind_t_neural, :, iTrial);
                % data.state_neural_mapped_perTarg{iTarg}(ii, :, iTrial)= ...
                % data.proj2D_singletrial_state(ind_t_neural, :, iTrial)*data.transform.T + data.transform.c(1, :);
                data.state_hand_perTarg{iMove}(ii, 1, iTrial) = data.hand_x(iTrial, ind_t_behav);
                data.state_hand_perTarg{iMove}(ii, 2, iTrial) = data.hand_y(iTrial, ind_t_behav);
                data.state_eye_perTarg{iMove}(ii, 1, iTrial) = data.eye_x(iTrial, ind_t_behav);
                data.state_eye_perTarg{iMove}(ii, 2, iTrial) = data.eye_y(iTrial, ind_t_behav);
                data.state_postRT{iMove}(ii, iTrial) = (tt>=RT);
                data.state_preTargReached{iMove}(ii, iTrial) = (t_curr<t_targ_reached);
                data.hand_dir_perTarg{iMove}(ii, iTrial) = data.hand_dir(iTrial, ind_t_behav);
            end
        end
    end
 
end

