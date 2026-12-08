function data = getTurnCounts(data, period, varargin)
%GETTURNCOUNTS number of hand turns and neural turns of every trial
% within a period of the trial.
%
% data = getTurnCounts(data)
% data = getTurnCounts(data, period)
% data = getTurnCounts(data, period, 'ExcludeFirstNeuralTurn', true)
% - period : 'movement' (default) -> from the onset of target 2 (first
%                                    peripheral target) to the time the
%                                    last target is reached
%            'trial'                -> the whole recorded trial (neural_t)
% - 'ExcludeFirstNeuralTurn' (default false): do not count the first
%            neural turn of the period. The neural trajectory turns when the
%            hand starts moving from rest (the initial condition), which has
%            no behavioral counterpart (the hand accelerates from rest, there
%            is no minimum of hand speed); in the 'movement' period, this is
%            expected to be the first neural turn. Its lag to the movement
%            onset (data.move_t(:, 1)) is returned to check it.
%
% Turns are the minima of hand speed / neural speed found by
% getNeuralTurns (hand_turnId_singleTrial, neural_turnId_singleTrial,
% both on the neural_t time base).
%
% REQUIRES: data.hand_turnId_singleTrial, data.neural_turnId_singleTrial,
%           data.neural_t, data.targon_t, data.targreached_t (and
%           data.move_t with ExcludeFirstNeuralTurn)
% ADDS data.turnCount with fields:
% - period, excludeFirstNeuralTurn : the settings used
% - win      : [nTrial x 2] start and end of the period (s, trial clock)
% - duration : [nTrial x 1] duration of the period (s)
% - nHand, nNeural       : [nTrial x 1] number of turns in the period
% - rateHand, rateNeural : [nTrial x 1] turns per second
% With ExcludeFirstNeuralTurn, also:
% - firstNeuralTurn_t   : [nTrial x 1] time of the excluded turn (s, NaN if no turn)
% - firstNeuralTurn_lag : [nTrial x 1] its time - movement onset (s): close
%                         to 0 if it is the turn at movement onset

    if nargin < 2 || isempty(period)
        period = 'movement';
    end
    p = inputParser;
    addParameter(p, 'ExcludeFirstNeuralTurn', false);
    parse(p, varargin{:});
    excludeFirst = p.Results.ExcludeFirstNeuralTurn;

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
    firstNeuralTurn_t = nan(data.nTrial, 1);
    for iTrial = 1:data.nTrial
        if any(isnan(win(iTrial, :)))
            continue
        end
        inWin = (data.neural_t' >= win(iTrial, 1)) & (data.neural_t' <= win(iTrial, 2));
        neuralTurns = data.neural_turnId_singleTrial(iTrial, :) & inWin;

        if excludeFirst
            iFirst = find(neuralTurns, 1); % first neural turn of the period
            if ~isempty(iFirst)
                firstNeuralTurn_t(iTrial) = data.neural_t(iFirst);
                neuralTurns(iFirst) = false;
            end
        end

        nHand(iTrial) = sum(data.hand_turnId_singleTrial(iTrial, :) & inWin);
        nNeural(iTrial) = sum(neuralTurns);
    end

    data.turnCount.period = period;
    data.turnCount.excludeFirstNeuralTurn = excludeFirst;
    data.turnCount.win = win;
    data.turnCount.duration = win(:, 2) - win(:, 1);
    data.turnCount.nHand = nHand;
    data.turnCount.nNeural = nNeural;
    data.turnCount.rateHand = nHand ./ data.turnCount.duration;
    data.turnCount.rateNeural = nNeural ./ data.turnCount.duration;
    if excludeFirst
        data.turnCount.firstNeuralTurn_t = firstNeuralTurn_t;
        data.turnCount.firstNeuralTurn_lag = firstNeuralTurn_t - data.move_t(:, 1);
    end

end
