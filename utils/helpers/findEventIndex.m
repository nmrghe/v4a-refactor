function event_ind = findEventIndex(event, event_codes)
%FINDEVENTINDEX indices of all occurrences of an event code.
%
% event_ind = findEventIndex(event, event_codes)
% - event       : event code (e.g. data.event_dict.rew)
% - event_codes : [nEvent x 1] list of codes of the session
% - event_ind   : column vector of indices into event_codes
%
% See also findEventIndexSuccess (same, restricted to rewarded trials).

    event_ind = find(event_codes == event);

end
