function data = getAlignedBehavior(data, start_code, stop_code, win)
%GETALIGNEDBEHAVIOR cut the continuous eye/hand signals into trials,
% convert them to cm and compute the hand kinematics.
%
% data = getAlignedBehavior(data, start_code, stop_code, win)
% - start_code : event code marking the trial start (e.g. event_dict.targ1off),
%                or [nTrial x 1] start times (in s, session clock)
% - stop_code  : event code marking the trial end (e.g. event_dict.rew),
%                or [nTrial x 1] stop times
% - win        : [1 x 2] offsets (in s) added before start / after stop
%
% Every trial is cut from start+win(1) to stop+win(2) and NaN-padded to
% the length of the longest trial. Time 0 is the start event.
%
% REQUIRES: data.behav_data, data.behav_times, data.event_*, data.header.range,
%           data.targ*_times, data.rew_times (see getReachSequence)
% ADDS:
% - behav_t [1 x nTimeBehav], behav_wbin (= 1 ms)
% - eye_x, eye_y, hand_x, hand_y : [nTrial x nTimeBehav] in cm
% - hand_vel, hand_accel, hand_jerk, hand_dir : [nTrial x nTimeBehav]
% - targon_t, targoff_t, targreached_t [nTrial x nReach+1], rew_t [nTrial x 1]:
%   event times relative to the start event
% - start_label, stop_label, win

    behav_wbin = 0.001; % behavior is sampled at 1 kHz

    start_times = eventTimes(data, start_code, false);
    is_land_trialEnd = strcmp(data.fname(9:end), 'land') && isscalar(stop_code) ...
        && stop_code == data.event_dict.trialEnd;
    stop_times = eventTimes(data, stop_code, is_land_trialEnd);
    if length(start_times) ~= length(stop_times)
        error('Mismatch between # of start and stop times.')
    end

    % Columns of behav_data: 1 eyeX, 2 eyeY, 3 handX, 4 handY (raw bits)
    r = data.header.range;
    channels = {'eye_x', 1, r.eyeXmin, r.eyeXmax; 'eye_y', 2, r.eyeYmin, r.eyeYmax; ...
                'hand_x', 3, r.handXmin, r.handXmax; 'hand_y', 4, r.handYmin, r.handYmax};

    nTrial = length(start_times);
    maxLength = 50*1e3; % pre-allocate 50 s of data per trial
    behav_t = nan(nTrial, maxLength);
    for iCh = 1:size(channels, 1)
        sig.(channels{iCh, 1}) = nan(nTrial, maxLength);
    end
    data.targon_t = nan(nTrial, data.nReach+1);
    data.targoff_t = nan(nTrial, data.nReach+1);
    data.targreached_t = nan(nTrial, data.nReach+1);
    data.rew_t = nan(nTrial, 1);

    is_valid = ~isnan(start_times) & ~isnan(stop_times);
    for iTrial = find(is_valid)'
        start = start_times(iTrial);
        stop = stop_times(iTrial);

        % Samples between start+win(1) and stop+win(2)
        trial_time = win(1):behav_wbin:((stop-start)+win(2));
        trial_time = trial_time(1:end-1);
        ind = find((data.behav_times - start > win(1)) & (data.behav_times - stop < win(2)));
        if isempty(ind)
            disp(iTrial)
            error('error in aligning behavior with task event')
        end
        % Match the number of samples to the time vector (off by one sample)
        if length(ind) > length(trial_time)
            ind = ind(1:end-1);
        elseif length(ind) < length(trial_time)
            ind = [ind; ind(end)+1];
        end
        n = length(ind);

        for iCh = 1:size(channels, 1)
            [name, col, cmMin, cmMax] = channels{iCh, :};
            sig.(name)(iTrial, 1:n) = bits2cm(data.behav_data(ind, col), cmMin, cmMax);
        end
        behav_t(iTrial, 1:n) = trial_time(1:n);

        % Task events relative to the start event
        data.targoff_t(iTrial, :) = data.targoff_times(iTrial, :) - start;
        data.targon_t(iTrial, :) = data.targon_times(iTrial, :) - start;
        data.targreached_t(iTrial, :) = data.targreached_times(iTrial, :) - start;
        data.rew_t(iTrial, :) = data.rew_times(iTrial, :) - start;
    end

    % Truncate the NaN-padding to the longest trial
    [nTimeMax, iTrialMax] = max(sum(~isnan(behav_t), 2));
    for iCh = 1:size(channels, 1)
        data.(channels{iCh, 1}) = sig.(channels{iCh, 1})(:, 1:nTimeMax);
    end
    data.behav_t = behav_t(iTrialMax, 1:nTimeMax);
    data.behav_wbin = behav_wbin;

    % Hand kinematics
    data.hand_vel = nan(nTrial, nTimeMax);
    data.hand_accel = nan(nTrial, nTimeMax);
    data.hand_jerk = nan(nTrial, nTimeMax);
    data.hand_dir = nan(nTrial, nTimeMax);
    for iTrial = find(is_valid)'
        [vel, accel, dir, jerk] = getHandKinematics(data.hand_x(iTrial, :), data.hand_y(iTrial, :));
        data.hand_vel(iTrial, :) = vel;
        data.hand_accel(iTrial, :) = accel;
        data.hand_jerk(iTrial, :) = jerk;
        data.hand_dir(iTrial, :) = dir;
    end

    data.start_label = eventLabel(data, start_code);
    data.stop_label = eventLabel(data, stop_code);
    data.win = win;

end

function t = eventTimes(data, code, allTrials)
% Session times of an event code in every successful trial (or in all
% trials if allTrials), or the times themselves if a vector was given
    if ~isscalar(code)
        t = code;
    elseif allTrials
        t = data.event_times(findEventIndex(code, data.event_codes));
    else
        t = data.event_times(findEventIndexSuccess(code, data.event_codes, data.event_dict));
    end
end

function label = eventLabel(data, code)
% Name of an event code in data.event_dict ('movement' if times were given)
    if ~isscalar(code)
        label = 'movement';
        return
    end
    codes = struct2cell(data.event_dict);
    names = fieldnames(data.event_dict);
    match = names([codes{:}] == code);
    label = match{1};
end

function cm = bits2cm(raw, cmMin, cmMax)
% Convert a raw 16-bit analog signal into cm:
% bits [-2^15, 2^15] -> volts [-5, 5] (10 V range of the NSP input card)
% -> cm [cmMin, cmMax] (range from the task's range table)
    volts = (((double(raw) + 2^15)/2^16)*10) + (-5);
    cm = (((volts + 5)/10) .* (cmMax - cmMin)) + cmMin;
end
