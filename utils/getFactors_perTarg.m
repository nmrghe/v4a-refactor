function data = getFactors_perTarg(data, alignment, win)
% Compute trial-averaged PSTH aligned to target and movement onsets

    % Aligned to target onsets
    data.factors_perTarg_win.(alignment) = win;
    data.factors_perTarg_t.(alignment) = win(1):data.neural_wbin:win(2);

    for iRec = 1:data.nRec  % for each dataset
        rec = data.recordings(iRec);
        data.nFactor.(rec{:}) = size(data.factors.(rec{:}), 2);
        
        for iMove = 1:data.nMove % for every constrained movements
            switch alignment
                case 'alignedTarg'
                    trigger_t = data.targon_t(:, iMove+1);
                case 'alignedMove'
                    trigger_t = data.targon_t(:, iMove+1)+data.RT(:, iMove);
            end

            if length(trigger_t)~=data.nTrial
                error('# of trigger times different from # of trials')
            end

            % need to remove trials where RT was NaN, and exclude these
            % trials from below otherwise it messes up everything
            ind_notnan = find(~isnan(trigger_t));

            data.factors_perTarg_perTrial.(rec{:}).(alignment){iMove} = ...
                nan(size(data.factors_perTarg_t.(alignment), 2), data.nFactor.(rec{:}), data.nTrial);
            
            % Then trial-averaged factors 
            for iCond = 1:data.nCond % for each condition
                indCond = find(data.cond==iCond)'; 
                % remove nan RT trials
                indCond = intersect(indCond, ind_notnan');
                M = [];
                for iTrial = indCond % concatenate trials of same cond
                    % Find time in neural_t closest to trigger_t and
                    % replace the value 
                    ind_trigger_t = findIndex(trigger_t(iTrial), data.neural_t);
                    trigger_t(iTrial) = data.neural_t(ind_trigger_t);
                    win_t = data.factors_perTarg_t.(alignment) + trigger_t(iTrial);

                    % only if trigger time is within the time range
                    if win_t(1)>=data.neural_t(1) && win_t(2)<=data.neural_t(end)
                        ind_win_start_t = findIndex(win_t(1), data.neural_t);
                        ind_win_end_t = findIndex(win_t(end), data.neural_t);
                        M = cat(3, M, data.factors.(rec{:})(ind_win_start_t:ind_win_end_t, :, iTrial)); % time x factors x trials
                        N = data.factors.(rec{:})(ind_win_start_t:ind_win_end_t, :, iTrial);
                        data.factors_perTarg_perTrial.(rec{:}).(alignment){iMove}(:, :, iTrial) = N;
                    end
                end
                data.factors_perTarg.(rec{:}).(alignment){iMove}(:, :, iCond) = nanmean(M, 3); % time x factors x cond
                for iBoot = 1:data.nBootstrap
                    ind_boot = datasample(1:size(M, 3), size(M, 3));
                    data.factors_perTarg_bootstrap.(rec{:}).(alignment){iMove}{iCond}(:, :, iBoot) = nanmean(M(:, :, ind_boot), 3); % time x factors x bootstrap
                end
                for iFactor = 1:size(data.factors.(rec{:}), 2) % for each factor
                    N = squeeze(data.factors_perTarg_bootstrap.(rec{:}).(alignment){iMove}{iCond}(:, iFactor, :)); % time x bootstrap
                    N_sorted = sort(N, 2);
                    data.factors_perTarg_lowCI.(rec{:}).(alignment){iMove}(:, iFactor, iCond) = N_sorted(:, 2)';
                    data.factors_perTarg_highCI.(rec{:}).(alignment){iMove}(:, iFactor, iCond) = N_sorted(:, end-1)';
                end
            end
            
        end 
    end
   
end
