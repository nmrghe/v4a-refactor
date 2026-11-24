function data = formatSpikeGPFA(data)
%FORMATSPIKEGPFA bin the spikes of every trial at 1 ms, in the format
% expected by the GPFA toolbox (see runGPFA).
%
% data = formatSpikeGPFA(data)
%
% Trials are cut with the same start event and window as the behavior
% (data.start_label, data.win). Since the trial duration varies, the end
% of the window is set by the longest trial (rounded up to 100 ms).
%
% REQUIRES: data.spike_times, data.spike_clust (one field per recording,
%           e.g. .m and .v), data.event_*, data.start_label, data.stop_label, data.win
% ADDS:
% - win_GPFA     : [1 x 2] window (in s) around the start event
% - recordings, nRec : names / number of simultaneous recordings
% For each recording rec:
% - id_clust.(rec)     : [nUnit x 1] cluster id of every unit with >= 1 spike
% - count_bins.(rec)   : [nMs x 1] bin centers (s, relative to the start event)
% - spike_counts.(rec) : [nMs x nUnit x nTrial] spike counts in 1-ms bins
% - counts_struc.(rec) : [1 x nTrial struct] .trialId, .spikes [nUnit x nMs]
%                        (GPFA input, removed after runGPFA)

    wbin = 1e-3; % 1-ms bins

    findSuccess = @(label) data.event_times(findEventIndexSuccess( ...
        data.event_dict.(label), data.event_codes, data.event_dict));
    start_times = findSuccess(data.start_label);
    stop_times = findSuccess(data.stop_label);

    max_dur = max(stop_times - start_times);
    data.win_GPFA = [data.win(1), data.win(2) + ceil(max_dur*10)/10];

    % Discard trials without start time
    trialId = find(~isnan(start_times));
    trigger_times = start_times(trialId);

    data.recordings = fieldnames(data.spike_clust);
    data.nRec = length(data.recordings);

    for iRec = 1:data.nRec
        rec = data.recordings{iRec};
        clust = double(data.spike_clust.(rec));
        idClust = unique(clust(:));
        nClust = length(idClust);

        counts = [];
        for iClust = 1:nClust
            spikeTimes = data.spike_times.(rec)(clust == idClust(iClust));
            [~, bins, ~, ~, ~, ba] = psthAndBA(spikeTimes, trigger_times, data.win_GPFA, wbin);
            counts(:, :, iClust) = ba; % trial x time x neuron
        end

        counts_struc = struct('trialId', {}, 'spikes', {});
        for iTrial = 1:size(counts, 1)
            counts_struc(iTrial).trialId = trialId(iTrial);
            counts_struc(iTrial).spikes = squeeze(counts(iTrial, :, :))'; % neuron x time
        end

        data.id_clust.(rec) = idClust;
        data.count_bins.(rec) = bins';
        data.spike_counts.(rec) = permute(counts, [2 3 1]); % time x neuron x trial
        data.counts_struc.(rec) = counts_struc;
    end

end
