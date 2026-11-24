function event_ind = findEventIndexSuccess(event, event_codes, event_dict)
%FINDEVENTINDEXSUCCESS index of an event code in every successful
% (i.e. rewarded) trial.
%
% event_ind = findEventIndexSuccess(event, event_codes, event_dict)
% - event       : event code (e.g. data.event_dict.targ1off)
% - event_codes : [nEvent x 1] list of codes of the session
% - event_dict  : struct mapping event names to codes (needs .rew)
% - event_ind   : [nRewardedTrial x 1] for each reward, the index of the
%                 last occurrence of `event` before (or at) that reward.
%
% Notes:
% - the search includes the code right after the reward (rew_index+1) so
%   that the reward code itself can be looked up.
% - if `event` does not occur in a rewarded trial, the occurrence from an
%   earlier trial is returned (the search starts at the session start).

    rew_indices = find(event_codes == event_dict.rew);
    event_ind = [];
    for rew_index = rew_indices'
        ind = find(event_codes(1:(rew_index+1)) == event, 1, 'last');
        event_ind = [event_ind; ind];
    end

end
