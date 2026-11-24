function data = getFactors_perTarg(data, alignment, win)
%GETFACTORS_PERTARG GPFA factors around every constrained movement,
% aligned on the target or movement onset: single trials, condition
% averages and bootstrap CI.
%
% data = getFactors_perTarg(data, alignment, win)
% - alignment : 'alignedTarg' (target onset) or 'alignedMove' (movement onset)
% - win       : [1 x 2] window (in s) around the alignment event
%
% The alignment time is rounded to the closest neural bin. Trials without
% an alignment time (RT = NaN) or whose window exceeds the recorded data
% are excluded (left as NaN in factors_perTarg_perTrial).
%
% REQUIRES: data.factors, data.neural_t, data.targon_t, data.RT, data.cond,
%           data.nBootstrap
% ADDS (rec = recording, a = alignment, {iMove} cells):
% - factors_perTarg_win.(a), factors_perTarg_t.(a) [1 x nT], nFactor.(rec)
% - factors_perTarg_perTrial.(rec).(a){iMove} : [nT x nFactor x nTrial]
% - factors_perTarg.(rec).(a){iMove}          : [nT x nFactor x nCond] condition average
% - factors_perTarg_bootstrap.(rec).(a){iMove}{iCond} : [nT x nFactor x nBootstrap]
% - factors_perTarg_lowCI / _highCI .(rec).(a){iMove} : [nT x nFactor x nCond]
%   2nd smallest / largest bootstrap value (98% CI for 100 bootstraps)

    t = win(1):data.neural_wbin:win(2);
    data.factors_perTarg_win.(alignment) = win;
    data.factors_perTarg_t.(alignment) = t;

    for iRec = 1:data.nRec
        rec = data.recordings{iRec};
        factors = data.factors.(rec); % time x factor x trial
        nFactor = size(factors, 2);
        data.nFactor.(rec) = nFactor;

        for iMove = 1:data.nMove
            trigger_t = getTriggerTimes(data, alignment, iMove, 'trial');
            if length(trigger_t) ~= data.nTrial
                error('# of trigger times different from # of trials')
            end
            ind_valid = find(~isnan(trigger_t));

            data.factors_perTarg_perTrial.(rec).(alignment){iMove} = nan(length(t), nFactor, data.nTrial);

            for iCond = 1:data.nCond
                % Collect the aligned factors of the valid trials of the condition
                M = []; % time x factor x trial
                for iTrial = intersect(find(data.cond == iCond)', ind_valid')
                    t_trigger = data.neural_t(findIndex(trigger_t(iTrial), data.neural_t)); % snap to a neural bin
                    win_t = t + t_trigger;
                    if win_t(1) >= data.neural_t(1) && win_t(end) <= data.neural_t(end)
                        ind_win = findIndex(win_t(1), data.neural_t):findIndex(win_t(end), data.neural_t);
                        M = cat(3, M, factors(ind_win, :, iTrial));
                        data.factors_perTarg_perTrial.(rec).(alignment){iMove}(:, :, iTrial) = factors(ind_win, :, iTrial);
                    end
                end

                % Condition average and its bootstrap distribution
                data.factors_perTarg.(rec).(alignment){iMove}(:, :, iCond) = nanmean(M, 3);
                for iBoot = 1:data.nBootstrap
                    ind_boot = datasample(1:size(M, 3), size(M, 3));
                    data.factors_perTarg_bootstrap.(rec).(alignment){iMove}{iCond}(:, :, iBoot) = nanmean(M(:, :, ind_boot), 3);
                end
                [low, high] = bootstrapBounds(data.factors_perTarg_bootstrap.(rec).(alignment){iMove}{iCond}, 3, 2);
                data.factors_perTarg_lowCI.(rec).(alignment){iMove}(:, :, iCond) = low;
                data.factors_perTarg_highCI.(rec).(alignment){iMove}(:, :, iCond) = high;
            end
        end
    end

end
