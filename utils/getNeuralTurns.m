function data = getNeuralTurns(data)
% Identify time points where the neural trajectory makes sharp turns

    % First locate ALL neural turns on every single trial
    for iTrial = 1:data.nTrial
        % get the instantaneous state and time derivative of the state
        X = data.proj2D_singletrial_state(:, :, iTrial);
        [id_max, prom_max] = getTurnInfo(X);
        data.neural_turnId_singleTrial(iTrial, :) = id_max;
        data.neural_turnMag_singleTrial(iTrial, :) = prom_max;
    end

    % Then align the info to each target onset and keep only the main turn
    for iTarg = 1:data.nMove
        % First do it based on condition-average
        for iCond = 1:data.nCond
            idCond = (data.cond == iCond);
            X = nanmean(data.state_neural_perTarg{iTarg}(:, :, idCond), 3);
            [id_max, prom_max] = getTurnInfo(X);
            data.neural_turnId_avgCond_perTarg{iTarg}(iCond, :) = id_max;
            data.neural_turnMag_avgCond_perTarg{iTarg}(iCond, :) = prom_max;

            t_search_min = 0.02;%0.12; % only search for prep state after cutoff
            t_search_max = 0.5;%0.43; % only search for prep state before cutoff
            ind_max = find(id_max);
            prom_max = prom_max(id_max);
            [~, ind_sort]= sort(prom_max, 'descend');
            ind_max_sorted = ind_max(ind_sort);
            ind_first = find((data.state_t_perTarg(ind_max_sorted)>t_search_min).*(data.state_t_perTarg(ind_max_sorted)<t_search_max), 1);
            if ~isempty(ind_first)
                ind_dir_change = find(data.state_t_perTarg == data.state_t_perTarg(ind_max_sorted(ind_first)), 1);
                data.neural_turn_t_avgCond_perTarg(iCond, iTarg) = data.state_t_perTarg(ind_dir_change);
            else
                data.neural_turn_t_avgCond_perTarg(iCond, iTarg) = nan;
            end
        end
            
        for iTrial = 1:data.nTrial  
            % get the instantaneous state and time derivative of the state
            X = data.state_neural_perTarg{iTarg}(:, :, iTrial);
            [id_max, prom_max] = getTurnInfo(X);
            data.neural_turnId_perTarg{iTarg}(iTrial, :) = id_max;
            data.neural_turnMag_perTarg{iTarg}(iTrial, :) = prom_max;
            
            t_search_min = 0.02;%0.10; % only search for prep state after cutoff
            t_search_max = 0.5; % only search for prep state before cutoff
            ind_max = find(id_max);
            prom_max = prom_max(id_max);
            [~, ind_sort]= sort(prom_max, 'descend');
            ind_max_sorted = ind_max(ind_sort);
            ind_first = find((data.state_t_perTarg(ind_max_sorted)>t_search_min).*(data.state_t_perTarg(ind_max_sorted)<t_search_max), 1);
            if ~isempty(ind_first)
                ind_dir_change = find(data.state_t_perTarg == data.state_t_perTarg(ind_max_sorted(ind_first)), 1);
                data.neural_turn_t_perTarg(iTrial, iTarg) = data.state_t_perTarg(ind_dir_change);
            else
                data.neural_turn_t_perTarg(iTrial, iTarg) = nan;
            end
        end
    end

end


function [id_max, prom_max] = getTurnInfo(X)
    dX = diff(X);
    
    % compute angle between local derivative vectors
    nWin = 2; % distance nearby states to consider
    theta = nan(1, size(X, 1));
    for iPt = nWin+1:size(X, 1)-nWin
        v1 = dX(iPt-nWin, :); v1 = v1/norm(v1);
        v2 = dX(iPt+nWin-1, :); v2 = v2/norm(v2);
        theta(iPt) = acos(v1*v2');
    end
    [id_max, prom_max] = islocalmax(theta);
end