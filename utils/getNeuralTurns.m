function data = getNeuralTurns(data)
% Find neural and behavioral turns in the 2D trajectories based on min
% speed
    
    data.neural_turnId_singleTrial = false(data.nTrial, length(data.neural_t));
    % data.neural_turnMag_singleTrial = zeros(data.nTrial, length(data.neural_t));
    data.neural_vel_peakId_singleTrial = false(data.nTrial, length(data.neural_t));
    % data.neural_vel_peakMag_singleTrial = zeros(data.nTrial, length(data.neural_t));
    data.hand_turnId_singleTrial = false(data.nTrial, length(data.neural_t));
    % data.hand_turnMag_singleTrial = zeros(data.nTrial, length(data.neural_t));
    data.hand_vel_peakId_singleTrial = false(data.nTrial, length(data.neural_t));
    % data.hand_vel_peakMag_singleTrial = zeros(data.nTrial, length(data.neural_t));

    for iTrial = 1:data.nTrial
        neuralX = data.proj2D_singletrial_state(:, 1, iTrial);
        neuralY = data.proj2D_singletrial_state(:, 2, iTrial);
        [velocity, acceleration, direction, jerk] = getNeuralKinematics(neuralX, neuralY);
        data.neural_vel(:, iTrial) = velocity;
        data.neural_accel(:, iTrial) = acceleration;

        [~, ind_neural_vel_peaks] = findpeaks(velocity);
        [~, ind_neural_turns] = findpeaks(-velocity);

        data.neural_vel_peakId_singleTrial(iTrial, ind_neural_vel_peaks) = true;
        % data.neural_vel_peakMag_singleTrial(iTrial, ind_neural_vel_peaks) = 1;
        data.neural_turnId_singleTrial(iTrial, ind_neural_turns) = true; 
        % data.neural_turnMag_singleTrial(iTrial, ind_neural_turns) = 1; 

        hand_velocity = interp1(data.behav_t, data.hand_vel(iTrial, :), data.neural_t);
        [~, ind_hand_vel_peaks] = findpeaks(hand_velocity);
        [~, ind_hand_turns] = findpeaks(-hand_velocity);

        data.hand_vel_peakId_singleTrial(iTrial, ind_hand_vel_peaks) = true;
        % data.hand_vel_peakMag_singleTrial(iTrial, ind_hand_vel_peaks) = 1;
        data.hand_turnId_singleTrial(iTrial, ind_hand_turns) = true; 
        % data.hand_turnMag_singleTrial(iTrial, ind_hand_turns) = 1; 

    end

    % Then align the info to each target onset and keep only the main turn
    for iTarg = 1:data.nMove
        % First do it based on condition-average
        data.neural_turnId_avgCond_perTarg{iTarg} = false(data.nCond, length(data.state_perTarg_t.alignedTarg));
        % data.neural_turnMag_avgCond_perTarg{iTarg} = zeros(data.nCond, length(data.state_perTarg_t.alignedTarg));
        for iCond = 1:data.nCond
            idCond = (data.cond == iCond);
            M = nanmean(data.proj2D_singletrial_perTarg.alignedTarg{iTarg}(:, :, idCond), 3);
            neuralX = M(:, 1);
            neuralY = M(:, 2);

            velocity = getNeuralKinematics(neuralX, neuralY);

            [~, ind_neural_turns] = findpeaks(-velocity);

            data.neural_turnId_avgCond_perTarg{iTarg}(iCond, ind_neural_turns) = true;
            % data.neural_turnMag_avgCond_perTarg{iTarg}(iCond, ind_neural_turns) = 1;
        
            % t_search_min = nanmean(data.RT(:, iTarg))-0.15;
            % % t_search_min = 0.02; % 0.02 works well for J, 0.1 well for Y
            % t_search_max = 0.6;
            % 
            % t_turn = data.neural_t(ind_neural_turns(find(data.neural_t(ind_neural_turns)>t_search_min, 1)));
            % if ~isempty(t_turn) && t_turn<t_search_max
            %     data.neural_turn_t_avgCond_perTarg(iCond, iTarg) = t_turn;
            % else
            %     data.neural_turn_t_avgCond_perTarg(iCond, iTarg) = nan;
            % end

            % take neural turn closest to RT to tag the most likely IC
            [~, ind_min] = min(abs(data.neural_t(ind_neural_turns)-nanmean(data.RT(:, iTarg))));
            t_turn = data.neural_t(ind_neural_turns(ind_min));
            if ~isempty(t_turn)
                data.neural_turn_t_avgCond_perTarg(iCond, iTarg) = t_turn;
            else
                data.neural_turn_t_avgCond_perTarg(iCond, iTarg) = nan;
            end
            
        end

        data.neural_turnId_perTarg{iTarg} = false(data.nTrial, length(data.state_perTarg_t.alignedTarg));
        % data.neural_turnMag_perTarg{iTarg} = zeros(data.nTrial, length(data.state_perTarg_t.alignedTarg));
        for iTrial = 1:data.nTrial
            M = data.proj2D_singletrial_perTarg.alignedTarg{iTarg}(:, :, iTrial);
            neuralX = M(:, 1);
            neuralY = M(:, 2);

            velocity = getNeuralKinematics(neuralX, neuralY);

            [~, ind_neural_turns] = findpeaks(-velocity);

            data.neural_turnId_perTarg{iTarg}(iTrial, ind_neural_turns) = true;
            % data.neural_turnMag_perTarg{iTarg}(iTrial, ind_neural_turns) = 1;

            % t_turn = data.neural_t(ind_neural_turns(find(data.neural_t(ind_neural_turns)>t_search_min, 1)));
            % if ~isempty(t_turn) && t_turn<t_search_max
            %     data.neural_turn_t_perTarg(iTrial, iTarg) = t_turn;
            % else
            %     data.neural_turn_t_perTarg(iTrial, iTarg) = nan;
            % end

            % take neural turn closest to RT to tag the most likely IC
            [~, ind_min] = min(abs(data.neural_t(ind_neural_turns)-data.RT(iTrial, iTarg)));
            t_turn = data.neural_t(ind_neural_turns(ind_min));

            if ~isempty(t_turn)
                data.neural_turn_t_perTarg(iTrial, iTarg) = t_turn;
            else
                data.neural_turn_t_perTarg(iTrial, iTarg) = nan;
            end

        end

    end

end
