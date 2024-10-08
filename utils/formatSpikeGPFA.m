function data = formatSpikeGPFA(data)
% Format spiking data in a format appropriate for running GPFA

    % Use the same window for slicing behavioral and neural data with GPFA
    % Start the GPFA window at the start of the neural window
    win_GPFA(1) = data.win(1); 
    % Since stop time is variable across trials, take the maximum to be safe
    start_times = data.event_times(find_event_index_success(data.event_dict.(data.start_label), data.event_codes, data.event_dict));
    stop_times = data.event_times(find_event_index_success(data.event_dict.(data.stop_label), data.event_codes, data.event_dict));
    max_t = max(stop_times-start_times);
    win_GPFA(2) = data.win(2) + ceil(max_t*10)/10; % round to the next decimal

    data.win_GPFA = win_GPFA;
   
    trigger_times = data.event_times(find_event_index_success(data.event_dict.(data.start_label), data.event_codes, data.event_dict));

    % if length(trigger_code)==1 % if trigger code was provided 
    %     trigger_times = data.event_times(find_event_index_success(trigger_code, data.event_codes, data.event_dict));
    % elseif length(trigger_code)>1  % if trigger times were instead provided
    %     trigger_times = trigger_code;
    % end
        
    wbin = 1e-3; % 1-ms bins by default here
    
    % Make sure there are no NaN in trigger_times
    id2keep = find(~isnan(trigger_times));
    trialId = (1:length(trigger_times))';
    trialId = trialId(id2keep);

    % Check how many dataset (e.g., recording arrays)
    arrays = fieldnames(data.spike_clust);
    nArray = length(arrays); 

    for iArray = 1:nArray % for each dataset
        
        array = arrays(iArray);
        % get the list of unique cluster ID which have at least one spike
        unique_clust = unique(double(data.spike_clust.(array{:})));
        nClust = length(unique_clust);
        
        for iClust = 1:nClust % for each sorted cluster
            idClust(iClust, 1) = unique_clust(iClust);
            [~, bins, ~, ~, ~, ba] = ...
                psthAndBA(data.spike_times.(array{:})(double(data.spike_clust.(array{:}))==idClust(iClust)), ...
                trigger_times(id2keep), win_GPFA, wbin);
            counts(:, :, iClust) = ba; % trial x time x neuron
        end
        
        for iTrial = 1:size(counts, 1)
            counts_struc(iTrial).trialId = trialId(iTrial);
            counts_struc(iTrial).spikes = squeeze(counts(iTrial, :, :))';
        end

        data.id_clust.(array{:}) = idClust;
        data.count_bins.(array{:}) = bins';
        data.spike_counts.(array{:}) = permute(counts, [2 3 1]);
        data.counts_struc.(array{:}) = counts_struc;

    end
    
end

