function data = getTurnCounts(data, period)
%GETTURNCOUNTS number of hand turns and neural turns of every trial
% within a period of the trial.
%
% data = getTurnCounts(data)
% data = getTurnCounts(data, period)
% - period : 'movement' (default) -> from the onset of target 2 (first
%                                    peripheral target) to the time the
%                                    last target is reached
%            'trial'                -> the whole recorded trial (neural_t)
%
% Turns are the minima of hand speed / neural speed found by
% getNeuralTurns (hand_turnId_singleTrial, neural_turnId_singleTrial,
% both on the neural_t time base).
%
% REQUIRES: data.hand_turnId_singleTrial, data.neural_turnId_singleTrial,
%           data.neural_t, data.targon_t, data.targreached_t
% ADDS data.turnCount with fields:
% - period   : the period used
% - win      : [nTrial x 2] start and end of the period (s, trial clock)
% - duration : [nTrial x 1] duration of the period (s)
% - nHand, nNeural       : [nTrial x 1] number of turns in the period
% - rateHand, rateNeural : [nTrial x 1] turns per second

    if nargin < 2
        period = 'movement';
    end

    switch period
        case 'movement'
            win = [data.targon_t(:, 2), data.targreached_t(:, data.nReach+1)];
        case 'trial'
            win = repmat([data.neural_t(1), data.neural_t(end)], data.nTrial, 1);
        otherwise
            error('period must be ''movement'' or ''trial''.')
    end

    nHand = nan(data.nTrial, 1);
    nNeural = nan(data.nTrial, 1);
    for iTrial = 1:data.nTrial
        if any(isnan(win(iTrial, :)))
            continue
        end
        inWin = (data.neural_t' >= win(iTrial, 1)) & (data.neural_t' <= win(iTrial, 2));
        nHand(iTrial) = sum(data.hand_turnId_singleTrial(iTrial, :) & inWin);
        nNeural(iTrial) = sum(data.neural_turnId_singleTrial(iTrial, :) & inWin);
    end

    data.turnCount.period = period;
    data.turnCount.win = win;
    data.turnCount.duration = win(:, 2) - win(:, 1);
    data.turnCount.nHand = nHand;
    data.turnCount.nNeural = nNeural;
    data.turnCount.rateHand = nHand ./ data.turnCount.duration;
    data.turnCount.rateNeural = nNeural ./ data.turnCount.duration;

end
