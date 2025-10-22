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

% %%% OLD IMPLEMENTATION - using local angles to detect turns 
% 
% function data = getNeuralTurns(data)
% % Identify time points where the neural trajectory makes sharp turns
% 
%     % First locate ALL neural turns on every single trial
%     for iTrial = 1:data.nTrial
%         % get the instantaneous state and time derivative of the state
%         X = data.proj2D_singletrial_state(:, :, iTrial);
%         [id_max, prom_max] = getTurnInfo(X, 2);
%         data.neural_turnId_singleTrial(iTrial, :) = id_max;
%         data.neural_turnMag_singleTrial(iTrial, :) = prom_max;
%     end
% 
%     iTrial = 1; figure; plot(data.proj2D_singletrial_state(:, 1, iTrial), data.proj2D_singletrial_state(:, 2, iTrial), 'k-')
%     hold on; plot(data.proj2D_singletrial_state(data.neural_turnMag_singleTrial(iTrial, :)>1, 1, iTrial), ...
%         data.proj2D_singletrial_state(data.neural_turnMag_singleTrial(iTrial, :)>1, 2, iTrial), 'k.')
% 
% 
%     % Second locate ALL hand turns on every single trial
%     for iTrial = 1:data.nTrial
%         % get the instantaneous state and time derivative of the state
%         hand_x_interp = interp1(data.behav_t, data.hand_x(iTrial, :)', data.neural_t);
%         hand_y_interp = interp1(data.behav_t, data.hand_y(iTrial, :)', data.neural_t);
%         X = [hand_x_interp hand_y_interp];
%         [id_max, prom_max] = getTurnInfo(X, 2);
%         data.hand_turnId_singleTrial(iTrial, :) = id_max;
%         data.hand_turnMag_singleTrial(iTrial, :) = prom_max;
%     end
% 
%     iTrial = 1; figure; plot(data.hand_x(iTrial, :), data.hand_y(iTrial, :), 'k-')
%     hand_x_interp = interp1(data.behav_t, data.hand_x(iTrial, :)', data.neural_t);
%     hand_y_interp = interp1(data.behav_t, data.hand_y(iTrial, :)', data.neural_t);
%     hold on; plot(hand_x_interp(data.hand_turnMag_singleTrial(iTrial, :)>1), hand_y_interp(data.hand_turnMag_singleTrial(iTrial, :)>1), 'k.')
% 
%     % Then align the info to each target onset and keep only the main turn
%     for iTarg = 1:data.nMove
%         % First do it based on condition-average
%         for iCond = 1:data.nCond
%             idCond = (data.cond == iCond);
%             X = nanmean(data.proj2D_singletrial_perTarg.alignedTarg{iTarg}(:, :, idCond), 3);
%             [id_max, prom_max] = getTurnInfo(X, 2);
%             data.neural_turnId_avgCond_perTarg{iTarg}(iCond, :) = id_max;
%             data.neural_turnMag_avgCond_perTarg{iTarg}(iCond, :) = prom_max;
% 
%             t_search_min = 0.02;%0.12; % only search for prep state after cutoff
%             t_search_max = 0.5;%0.43; % only search for prep state before cutoff
%             ind_max = find(id_max);
%             prom_max = prom_max(id_max);
%             [~, ind_sort]= sort(prom_max, 'descend');
%             ind_max_sorted = ind_max(ind_sort);
%             ind_first = find((data.state_perTarg_t.alignedTarg(ind_max_sorted)>t_search_min).*(data.state_perTarg_t.alignedTarg(ind_max_sorted)<t_search_max), 1);
%             if ~isempty(ind_first)
%                 ind_dir_change = find(data.state_perTarg_t.alignedTarg == data.state_perTarg_t.alignedTarg(ind_max_sorted(ind_first)), 1);
%                 data.neural_turn_t_avgCond_perTarg(iCond, iTarg) = data.state_perTarg_t.alignedTarg(ind_dir_change);
%             else
%                 data.neural_turn_t_avgCond_perTarg(iCond, iTarg) = nan;
%             end
%         end
% 
%         for iTrial = 1:data.nTrial  
%             % get the instantaneous state and time derivative of the state
%             X = data.proj2D_singletrial_perTarg.alignedTarg{iTarg}(:, :, iTrial);
%             [id_max, prom_max] = getTurnInfo(X, 2);
%             data.neural_turnId_perTarg{iTarg}(iTrial, :) = id_max;
%             data.neural_turnMag_perTarg{iTarg}(iTrial, :) = prom_max;
% 
%             t_search_min = 0.02;%0.10; % only search for prep state after cutoff
%             t_search_max = 0.5; % only search for prep state before cutoff
%             ind_max = find(id_max);
%             prom_max = prom_max(id_max);
%             [~, ind_sort]= sort(prom_max, 'descend');
%             ind_max_sorted = ind_max(ind_sort);
%             ind_first = find((data.state_perTarg_t.alignedTarg(ind_max_sorted)>t_search_min).*(data.state_perTarg_t.alignedTarg(ind_max_sorted)<t_search_max), 1);
%             if ~isempty(ind_first)
%                 ind_dir_change = find(data.state_perTarg_t.alignedTarg == data.state_perTarg_t.alignedTarg(ind_max_sorted(ind_first)), 1);
%                 data.neural_turn_t_perTarg(iTrial, iTarg) = data.state_perTarg_t.alignedTarg(ind_dir_change);
%             else
%                 data.neural_turn_t_perTarg(iTrial, iTarg) = nan;
%             end
%         end
%     end
% 
% end
% 
% 
% function [id_max, prom_max] = getTurnInfo(X, nWin)
%     dX = diff(X);
% 
%     % compute angle between local derivative vectors
%     % nWin distance nearby states to consider
%     theta = nan(1, size(X, 1));
%     for iPt = nWin+1:size(X, 1)-nWin
%         v1 = dX(iPt-nWin, :); 
%         if norm(v1)>0
%             v1 = v1/norm(v1);
%         end
%         v2 = dX(iPt+nWin-1, :); 
%         if norm(v2)>0
%             v2 = v2/norm(v2);
%         end
%         theta(iPt) = acos(v1*v2');
%     end
%     [id_max, prom_max] = islocalmax(real(theta));
% end