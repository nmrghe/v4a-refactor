function data = getReachSequence(data)
% This function stores the reach sequences for every trial, as well as the
% time in the session where each targ was reached

    % Find the number of unique TP and unique target shown 
    data.nTP = length(data.header.trialProtocols);
    data.nTarg = length(data.header.target);

    % Find the TP for all trials
    data.TP = double(data.event_codes(find_event_index_success(data.event_dict.preTP, data.event_codes, data.event_dict)+1));
    data.nTrial = size(data.TP, 1);

    ind_start = find_event_index_success(data.event_dict.trialStart, data.event_codes, data.event_dict);
    switch data.task
        case 'land'
            data.nReach = 3;
            data.nMove = 3;
            ind_stop = find_event_index(data.event_dict.targ4off, data.event_codes); % use targ4off as stop trigger
        case 'draw' 
            data.nReach = 6;
            data.nMove = 0;
            ind_stop = find_event_index_success(data.event_dict.rew, data.event_codes, data.event_dict); % use reward as stop trigger
        case 'codraw'
            data.nReach = 6;
            data.nMove = 1;
            ind_stop = find_event_index_success(data.event_dict.rew, data.event_codes, data.event_dict); % use reward as stop trigger
    end
    ind_rew = find_event_index(data.event_dict.rew, data.event_codes);
    
    if length(ind_start) ~= length(ind_stop)
        disp('Error - mismatch between start and stop indices')
    end

    for iTrial=1:length(ind_start)
        trial_codes = data.event_codes(ind_start(iTrial):ind_stop(iTrial));
        for iTarg = 1:(data.nReach+1)
            targXoff_code           = 20000 + iTarg*10;
            targXon_code            = 20001 + iTarg*10;
            targXreached_code       = 50001 + iTarg*10; % note that this code is sometimes missing for target 1
            ind_all_targXoff        = find(trial_codes==targXoff_code);
            ind_all_targXon         = find(trial_codes==targXon_code);
            ind_all_targXreached    = find(trial_codes==targXreached_code);
            if iTarg == 1
                data.attempts(iTrial, 1) = length(ind_all_targXoff);
            end
            if ~isempty(ind_all_targXoff)
                ind_last_targXoff(iTarg) = ind_all_targXoff(end);
                targ_off_times(iTrial, iTarg) = data.event_times(ind_start(iTrial)-1+ind_last_targXoff(iTarg));
            else
                targ_off_times(iTrial, iTarg) = nan;
            end
            if ~isempty(ind_all_targXon)
                ind_last_targXon(iTarg) = ind_all_targXon(end);
                targ_on_times(iTrial, iTarg) = data.event_times(ind_start(iTrial)-1+ind_last_targXon(iTarg));
            else
                targ_on_times(iTrial, iTarg) = nan;
            end
            if ~isempty(ind_all_targXreached)
                ind_last_targXreached(iTarg) = ind_all_targXreached(end);
                targ_reached_times(iTrial, iTarg) = data.event_times(ind_start(iTrial)-1+ind_last_targXreached(iTarg));
            else
                targ_reached_times(iTrial, iTarg) = nan;
            end
        end
        rew_times(iTrial, 1) = data.event_times(ind_rew(iTrial));
        [~, ind_sorted] = sort(ind_last_targXoff); % reorder in the order they were reached
        % Define the order in which each target number was reached
        switch data.task
        case 'land' 
            data.target_seq(iTrial, :) = data.header.trialProtocols(data.TP(iTrial)).targetList;
        case 'codraw'
            data.target_seq(iTrial, :) = ind_sorted; 
        end
        targoff_times(iTrial, :) = targ_off_times(iTrial, ind_sorted);
        targon_times(iTrial, :) = targ_on_times(iTrial, ind_sorted);
        targreached_times(iTrial, :) = targ_reached_times(iTrial, ind_sorted);
    end
    data.targoff_times = targoff_times;
    data.targon_times = targon_times;
    data.targreached_times = targreached_times;
    data.rew_times = rew_times;

end