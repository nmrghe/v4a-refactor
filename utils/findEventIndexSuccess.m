function event_ind = findEventIndexSuccess(event, event_codes, event_dict)
% Find all the indices corresponding to a particular event code but only for successful trials
    
    rew_code = event_dict.rew;
    rew_indices = find(event_codes == rew_code);
    event_ind = [];
    for rew_index = rew_indices'
        % find the last index immediately preceding the reward matching the
        % event code of interest
        ind = find(event_codes(1:(rew_index+1))==event, 1, 'last'); % +1 to include rew events as well
        event_ind = [event_ind; ind];
    end  
end
