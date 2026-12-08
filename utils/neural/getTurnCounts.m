function data = getTurnCounts(data, period, varargin)
%GETTURNCOUNTS number of hand turns and neural turns of every trial
% within a period of the trial.
%
% data = getTurnCounts(data)
% data = getTurnCounts(data, period)
% data = getTurnCounts(data, period, 'ExcludeOnset', true, 'OnsetWin', 0.2)
% - period : 'movement' (default) -> from the onset of target 2 (first
%                                    peripheral target) to the time the
%                                    last target is reached
%            'trial'                -> the whole recorded trial (neural_t)
% - 'ExcludeOnset' (default false): the neural trajectory turns when the
%            hand starts moving from rest (the initial condition), which
%            has no behavioral counterpart (no minimum of hand speed: the
%            hand accelerates from rest). With ExcludeOnset:
%            1) the period starts at the onset of the first movement
%               (data.move_t(:, 1)) instead of its start above, so the hand
%               at rest before it (speed minima due to tracking jitter) is
%               not counted, and
%            2) the neural turn closest to that movement onset, if within
%               +/- OnsetWin (s, default 0.2), is the "onset turn" and is
%               not counted.
%            Trials without a movement onset (data.move_t NaN) are excluded.
%
% Turns are the minima of hand speed / neural speed found by
% getNeuralTurns (hand_turnId_singleTrial, neural_turnId_singleTrial,
% both on the neural_t time base).
%
% REQUIRES: data.hand_turnId_singleTrial, data.neural_turnId_singleTrial,
%           data.neural_t, data.targon_t, data.targreached_t (and
%           data.move_t with ExcludeOnset)
% ADDS data.turnCount with fields:
% - period, excludeOnset, onsetWin : the settings used
% - win      : [nTrial x 2] start and end of the period (s, trial clock)
% - duration : [nTrial x 1] duration of the period (s)
% - nHand, nNeural       : [nTrial x 1] number of turns in the period
% - rateHand, rateNeural : [nTrial x 1] turns per second
% With ExcludeOnset, also:
% - onsetTurnFound : [nTrial x 1] true if an onset turn was found (and removed)
% - onsetTurnLag   : [nTrial x 1] time of the onset turn - movement onset (s, NaN if none)
% - onsetTurnFound_chance : [nTrial x 1] chance level: probability that a
%                  neural turn is within +/- OnsetWin of an arbitrary time of
%                  the movement, i.e. the fraction of the neural bins from
%                  movement onset + OnsetWin to the end of the period that
%                  have a neural turn within +/- OnsetWin. When neural turns
%                  are frequent, a turn falls in the window by chance:
%                  onsetTurnFound means something only if clearly above it.

    if nargin < 2 || isempty(period)
        period = 'movement';
    end
    p = inputParser;
    addParameter(p, 'ExcludeOnset', false);
    addParameter(p, 'OnsetWin', 0.2);
    parse(p, varargin{:});
    excludeOnset = p.Results.ExcludeOnset;
    onsetWin = p.Results.OnsetWin;

    switch period
        case 'movement'
            win = [data.targon_t(:, 2), data.targreached_t(:, data.nReach+1)];
        case 'trial'
            win = repmat([data.neural_t(1), data.neural_t(end)], data.nTrial, 1);
        otherwise
            error('period must be ''movement'' or ''trial''.')
    end
    if excludeOnset
        win(:, 1) = data.move_t(:, 1); % start counting at the first movement onset
    end

    nHand = nan(data.nTrial, 1);
    nNeural = nan(data.nTrial, 1);
    onsetTurnFound = false(data.nTrial, 1);
    onsetTurnLag = nan(data.nTrial, 1);
    onsetTurnFound_chance = nan(data.nTrial, 1);
    for iTrial = 1:data.nTrial
        if any(isnan(win(iTrial, :)))
            continue
        end
        inWin = (data.neural_t' >= win(iTrial, 1)) & (data.neural_t' <= win(iTrial, 2));
        neuralTurns = data.neural_turnId_singleTrial(iTrial, :) & inWin;

        if excludeOnset
            % onset turn: the neural turn closest to the movement onset
            % (searched among all the turns of the trial, within +/- onsetWin)
            ind_turns = find(data.neural_turnId_singleTrial(iTrial, :));
            [lag, k] = min(abs(data.neural_t(ind_turns) - data.move_t(iTrial, 1)));
            if ~isempty(lag) && lag <= onsetWin
                onsetTurnFound(iTrial) = true;
                onsetTurnLag(iTrial) = data.neural_t(ind_turns(k)) - data.move_t(iTrial, 1);
                neuralTurns(ind_turns(k)) = false; % not counted (if it was in the period)
            end
            % chance level: fraction of the times of the movement (away from
            % the onset) that have a neural turn within +/- onsetWin
            t_ctrl = data.neural_t(data.neural_t >= win(iTrial, 1) + onsetWin & data.neural_t <= win(iTrial, 2));
            if ~isempty(t_ctrl)
                t_turns = data.neural_t(ind_turns);
                onsetTurnFound_chance(iTrial) = mean(arrayfun(@(t) any(abs(t_turns - t) <= onsetWin), t_ctrl));
            end
        end

        nHand(iTrial) = sum(data.hand_turnId_singleTrial(iTrial, :) & inWin);
        nNeural(iTrial) = sum(neuralTurns);
    end

    data.turnCount.period = period;
    data.turnCount.excludeOnset = excludeOnset;
    data.turnCount.onsetWin = onsetWin;
    data.turnCount.win = win;
    data.turnCount.duration = win(:, 2) - win(:, 1);
    data.turnCount.nHand = nHand;
    data.turnCount.nNeural = nNeural;
    data.turnCount.rateHand = nHand ./ data.turnCount.duration;
    data.turnCount.rateNeural = nNeural ./ data.turnCount.duration;
    if excludeOnset
        data.turnCount.onsetTurnFound = onsetTurnFound;
        data.turnCount.onsetTurnLag = onsetTurnLag;
        data.turnCount.onsetTurnFound_chance = onsetTurnFound_chance;
    end

end
