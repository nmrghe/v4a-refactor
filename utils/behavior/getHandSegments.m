function data = getHandSegments(data, varargin)
%GETHANDSEGMENTS cut the hand path of every trial into segments at the
% hand speed minima (hand turns).
%
% data = getHandSegments(data)
% data = getHandSegments(data, 'Resolution', 0.02, 'MinProminence', 0)
%
% On every trial iTrial, within the period from the offset of the central
% target (data.targoff_t(:, 1)) to the time the last target is reached
% (data.targreached_t(:, nReach+1)):
% 1) the hand speed data.hand_vel is resampled on a time grid: data.neural_t
%    if it exists, otherwise a regular grid with step 'Resolution' (20 ms,
%    the neural bin). This is the same rule as getNeuralTurns, so the turns
%    are the same as data.hand_turnId_singleTrial when neural_t exists.
% 2) the hand turns are all the local minima of this speed (findpeaks on
%    -speed) inside the period. With 'MinProminence' > 0, a minimum is kept
%    only if the speed rises by at least MinProminence (cm/s) above it on
%    both sides before it drops below it again (the prominence of the dip,
%    as in findpeaks): this removes the small dips of the speed while the
%    hand is at rest or nearly constant, and keeps the deepest point of a
%    stop.
% 3) the segments are the pieces of the hand path between consecutive
%    boundaries [period start, turn 1, ..., turn n, period end]: n turns
%    give n+1 segments, numbered from early (1) to late in the trial.
%
% OPTIONS (name-value):
% - 'Resolution' : (s) step of the time grid when data.neural_t does not
%                  exist (default 0.02)
% - 'MinProminence' : (cm/s) smallest depth of a kept speed dip (default 0:
%                  all the minima, as data.hand_turnId_singleTrial)
%
% REQUIRES: data.hand_vel, data.behav_t, data.targoff_t, data.targreached_t,
%           data.nReach (data.neural_t if present)
% ADDS data.handSeg with fields:
% - params
% - turn_t : {nTrial x 1} times of the hand turns in the period (s, trial clock)
% - bounds : {nTrial x 1} segment boundaries [start, turn_t, end] (s)
% - nSeg   : [nTrial x 1] number of segments (NaN if the period is undefined)

    p = inputParser;
    addParameter(p, 'Resolution', 0.02);
    addParameter(p, 'MinProminence', 0);
    parse(p, varargin{:});
    prm = p.Results;

    if isfield(data, 'neural_t')
        tGrid = data.neural_t(:)';
    else
        tGrid = data.behav_t(1):prm.Resolution:data.behav_t(end);
    end

    turn_t = cell(data.nTrial, 1);
    bounds = cell(data.nTrial, 1);
    nSeg = nan(data.nTrial, 1);
    for iTrial = 1:data.nTrial
        t0 = data.targoff_t(iTrial, 1);
        t1 = data.targreached_t(iTrial, data.nReach+1);
        if isnan(t0) || isnan(t1)
            continue
        end
        speed = interp1(data.behav_t, data.hand_vel(iTrial, :), tGrid);
        [~, ind_min] = findpeaks(-speed);
        if prm.MinProminence > 0
            ind_min = ind_min(dipProminence(speed, ind_min) >= prm.MinProminence);
        end
        tt = tGrid(ind_min);
        turn_t{iTrial} = tt(tt > t0 & tt < t1);
        bounds{iTrial} = [t0, turn_t{iTrial}, t1];
        nSeg(iTrial) = length(bounds{iTrial}) - 1;
    end

    data.handSeg.params = prm;
    data.handSeg.turn_t = turn_t;
    data.handSeg.bounds = bounds;
    data.handSeg.nSeg = nSeg;

end

function prom = dipProminence(speed, ind_min)
% Depth of every speed minimum ind_min: on each side, the highest speed
% reached before the speed drops below the minimum again (or the trial
% ends); the depth is the lower of the two heights minus the minimum.
    n = length(speed);
    prom = zeros(size(ind_min));
    for k = 1:length(ind_min)
        i = ind_min(k);
        v = speed(i);
        iLeft = find(speed(1:i-1) < v, 1, 'last');
        if isempty(iLeft), iLeft = 1; end
        iRight = i + find(speed(i+1:n) < v, 1);
        if isempty(iRight), iRight = n; end
        prom(k) = min(max(speed(iLeft:i)), max(speed(i:iRight))) - v;
    end
end
