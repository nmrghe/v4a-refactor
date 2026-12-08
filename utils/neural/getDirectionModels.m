function data = getDirectionModels(data, varargin)
%GETDIRECTIONMODELS compare two models of what the decoded neural direction
% (data.neural_dir) represents during the movement:
% - CONTINUOUS: the neural direction at time t is the hand direction at
%   t + lag (data.hand_dir), i.e. it rotates continuously with the hand.
%   The lag is the one that fits best (chosen among 'Lags').
% - DISCRETE: the neural direction changes only at neural turns: at each
%   neural turn it takes the direction of the next submovement and keeps
%   it until the next neural turn. The submovement goes from the hand turn
%   synchronized with the neural turn (closest hand turn within +/-
%   'MaxLag'; for the first neural turn of the period, the movement onset
%   data.move_t(:, 1), when it is within +/- 'MaxLag') to the next hand
%   turn; its direction is that of the straight line between its start and
%   end hand positions, whatever the curvature of the path.
% Both models are evaluated on the same neural bins: the bins of the
% movement period (data.move_t(:, 1) -> last target reached) where the
% discrete model is defined (after the first neural turn, in intervals
% whose neural turn has a synchronized hand turn and a next hand turn).
%
% data = getDirectionModels(data)
% data = getDirectionModels(data, 'Lags', 0:0.02:0.6, 'MaxLag', 0.2, 'MinIntervalBins', 6)
%
% OPTIONS (name-value):
% - 'Lags'            : (s) candidate lags of the continuous model (default 0 to 0.6 s, every neural bin)
% - 'MaxLag'          : (s) max distance between a neural turn and its synchronized hand event (default 0.2)
% - 'MinIntervalBins' : intervals between neural turns shorter than this (in neural bins) are
%                       not used for the within-interval rotations (default 6, i.e. 120 ms)
%
% REQUIRES: data.neural_dir, data.neural_turnId_singleTrial,
%           data.hand_turnId_singleTrial (getNeuralTurns), data.hand_dir,
%           data.hand_x, data.hand_y, data.behav_t, data.neural_t,
%           data.move_t, data.targreached_t
% ADDS data.dirModels with fields:
% - params
% - lags, errCont_lag : [1 x nLag] mean angular error (deg) of the continuous
%                       model at every lag, over all the evaluated bins
% - bestLag           : (s) lag with the smallest error
% - predCont, predDisc: [nTrial x nTimeNeural] predicted direction (deg),
%                       NaN outside the evaluated bins (predCont at bestLag)
% - errCont, errDisc  : [nTrial x 1] mean angular error (deg) per trial
% - coverage          : fraction of the bins of the movement period evaluated
% - intervals         : one element per interval between consecutive neural
%                       turns (>= MinIntervalBins), vectors: trial, i1, i2
%                       (neural_t indices), neuralChange and handChange (deg,
%                       signed): change of the neural direction and of the
%                       lagged hand direction from the first third to the last
%                       third of the interval

    p = inputParser;
    addParameter(p, 'Lags', 0:data.neural_wbin:0.6);
    addParameter(p, 'MaxLag', 0.2);
    addParameter(p, 'MinIntervalBins', 6);
    parse(p, varargin{:});
    prm = p.Results;
    nTime = length(data.neural_t);
    t = data.neural_t(:)';

    % ---- Discrete model: piecewise-constant direction between neural turns
    predDisc = nan(data.nTrial, nTime);
    inPeriod = false(data.nTrial, nTime);
    turnsPerTrial = cell(data.nTrial, 1);
    for iTrial = 1:data.nTrial
        t0 = data.move_t(iTrial, 1);
        t1 = data.targreached_t(iTrial, end);
        if isnan(t0) || isnan(t1)
            continue
        end
        inPeriod(iTrial, :) = t >= t0 & t <= t1;
        ind_turns = find(data.neural_turnId_singleTrial(iTrial, :) & t >= t0 - prm.MaxLag & t <= t1);
        turnsPerTrial{iTrial} = ind_turns;
        t_hand = t(data.hand_turnId_singleTrial(iTrial, :));
        for k = 1:length(ind_turns)
            t_turn = t(ind_turns(k));
            % synchronized hand event: movement onset for the first neural
            % turn, otherwise the closest hand turn
            if k == 1 && abs(t_turn - t0) <= prm.MaxLag
                t_start = t0;
            else
                [lag, j] = min(abs(t_hand - t_turn));
                if isempty(lag) || lag > prm.MaxLag
                    continue
                end
                t_start = t_hand(j);
            end
            t_end = t_hand(find(t_hand > t_start, 1));
            if isempty(t_end)
                continue
            end
            dirSeg = chordDirection(data, iTrial, t_start, t_end);
            i1 = ind_turns(k);
            if k < length(ind_turns)
                i2 = ind_turns(k+1) - 1;
            else
                i2 = find(inPeriod(iTrial, :), 1, 'last');
            end
            predDisc(iTrial, i1:i2) = dirSeg;
        end
    end
    evaluated = inPeriod & ~isnan(predDisc) & ~isnan(data.neural_dir');

    % ---- Continuous model: hand direction at t + lag, best lag
    neuralDir = data.neural_dir'; % trial x time (deg)
    errCont_lag = nan(1, length(prm.Lags));
    for iLag = 1:length(prm.Lags)
        h = handDirAt(data, t + prm.Lags(iLag));
        ok = evaluated & ~isnan(h);
        errCont_lag(iLag) = mean(angDiff(neuralDir(ok), h(ok)));
    end
    [~, iBest] = min(errCont_lag);
    bestLag = prm.Lags(iBest);
    predCont = handDirAt(data, t + bestLag);
    evaluated = evaluated & ~isnan(predCont);
    predCont(~evaluated) = nan;
    predDisc(~evaluated) = nan;

    % ---- Errors per trial (same bins for both models)
    errCont = nan(data.nTrial, 1);
    errDisc = nan(data.nTrial, 1);
    for iTrial = 1:data.nTrial
        ok = evaluated(iTrial, :);
        if any(ok)
            errCont(iTrial) = mean(angDiff(neuralDir(iTrial, ok), predCont(iTrial, ok)));
            errDisc(iTrial) = mean(angDiff(neuralDir(iTrial, ok), predDisc(iTrial, ok)));
        end
    end

    % ---- Rotation within the intervals between neural turns
    iv = struct('trial', [], 'i1', [], 'i2', [], 'neuralChange', [], 'handChange', []);
    for iTrial = 1:data.nTrial
        ind_turns = turnsPerTrial{iTrial};
        for k = 1:length(ind_turns)-1
            bins = ind_turns(k):ind_turns(k+1)-1;
            bins = bins(evaluated(iTrial, bins));
            if length(bins) < prm.MinIntervalBins
                continue
            end
            m = floor(length(bins)/3);
            first = bins(1:m);
            last = bins(end-m+1:end);
            iv.trial(end+1, 1) = iTrial;
            iv.i1(end+1, 1) = bins(1);
            iv.i2(end+1, 1) = bins(end);
            iv.neuralChange(end+1, 1) = circChange(neuralDir(iTrial, first), neuralDir(iTrial, last));
            iv.handChange(end+1, 1) = circChange(predCont(iTrial, first), predCont(iTrial, last));
        end
    end

    dm.params = prm;
    dm.lags = prm.Lags;
    dm.errCont_lag = errCont_lag;
    dm.bestLag = bestLag;
    dm.predCont = predCont;
    dm.predDisc = predDisc;
    dm.errCont = errCont;
    dm.errDisc = errDisc;
    dm.coverage = sum(evaluated(:))/max(sum(inPeriod(:)), 1);
    dm.intervals = iv;
    data.dirModels = dm;

end

function h = handDirAt(data, tq)
% Hand direction (deg, 0-360) of every trial at the times tq, interpolated
% on the unit circle (cos and sin separately)
    c = interp1(data.behav_t, cosd(data.hand_dir)', tq)';
    s = interp1(data.behav_t, sind(data.hand_dir)', tq)';
    h = mod(atan2d(s, c), 360);
end

function d = angDiff(a, b)
% Absolute angular difference (deg, 0-180)
    d = abs(mod(a - b + 180, 360) - 180);
end

function c = circChange(dirFirst, dirLast)
% Signed change (deg, -180 to 180) between the circular means of two sets of directions
    m1 = angle(mean(exp(1i*deg2rad(dirFirst))));
    m2 = angle(mean(exp(1i*deg2rad(dirLast))));
    c = rad2deg(angle(exp(1i*(m2 - m1))));
end

function dir = chordDirection(data, iTrial, t_start, t_end)
% Direction (deg, 0-360) of the straight line from the hand position at
% t_start to the hand position at t_end
    i1 = findIndex(t_start, data.behav_t);
    i2 = findIndex(t_end, data.behav_t);
    dir = mod(atan2d(data.hand_y(iTrial, i2) - data.hand_y(iTrial, i1), ...
                     data.hand_x(iTrial, i2) - data.hand_x(iTrial, i1)), 360);
end
