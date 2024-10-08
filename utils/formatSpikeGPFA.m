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

    % Check how many simultaneous recordings (e.g., from different cerebus)
    data.recordings = fieldnames(data.spike_clust);
    data.nRec = length(data.recordings); 

    for iRec = 1:data.nRec  % for each dataset
        
        rec = data.recordings(iRec);
        % get the list of unique cluster ID which have at least one spike
        unique_clust = unique(double(data.spike_clust.(rec{:})));
        nClust = length(unique_clust);
        
        for iClust = 1:nClust % for each sorted cluster
            idClust(iClust, 1) = unique_clust(iClust);
            [~, bins, ~, ~, ~, ba] = ...
                psthAndBA(data.spike_times.(rec{:})(double(data.spike_clust.(rec{:}))==idClust(iClust)), ...
                trigger_times(id2keep), win_GPFA, wbin);
            counts(:, :, iClust) = ba; % trial x time x neuron
        end
        
        for iTrial = 1:size(counts, 1)
            counts_struc(iTrial).trialId = trialId(iTrial);
            counts_struc(iTrial).spikes = squeeze(counts(iTrial, :, :))';
        end

        data.id_clust.(rec{:}) = idClust;
        data.count_bins.(rec{:}) = bins';
        data.spike_counts.(rec{:}) = permute(counts, [2 3 1]);
        data.counts_struc.(rec{:}) = counts_struc;

    end
    
end

