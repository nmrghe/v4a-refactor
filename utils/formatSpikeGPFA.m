function data = formatSpikeGPFA(data, trigger_code, win)
% Format spiking data in a format appropriate for running GPFA

    if length(trigger_code)==1 % if trigger code was provided 
        trigger_times = data.event_times(find_event_index_success(trigger_code, data.event_codes, data.event_dict));
    elseif length(trigger_code)>1  % if trigger times were instead provided
        trigger_times = trigger_code;
    end
    
    if nnz(isnan(trigger_times))>0
        trial2rmv = isnan(trigger_times);
    end
        
    wbin = 1e-3; % 1-ms bins by default here
    
    % Make sure there are no NaN in trigger_times
    id2keep = find(~isnan(trigger_times));
    trialId = (1:length(trigger_times))';
    trialId = trialId(id2keep);
    
    % THIS PART needs to be adapted to accommodate m and v
    unique_clust = unique(double(data.spike_clust.m));
    nClust = length(unique_clust);
    
    % THIS PART needs to be adapted to accommodate m and v
    for iClust = 1:nClust
        idClust(iClust, 1) = unique_clust(iClust);
        [~, bins, ~, ~, ~, ba] = psthAndBA(data.spike_times.m(double(data.spike_clust.m)==idClust(iClust)), trigger_times(id2keep), win, wbin);
        counts(:, :, iClust) = ba; % trial x time x neuron
    end
    
    for iTrial = 1:size(counts, 1)
        counts_struc(iTrial).trialId = trialId(iTrial);
        counts_struc(iTrial).spikes = squeeze(counts(iTrial, :, :))';
    end
    
    data.idClust = idClust;
    data.count_bins = bins;
    data.counts = counts;
    data.counts_struc = counts_struc;
end

