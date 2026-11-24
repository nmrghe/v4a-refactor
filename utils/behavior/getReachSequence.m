function data = getReachSequence(data)
%GETREACHSEQUENCE trial structure from the event codes: trial protocol
% (TP), order in which targets were reached, and time of every target
% event in each successful trial.
%
% data = getReachSequence(data)
%
% REQUIRES: data.header (targets, trial protocols), data.event_codes,
%           data.event_times, data.event_dict, data.task
% ADDS (times in s, relative to the session start):
% - nTP, nTarg, TP [nTrial x 1], nTrial
% - nReach, nMove   : # target-to-target reaches / # constrained movements
% - attempts        : [nTrial x 1] # attempts of the trial (# target 1 offsets)
% - target_seq      : [nTrial x nReach+1] target numbers in the order reached
% - targoff_times, targon_times, targreached_times : [nTrial x nReach+1],
%                     sorted in the order the targets were reached
% - rew_times       : [nTrial x 1]

    % Task-specific structure: number of reaches/movements, and the event
    % used to delimit the end of a trial
    switch data.task
        case 'land'
            data.nReach = 3;
            data.nMove = 3;
            stop_code = data.event_dict.targ4off;
            onlySuccess = false;
        case 'draw'
            data.nReach = 6;
            data.nMove = 0;
            stop_code = data.event_dict.rew;
            onlySuccess = true;
        case 'codraw'
            data.nReach = 6;
            data.nMove = 1;
            stop_code = data.event_dict.rew;
            onlySuccess = true;
        otherwise
            error('Unknown task ''%s''.', data.task)
    end

    data.nTP = length(data.header.trialProtocols);
    data.nTarg = length(data.header.target);

    % The trial protocol is the event code following the 'preTP' code
    ind_preTP = findEventIndexSuccess(data.event_dict.preTP, data.event_codes, data.event_dict);
    data.TP = double(data.event_codes(ind_preTP + 1));
    data.nTrial = size(data.TP, 1);

    % Start / stop index (in event_codes) of every successful trial
    ind_start = findEventIndexSuccess(data.event_dict.trialStart, data.event_codes, data.event_dict);
    if onlySuccess
        ind_stop = findEventIndexSuccess(stop_code, data.event_codes, data.event_dict);
    else
        ind_stop = findEventIndex(stop_code, data.event_codes);
    end
    ind_rew = findEventIndex(data.event_dict.rew, data.event_codes);
    if length(ind_start) ~= length(ind_stop)
        disp('Error - mismatch between start and stop indices')
    end

    nEvent = data.nReach + 1; % targets per trial (incl. the central one)
    for iTrial = 1:length(ind_start)
        trial_ind = ind_start(iTrial):ind_stop(iTrial);
        trial_codes = data.event_codes(trial_ind);
        trial_times = data.event_times(trial_ind);

        % Event codes of target #k: off = 200k0, on = 200k1, reached = 500k1
        % (the 'reached' code is sometimes missing for target 1)
        [t_off, ind_off] = lastEventTime(trial_codes, trial_times, 20000 + (1:nEvent)*10);
        t_on = lastEventTime(trial_codes, trial_times, 20001 + (1:nEvent)*10);
        t_reached = lastEventTime(trial_codes, trial_times, 50001 + (1:nEvent)*10);

        data.attempts(iTrial, 1) = sum(trial_codes == 20010);
        rew_times(iTrial, 1) = data.event_times(ind_rew(iTrial));

        % Order targets by the time they were switched off (= reached)
        [~, ind_sorted] = sort(ind_off);
        switch data.task
            case 'land'
                data.target_seq(iTrial, :) = data.header.trialProtocols(data.TP(iTrial)).targetList;
            case 'codraw'
                data.target_seq(iTrial, :) = ind_sorted;
            otherwise
                error('target_seq is not defined for task ''%s''.', data.task)
        end
        targoff_times(iTrial, :) = t_off(ind_sorted);
        targon_times(iTrial, :) = t_on(ind_sorted);
        targreached_times(iTrial, :) = t_reached(ind_sorted);
    end

    data.targoff_times = targoff_times;
    data.targon_times = targon_times;
    data.targreached_times = targreached_times;
    data.rew_times = rew_times;

end

function [t, ind] = lastEventTime(trial_codes, trial_times, codes)
% Time and index of the last occurrence of each code (NaN if absent)
    t = nan(1, numel(codes));
    ind = nan(1, numel(codes));
    for k = 1:numel(codes)
        i = find(trial_codes == codes(k), 1, 'last');
        if ~isempty(i)
            ind(k) = i;
            t(k) = trial_times(i);
        end
    end
end
