function data = getMissedTargets(data, varargin)
%GETMISSEDTARGETS detect the moments when the hand passed close to a target
% without touching it, and had to come back to it later.
%
% data = getMissedTargets(data)
% data = getMissedTargets(data, 'MaxDist', 2, 'MinRecede', 0.5)
%
% The subject traces smooth trajectories through targets that can be
% shown simultaneously, so a miss does not require the hand to stop: it is
% a near pass. For every target of every trial (target_seq(iTrial, k),
% k = 2..nReach+1), between the onset of the target and the time it is
% reached, the distance d(t) from the hand to the target center is
% computed. A MISS is a local minimum of d (closest approach) where:
% - the hand stays outside the target: d > r (r = logical radius),
% - the hand comes close to the target: d < MaxDist x r,
% - the hand then moves away from the target by at least MinRecede x r
%   before coming back to it (i.e. it really missed it and went back),
% - it is the closest point of this pass (small wiggles of the distance
%   around the closest approach are not counted as separate misses).
% With simultaneous targets, a near pass on a target that is reached later
% in the trial (after other targets) is detected as well.
%
% OPTIONS (name-value, in units of the target logical radius r):
% - 'MaxDist'   : max distance from the target center at the closest approach (default 2)
% - 'MinRecede' : min increase of the distance after the closest approach (default 0.5)
%
% REQUIRES: data.hand_x, data.hand_y, data.behav_t, data.targon_t,
%           data.targreached_t, data.target_seq, data.target_x,
%           data.target_y, data.target_rlogic, data.nReach
% ADDS data.miss with one element per miss in the vectors:
% - trial, reach (k-1, i.e. reach # leading to the target), target (target number)
% - t_miss     : time of the closest approach (s, trial clock)
% - t_start    : start of the approach (last time the hand was MinRecede x r
%                farther from the target than at the miss, or target onset)
% - t_reached  : time the target was eventually reached
% - x, y       : hand position at the closest approach (cm, screen coordinates)
% - dist       : distance from the hand to the target edge at the miss (cm)
% and per trial:
% - nMiss [nTrial x 1], isError [nTrial x 1] (true if >= 1 miss)
% and the parameters used: miss.params

    p = inputParser;
    addParameter(p, 'MaxDist', 2);
    addParameter(p, 'MinRecede', 0.5);
    parse(p, varargin{:});
    prm = p.Results;

    m = struct('trial', [], 'reach', [], 'target', [], 't_miss', [], 't_start', [], ...
        't_reached', [], 'x', [], 'y', [], 'dist', []);

    for iTrial = 1:data.nTrial
        for iReach = 1:data.nReach
            targ = data.target_seq(iTrial, iReach+1);
            t_on = data.targon_t(iTrial, iReach+1);
            t_reached = data.targreached_t(iTrial, iReach+1);
            if isnan(targ) || isnan(t_on) || isnan(t_reached) || t_on >= t_reached
                continue
            end
            ind = findIndex(t_on, data.behav_t):findIndex(t_reached, data.behav_t);
            d = hypot(data.hand_x(iTrial, ind) - data.target_x(targ), ...
                      data.hand_y(iTrial, ind) - data.target_y(targ));
            r = data.target_rlogic(targ);

            [ind_miss, ind_start] = nearPasses(d, r, prm);
            for k = 1:length(ind_miss)
                i = ind_miss(k);
                i_start = ind_start(k);
                m.trial(end+1, 1) = iTrial;
                m.reach(end+1, 1) = iReach;
                m.target(end+1, 1) = targ;
                m.t_miss(end+1, 1) = data.behav_t(ind(i));
                m.t_start(end+1, 1) = data.behav_t(ind(i_start));
                m.t_reached(end+1, 1) = t_reached;
                m.x(end+1, 1) = data.hand_x(iTrial, ind(i));
                m.y(end+1, 1) = data.hand_y(iTrial, ind(i));
                m.dist(end+1, 1) = d(i) - r;
            end
        end
    end

    m.nMiss = accumarray([m.trial; data.nTrial], [ones(size(m.trial)); 0]);
    m.isError = m.nMiss > 0;
    m.params = prm;
    data.miss = m;

end

function [ind_miss, ind_start] = nearPasses(d, r, prm)
% Closest approaches of the distance profile d that are misses (see the
% header), and the start of the approach to each of them (last time the
% hand was MinRecede x r farther than at the miss, or the start of d)
    d = d(:)';
    [~, ind_min] = findpeaks(-d); % local minima of the distance
    ind_miss = [];
    ind_start = [];
    for i = ind_min
        if ~(d(i) > r && d(i) < prm.MaxDist*r)
            continue % touched the target, or too far from it
        end
        % It must be the lowest point of its dip: the hand must move away by
        % h = MinRecede x r before getting closer than d(i), both after the
        % miss (it went away, then came back) and before it (since the
        % previous time it was that far, or since the target onset)
        h = prm.MinRecede*r;
        after = d(i+1:end);
        j_far = find(after >= d(i) + h, 1);
        j_closer = find(after < d(i), 1);
        recedes = ~isempty(j_far) && (isempty(j_closer) || j_far < j_closer);
        i_far_before = find(d(1:i-1) >= d(i) + h, 1, 'last');
        if isempty(i_far_before)
            i_far_before = 1;
        end
        lowestBefore = ~any(d(i_far_before:i-1) < d(i));
        if recedes && lowestBefore
            ind_miss(end+1) = i;
            ind_start(end+1) = i_far_before;
        end
    end
end
