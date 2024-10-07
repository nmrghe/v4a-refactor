function event_ind = findEventIndex(event, event_codes)
% Find all the indices corresponding to a particular event code
    
    event_ind = find(event_codes==event);
end
