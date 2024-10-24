function data = getRasterPSTH_perTarg(data, alignment, win)
% Compute trial-averaged PSTH aligned to target and movement onsets

    % Aligned to target onsets
    data.psth_perTarg_win.(alignment) = win;

    for iRec = 1:data.nRec  % for each dataset
        rec = data.recordings(iRec);

        % get the list of unique cluster ID which have at least one spike
        unique_clust = unique(double(data.spike_clust.(rec{:})));
        nClust = length(unique_clust);
        data.nClust.(rec{:}) = nClust;
        for iMove = 1:data.nMove % for every constrained movements
            switch alignment
                case 'alignedTarg'
                    trigger_times = data.targon_times(:, iMove+1);
                case 'alignedMove'
                    trigger_times = data.targon_times(:, iMove+1)+data.RT(:, iMove);
            end

            if length(trigger_times)~=data.nTrial
                error('# of trigger times different from # of trials')
            end

            % need to remove trials where RT was NaN, and exclude these
            % trials from below otherwise it messes up everything
            id_notnan = ~isnan(trigger_times);
            
            nTime = length(win(1):data.neural_wbin:win(2))-1;
            data.spikecount_perTarg.(rec{:}).(alignment){iMove} = nan(data.nTrial, nTime, nClust);

            for iClust = 1:nClust % for each sorted cluster
                idClust(iClust, 1) = unique_clust(iClust);
                spikeTimes = data.spike_times.(rec{:})(double(data.spike_clust.(rec{:}))==idClust(iClust));

                % First rasters binned by default at 1-ms
                [~, ~, rasterX, rasterY, ~] = psthRasterAndCounts(spikeTimes, trigger_times(id_notnan), data.psth_perTarg_win.(alignment), 1e-3);
                data.rasterX_perTarg.(rec{:}).(alignment){iMove}{iClust} = rasterX;
                data.rasterY_perTarg.(rec{:}).(alignment){iMove}{iClust} = rasterY;

                % Then trial-averaged PSTHs binned at the set resolution
                [~, bins, ~, ~, ~, ba] = psthAndBA(spikeTimes, trigger_times(id_notnan), data.psth_perTarg_win.(alignment), data.neural_wbin);
                data.spikecount_perTarg.(rec{:}).(alignment){iMove}(id_notnan, :, iClust) = ba; % trial x time x neuron 
                for iCond = 1:data.nCond
                    indCond = find(data.cond(id_notnan)==iCond);
                    data.psth_perTarg.(rec{:}).(alignment){iMove}(:, iClust, iCond) = smoother(mean(ba(indCond,:))/data.neural_wbin, ...
                        data.neural_wkernel*1e3, data.neural_wbin*1e3)';
                    for iBoot = 1:data.nBootstrap
                        indCond_boot = datasample(indCond, length(indCond));
                        data.psth_perTarg_bootstrap.(rec{:}).(alignment){iMove}{iCond}(:, iClust, iBoot) = ...
                            smoother(mean(ba(indCond_boot,:))/data.neural_wbin, ...
                                data.neural_wkernel*1e3, data.neural_wbin*1e3)';
                    end
                    M = squeeze(data.psth_perTarg_bootstrap.(rec{:}).(alignment){iMove}{iCond}(:, iClust, :)); % time x bootstrap
                    M_sorted = sort(M, 2);
                    data.psth_perTarg_lowCI.(rec{:}).(alignment){iMove}(:, iClust, iCond) = M_sorted(:, 2)';
                    data.psth_perTarg_highCI.(rec{:}).(alignment){iMove}(:, iClust, iCond) = M_sorted(:, end-1)';
                end

            end
            temp = data.spikecount_perTarg.(rec{:}).(alignment){iMove};
            temp = permute(temp, [2 3 1]); % time x neuron x trial
            data.spikecount_perTarg.(rec{:}).(alignment){iMove} = temp;
        end 
    end
    data.psth_perTarg_t.(alignment) = bins;

    
    
end
