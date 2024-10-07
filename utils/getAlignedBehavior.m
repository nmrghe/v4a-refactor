function data = getAlignedBehavior(data, start_code, stop_code, win)
% This function returns aligned data for every successful trial

    if length(start_code)==1 % if trigger codes were provided
        % Define start time for cutting off the period of interest
        start_times = data.event_times(find_event_index_success(start_code, data.event_codes, data.event_dict));
    elseif length(start_code)>1  % if start times were instead provided
        % Define start and stop time for cutting off the period of interest
        start_times = start_code;
    end
    
    if length(stop_code)==1 % if trigger codes were provided
        % Define stop time for cutting off the period of interest
        if strcmp(data.fname(9:end), 'land') && (stop_code==data.event_dict.trialEnd) % end of trial
            stop_times = data.event_times(find_event_index(stop_code, data.event_codes));
        else   
            stop_times = data.event_times(find_event_index_success(stop_code, data.event_codes, data.event_dict));
        end
    elseif length(stop_code)>1  % if stop times were instead provided
        % Define start and stop time for cutting off the period of interest
        stop_times = stop_code;
    end
    
    % Check that the data is consistent
    if length(start_times) ~= length(stop_times)
        error('Mismatch between # of start and stop times.')
    end
    
    nTimes = length(start_times);
    % nan-pad with 50-s of data to start with
    eye_x = nan(nTimes, 50*1e3); 
    eye_y = nan(nTimes, 50*1e3); 
    hand_x = nan(nTimes, 50*1e3); 
    hand_y = nan(nTimes, 50*1e3); 
    behav_t = nan(nTimes, 50*1e3); 
    targon_t = nan(nTimes, data.nReach+1);
    targoff_t = nan(nTimes, data.nReach+1);
    targreached_t = nan(nTimes, data.nReach+1);
    rew_t = nan(nTimes, 1);
    
    for ii = 1:nTimes
        start = start_times(ii);
        stop = stop_times(ii);
        if ~isnan(start) && ~isnan(stop)
            % start_rounded = floor((start*1e3))*1e-3; % include previous ms
            % stop_rounded = ceil((stop*1e3))*1e-3; % include next ms
            % timespan = (start_rounded+win(1)):1e-3:(stop_rounded+win(2));
            % [~, ind2keep] = ismembertol(timespan, floor((data.behav_times*1e3))*1e-3, 0);
            % This is the original code
            behav_time = win(1):0.001:((stop-start)+win(2));
            behav_time = behav_time(1:end-1);
            ind2keep = find(((data.behav_times-start)>win(1)).*((data.behav_times-stop)<win(2)));
            if isempty(ind2keep)
                disp(ii)
                error('error in aligning behavior with task event')
            elseif length(ind2keep)>length(behav_time)
                ind2keep = ind2keep(1:end-1);
            elseif length(ind2keep)<length(behav_time)
                ind2keep = [ind2keep; ind2keep(end)+1];
            end

            % First, I convert the signal of the hand position.
            % This signal is expressed in bits and need to be converted in volts
            % according to the scale of the input card of the NSP (10V for 16bits)
            %
            % For this I just do a linear scaling.
            % The original signal is between -2^15 and +2^15
            % Adding 2^15 makes it between 0 and 2^16
            % Dividing by 2^16 makes it between 0 and 1
            % Multiplying by 10 makes it between 0 and 10
            % Adding -5 makes it between -5 and +5
            eye_x(ii, 1:length(ind2keep)) = (((double(data.behav_data(ind2keep, 1))+2^15)/2^16)*10)+(-5);%data.behav_data(ind2keep, 1);
            eye_y(ii, 1:length(ind2keep)) = (((double(data.behav_data(ind2keep, 2))+2^15)/2^16)*10)+(-5);%data.behav_data(ind2keep, 2);
            hand_x(ii, 1:length(ind2keep)) = (((double(data.behav_data(ind2keep, 3))+2^15)/2^16)*10)+(-5);%data.behav_data(ind2keep, 3);
            hand_y(ii, 1:length(ind2keep)) = (((double(data.behav_data(ind2keep, 4))+2^15)/2^16)*10)+(-5);%data.behav_data(ind2keep, 4);
            
%             disp(ii)
            behav_t(ii, 1:length(ind2keep)) = behav_time(1:length(ind2keep));%timespan - start_rounded;%
            targoff_t(ii, :) = data.targoff_times(ii, :)-start;
            targon_t(ii, :) = data.targon_times(ii, :)-start;
            targreached_t(ii, :) = data.targreached_times(ii, :)-start;
            rew_t(ii, :) = data.rew_times(ii, :)-start;
        else
            eye_x(ii, 1:length(ind2keep)) = nan;
            eye_y(ii, 1:length(ind2keep)) = nan;
            hand_x(ii, 1:length(ind2keep)) = nan;
            hand_y(ii, 1:length(ind2keep)) = nan;
            
            behav_t(ii, 1:length(ind2keep)) = nan;
            targoff_t(ii, :) = nan;
            targon_t(ii, :) = nan;
            targreached_t(ii, :) = nan;
            rew_t(ii, :) = nan;
        end
    end
    % Compute the longest trial duration to truncate the nan-padded data
    [ind_trunc, trial_max] = max(sum(~isnan(behav_t), 2));
    
    % The signal in volt needs to be converted back in cm using the ranges
    % obtained above from the range table.
    %
    % For this I just do a linear scaling.
    % The original signal is between -5 and +5
    % Adding 5 makes it between 0 and 10
    % Dividing by 10 makes it between 0 and 1
    % Multiplying by the range in cm makes it between 0 and range
    % Adding the minimum of the range makes it between the minimum of the 
    % range and the maximum of the range 
    eye_x = (((eye_x+5)/10).*(data.header.range.eyeXmax-data.header.range.eyeXmin))+data.header.range.eyeXmin;
    eye_y = (((eye_y+5)/10).*(data.header.range.eyeYmax-data.header.range.eyeYmin))+data.header.range.eyeYmin;
    hand_x = (((hand_x+5)/10).*(data.header.range.handXmax-data.header.range.handXmin))+data.header.range.handXmin;
    hand_y = (((hand_y+5)/10).*(data.header.range.handYmax-data.header.range.handYmin))+data.header.range.handYmin;
    
    % Store data in a structure
    data.eye_x = eye_x(:, 1:ind_trunc);
    data.eye_y = eye_y(:, 1:ind_trunc);
    data.hand_x = hand_x(:, 1:ind_trunc);
    data.hand_y = hand_y(:, 1:ind_trunc);
    data.behav_t = behav_t(trial_max, 1:ind_trunc); % only one vector
    data.behav_wbin = 0.001; % s
    
    hand_vel = nan(size(data.behav_t)); 
    hand_accel = nan(size(data.behav_t));  
    hand_jerk = nan(size(data.behav_t)); 
    hand_dir = nan(size(data.behav_t)); 
    for ii = 1:nTimes
        start = start_times(ii);
        stop = stop_times(ii);
        if ~isnan(start) && ~isnan(stop)
            [vel, accel, dir, jerk] = getHandKinematics(data.hand_x(ii, :), data.hand_y(ii, :));
            hand_vel(ii, :) = vel;
            hand_accel(ii, :) = accel;
            hand_jerk(ii, :) = jerk;
            hand_dir(ii, :) = dir;
        else
            hand_vel(ii, :) = nan;
            hand_accel(ii, :) = nan;
            hand_jerk(ii, :) = nan;
            hand_dir(ii, :) = nan;
        end
    end
    
    data.hand_vel = hand_vel(:, 1:ind_trunc);
    data.hand_accel = hand_accel(:, 1:ind_trunc);
    data.hand_jerk = hand_jerk(:, 1:ind_trunc);
    data.hand_dir = hand_dir(:, 1:ind_trunc);
    
    % Store time at which each target was reached. The order is the same as
    % the order target were reached (refer to data.reachseq)
    data.targon_t = targon_t; 
    data.targoff_t = targoff_t; 
    data.targreached_t = targreached_t; 
    data.rew_t = rew_t;
    
    trigger_codes = struct2cell(data.event_dict);
    trigger_labels = fieldnames(data.event_dict);
    
    if length(start_code)==1 % if trigger codes were provided
        trig_start = trigger_labels([trigger_codes{:}]==start_code);
        data.start_label = trig_start{1};
    elseif length(start_code)>1  % if start and stop times were instead provided
        data.start_label = 'movement';
    end
    if length(stop_code)==1 % if trigger codes were provided
        trig_stop = trigger_labels([trigger_codes{:}]==stop_code);
        data.stop_label = trig_stop{1};
    elseif length(stop_code)>1  % if start and stop times were instead provided
        data.stop_label = 'movement';
    end
    data.win = win;

end

