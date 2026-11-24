function data = getRasterPSTH_perTarg(data, alignment, win)
%GETRASTERPSTH_PERTARG rasters, single-trial spike counts and smoothed
% condition-averaged PSTHs (with bootstrap CI) of every unit, aligned on
% the target or movement onset of every constrained movement.
%
% data = getRasterPSTH_perTarg(data, alignment, win)
% - alignment : 'alignedTarg' (target onset) or 'alignedMove' (movement onset)
% - win       : [1 x 2] window (in s) around the alignment event
%
% PSTHs are binned at neural_wbin, converted to Hz and smoothed with a
% Gaussian kernel of SD neural_wkernel. Trials without an alignment time
% (e.g. RT = NaN) are excluded.
%
% REQUIRES: data.spike_times, data.spike_clust, data.targon_times, data.RT,
%           data.cond, data.neural_wbin, data.neural_wkernel, data.nBootstrap
% ADDS (rec = recording, a = alignment, {iMove} cells):
% - psth_perTarg_win.(a), psth_perTarg_t.(a) : window and bin centers (s)
% - nClust.(rec)
% - rasterX_perTarg / rasterY_perTarg .(rec).(a){iMove}{iClust} : raster coordinates
% - spikecount_perTarg.(rec).(a){iMove}   : [nTime x nUnit x nTrial] spike counts
% - psth_perTarg.(rec).(a){iMove}         : [nTime x nUnit x nCond] PSTH (Hz)
% - psth_perTarg_bootstrap.(rec).(a){iMove}{iCond} : [nTime x nUnit x nBootstrap]
% - psth_perTarg_lowCI / _highCI .(rec).(a){iMove} : [nTime x nUnit x nCond]
%   2nd smallest / largest bootstrap value (98% CI for 100 bootstraps)

    data.psth_perTarg_win.(alignment) = win;
    smoothRate = @(counts) smoother(mean(counts, 1)/data.neural_wbin, ...
        data.neural_wkernel*1e3, data.neural_wbin*1e3)'; % trial-avg counts -> smoothed Hz

    for iRec = 1:data.nRec
        rec = data.recordings{iRec};
        clust = double(data.spike_clust.(rec));
        idClust = unique(clust);
        nClust = length(idClust);
        data.nClust.(rec) = nClust;

        for iMove = 1:data.nMove
            trigger_times = getTriggerTimes(data, alignment, iMove, 'session');
            if length(trigger_times) ~= data.nTrial
                error('# of trigger times different from # of trials')
            end
            is_valid = ~isnan(trigger_times); % e.g. trials where the RT is NaN
            cond_valid = data.cond(is_valid);

            nTime = length(win(1):data.neural_wbin:win(2)) - 1;
            counts_all = nan(data.nTrial, nTime, nClust); % trial x time x unit

            for iClust = 1:nClust
                spikeTimes = data.spike_times.(rec)(clust == idClust(iClust));

                % Rasters at 1-ms resolution
                [~, ~, rasterX, rasterY] = psthRasterAndCounts(spikeTimes, trigger_times(is_valid), win, 1e-3);
                data.rasterX_perTarg.(rec).(alignment){iMove}{iClust} = rasterX;
                data.rasterY_perTarg.(rec).(alignment){iMove}{iClust} = rasterY;

                % Spike counts at the neural resolution (valid trials only)
                [~, bins, ~, ~, ~, counts] = psthAndBA(spikeTimes, trigger_times(is_valid), win, data.neural_wbin);
                counts_all(is_valid, :, iClust) = counts;

                % Smoothed PSTH per condition, and its bootstrap distribution
                for iCond = 1:data.nCond
                    indCond = find(cond_valid == iCond);
                    data.psth_perTarg.(rec).(alignment){iMove}(:, iClust, iCond) = smoothRate(counts(indCond, :));
                    for iBoot = 1:data.nBootstrap
                        indCond_boot = datasample(indCond, length(indCond));
                        data.psth_perTarg_bootstrap.(rec).(alignment){iMove}{iCond}(:, iClust, iBoot) = ...
                            smoothRate(counts(indCond_boot, :));
                    end
                    boot = squeeze(data.psth_perTarg_bootstrap.(rec).(alignment){iMove}{iCond}(:, iClust, :)); % time x bootstrap
                    [low, high] = bootstrapBounds(boot, 2, 2);
                    data.psth_perTarg_lowCI.(rec).(alignment){iMove}(:, iClust, iCond) = low;
                    data.psth_perTarg_highCI.(rec).(alignment){iMove}(:, iClust, iCond) = high;
                end
            end
            data.spikecount_perTarg.(rec).(alignment){iMove} = permute(counts_all, [2 3 1]); % time x unit x trial
        end
    end
    data.psth_perTarg_t.(alignment) = bins;

end
