function data = getMissedTargets(data, varargin)
%GETMISSEDTARGETS detect the moments when the hand stopped near a target
% without reaching it, and only reached it later with a corrective movement.
%
% data = getMissedTargets(data)
% data = getMissedTargets(data, 'SpeedFrac', 0.2, 'MaxDistFactor', 3, 'MinApproach', 1)
%
% For every reach iReach of every trial (to target target_seq(iTrial, iReach+1)),
% from the time that target is available (its onset, or the time the
% previous target was reached if later) to the time it is reached:
% 1) the hand path is split into submovements at the minima of hand speed
%    that are below SpeedFrac x the peak speed of the reach;
% 2) a submovement ending at time t is a MISS if its endpoint
%    - is outside the logical radius r of the target,
%    - is less than MaxDistFactor x r from the target center, and
%    - is at least MinApproach cm closer to the target than the start of
%      the submovement (i.e. the submovement was aimed at the target).
% The target being reached later, the movement after a miss is a correction.
%
% OPTIONS (name-value):
% - 'SpeedFrac'     : speed minima threshold, fraction of the reach peak speed (default 0.2)
% - 'MaxDistFactor' : max endpoint distance to the target center, in target radii (default 3)
% - 'MinApproach'   : min decrease of the distance to the target over the submovement, cm (default 1)
%
% REQUIRES: data.hand_x, data.hand_y, data.hand_vel, data.behav_t,
%           data.targon_t, data.targreached_t, data.target_seq,
%           data.target_x, data.target_y, data.target_rlogic, data.nReach
% ADDS data.miss with one element per miss in the vectors:
% - trial, reach (iReach), target (target number)
% - t_miss     : time of the miss (s, trial clock: end of the missed submovement)
% - t_start    : start of the missed submovement
% - t_reached  : time the target was eventually reached
% - x, y       : hand position at the miss (cm, screen coordinates)
% - dist       : distance from the hand to the target edge at the miss (cm)
% and per trial:
% - nMiss [nTrial x 1], isError [nTrial x 1] (true if >= 1 miss)
% and the parameters used: miss.params

    p = inputParser;
    addParameter(p, 'SpeedFrac', 0.2);
    addParameter(p, 'MaxDistFactor', 3);
    addParameter(p, 'MinApproach', 1);
    parse(p, varargin{:});
    prm = p.Results;

    m = struct('trial', [], 'reach', [], 'target', [], 't_miss', [], 't_start', [], ...
        't_reached', [], 'x', [], 'y', [], 'dist', []);

    for iTrial = 1:data.nTrial
        for iReach = 1:data.nReach
            targ = data.target_seq(iTrial, iReach+1);
            t_reached = data.targreached_t(iTrial, iReach+1);
            t_start = max(data.targon_t(iTrial, iReach+1), data.targreached_t(iTrial, iReach)); % max ignores NaN
            if isnan(targ) || isnan(t_reached) || isnan(t_start) || t_start >= t_reached
                continue
            end
            ind = findIndex(t_start, data.behav_t):findIndex(t_reached, data.behav_t);
            [ind_seg_start, ind_seg_end] = submovements(data.hand_vel(iTrial, ind), prm.SpeedFrac);

            % distance from the hand to the target center along the reach
            d = hypot(data.hand_x(iTrial, ind) - data.target_x(targ), data.hand_y(iTrial, ind) - data.target_y(targ));
            r = data.target_rlogic(targ);
            for k = 1:length(ind_seg_end)
                i1 = ind_seg_start(k); i2 = ind_seg_end(k);
                isMiss = d(i2) > r && d(i2) < prm.MaxDistFactor*r && d(i1) - d(i2) >= prm.MinApproach;
                if isMiss
                    m.trial(end+1, 1) = iTrial;
                    m.reach(end+1, 1) = iReach;
                    m.target(end+1, 1) = targ;
                    m.t_miss(end+1, 1) = data.behav_t(ind(i2));
                    m.t_start(end+1, 1) = data.behav_t(ind(i1));
                    m.t_reached(end+1, 1) = t_reached;
                    m.x(end+1, 1) = data.hand_x(iTrial, ind(i2));
                    m.y(end+1, 1) = data.hand_y(iTrial, ind(i2));
                    m.dist(end+1, 1) = d(i2) - r;
                end
            end
        end
    end

    m.nMiss = accumarray([m.trial; data.nTrial], [ones(size(m.trial)); 0]);
    m.isError = m.nMiss > 0;
    m.params = prm;
    data.miss = m;

end

function [ind_start, ind_end] = submovements(speed, speedFrac)
% Submovements of a speed profile, delimited by the speed minima below
% speedFrac x peak speed (the last point of the profile ends the last one).
% The final submovement (ending at the profile end) is not returned: it
% reaches the target.
    speed = speed(:)';
    [~, ind_min] = findpeaks(-speed);
    ind_min = ind_min(speed(ind_min) < speedFrac*max(speed));
    ind_start = [1 ind_min];
    ind_end = ind_min;
    ind_start = ind_start(1:length(ind_end));
end
