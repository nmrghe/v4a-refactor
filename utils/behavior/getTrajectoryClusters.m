function data = getTrajectoryClusters(data, varargin)
%GETTRAJECTORYCLUSTERS cluster the hand trajectories of the trials and
% measure their variability around the nominal trajectory of each cluster.
%
% data = getTrajectoryClusters(data)
% data = getTrajectoryClusters(data, 'Feature', 'path', 'K', [], ...)
%
% Every trial is taken from the onset of target 2 to the time the last
% target is reached, and resampled at NPoints points so that trials of
% different durations can be compared:
% - 'path'     : 2D hand path, points equally spaced along the path (arc
%                length): compares the shape of the paths, whatever the speed.
%                The arc length is the integral of the (Savitzky-Golay
%                filtered) hand speed above MinSpeed, so that the tracking
%                jitter while the hand rests on a target does not add length
% - 'pathTime' : 2D hand path, points equally spaced in time (normalized
%                duration): shape and timing
% - 'speed'    : hand speed, points equally spaced in time: speed profile
% The resampled trajectories are clustered with k-means. The number of
% clusters is set by 'K', or chosen among 'KRange' as the one with the
% highest mean silhouette. The nominal trajectory of a cluster is the mean
% of its trajectories.
%
% OPTIONS (name-value):
% - 'Feature'    : 'path' (default), 'pathTime' or 'speed'
% - 'NPoints'    : # resampled points per trial (default 100)
% - 'K'          : # clusters; [] (default) to choose it with the silhouette
% - 'KRange'     : candidate # clusters when K = [] (default 2:10)
% - 'Replicates' : # k-means initializations (default 20)
% - 'MinSpeed'   : (cm/s) speed below which the hand is considered still,
%                  for the arc length of the 'path' feature (default 2)
% - 'Trials'     : [nTrial x 1] logical, trials to include (default: all
%                  trials with a complete trajectory)
%
% REQUIRES: data.hand_x, data.hand_y, data.hand_vel, data.behav_t,
%           data.targon_t, data.targreached_t, data.nReach, data.cond
% ADDS data.trajClust with fields:
% - params      : the options used
% - win         : [nTrial x 2] start / end of the period (s, trial clock)
% - traj        : [nTrial x NPoints x nDim] resampled trajectories (nDim = 2
%                 for paths: x and y in cm, 1 for speed in cm/s), NaN if excluded
% - included    : [nTrial x 1] trials that were clustered
% - kRange, silhouette : mean silhouette for every candidate # clusters
% - k           : # clusters used
% - idx         : [nTrial x 1] cluster of every trial (NaN if excluded)
% - nominal     : [NPoints x nDim x k] mean trajectory of every cluster
% - deviation   : [nTrial x 1] mean distance (cm, or cm/s for speed)
%                 between the trial and the nominal trajectory of its cluster
% - spread      : [NPoints x k] RMS distance to the nominal at every point
%                 (variability along the trajectory)
% - nTrialPerCluster : [1 x k]
% - condTable   : [nCond x k] # trials of every condition in every cluster
% - ARI         : adjusted Rand index between clusters and conditions
%                 (1 = clusters are the conditions, ~0 = unrelated)

    p = inputParser;
    addParameter(p, 'Feature', 'path');
    addParameter(p, 'NPoints', 100);
    addParameter(p, 'K', []);
    addParameter(p, 'KRange', 2:10);
    addParameter(p, 'Replicates', 20);
    addParameter(p, 'MinSpeed', 2);
    addParameter(p, 'Trials', true(data.nTrial, 1));
    parse(p, varargin{:});
    prm = p.Results;
    N = prm.NPoints;

    % ---- Resample every trial
    win = [data.targon_t(:, 2), data.targreached_t(:, data.nReach+1)];
    nDim = 2;
    if strcmp(prm.Feature, 'speed')
        nDim = 1;
    end
    traj = nan(data.nTrial, N, nDim);
    for iTrial = 1:data.nTrial
        if ~prm.Trials(iTrial) || any(isnan(win(iTrial, :)))
            continue
        end
        ind = findIndex(win(iTrial, 1), data.behav_t):findIndex(win(iTrial, 2), data.behav_t);
        traj(iTrial, :, :) = resampleTrial(data, iTrial, ind, prm, N);
    end
    included = prm.Trials(:) & all(all(~isnan(traj), 3), 2);

    % ---- Cluster (features = all resampled values of a trial)
    X = reshape(traj(included, :, :), sum(included), []);
    if isempty(prm.K)
        kRange = prm.KRange(prm.KRange < size(X, 1));
        sil = nan(size(kRange));
        for iK = 1:length(kRange)
            idx_k = kmeans(X, kRange(iK), 'Replicates', prm.Replicates);
            sil(iK) = mean(silhouette(X, idx_k));
        end
        [~, iBest] = max(sil);
        k = kRange(iBest);
    else
        kRange = prm.K;
        sil = nan;
        k = prm.K;
    end
    idx_inc = kmeans(X, k, 'Replicates', prm.Replicates);
    idx = nan(data.nTrial, 1);
    idx(included) = idx_inc;

    % ---- Nominal trajectories and variability around them
    nominal = nan(N, nDim, k);
    spread = nan(N, k);
    deviation = nan(data.nTrial, 1);
    for c = 1:k
        T = traj(idx == c, :, :);                       % trials x points x dims
        nominal(:, :, c) = reshape(mean(T, 1), N, nDim);
        dist = sqrt(sum((T - reshape(nominal(:, :, c), 1, N, nDim)).^2, 3)); % trials x points
        spread(:, c) = sqrt(mean(dist.^2, 1))';
        deviation(idx == c) = mean(dist, 2);
    end

    % ---- Clusters vs task conditions
    condTable = accumarray([data.cond(included) idx_inc], 1, [data.nCond k]);

    tc.params = prm;
    tc.win = win;
    tc.traj = traj;
    tc.included = included;
    tc.kRange = kRange;
    tc.silhouette = sil;
    tc.k = k;
    tc.idx = idx;
    tc.nominal = nominal;
    tc.deviation = deviation;
    tc.spread = spread;
    tc.nTrialPerCluster = accumarray(idx_inc, 1, [k 1])';
    tc.condTable = condTable;
    tc.ARI = adjustedRandIndex(data.cond(included), idx_inc);
    data.trajClust = tc;

end

function y = resampleTrial(data, iTrial, ind, prm, N)
% Trial resampled at N points: [N x 2] path or [N x 1] speed
    x = data.hand_x(iTrial, ind)';
    yy = data.hand_y(iTrial, ind)';
    ok = ~isnan(x) & ~isnan(yy);
    feature = prm.Feature;
    switch feature
        case 'path'
            % arc length from the filtered speed, ignoring the jitter at rest
            v = data.hand_vel(iTrial, ind)';
            v(isnan(v) | v < prm.MinSpeed) = 0;
            s = cumsum(v)*data.behav_wbin;
            ok = ok & [true; diff(s) > 0];             % keep the samples where the hand moved
            sq = linspace(s(find(ok, 1)), s(find(ok, 1, 'last')), N)';
            y = [interp1(s(ok), x(ok), sq), interp1(s(ok), yy(ok), sq)];
        case 'pathTime'
            t = linspace(0, 1, length(ind))';
            y = [interp1(t(ok), x(ok), linspace(0, 1, N)'), interp1(t(ok), yy(ok), linspace(0, 1, N)')];
        case 'speed'
            v = data.hand_vel(iTrial, ind)';
            t = linspace(0, 1, length(ind))';
            okv = ~isnan(v);
            y = interp1(t(okv), v(okv), linspace(0, 1, N)');
        otherwise
            error('Unknown feature ''%s''.', feature)
    end
end

function ari = adjustedRandIndex(a, b)
% Adjusted Rand index between two labelings of the same items
    [~, ~, a] = unique(a(:));
    [~, ~, b] = unique(b(:));
    n = length(a);
    C = accumarray([a b], 1);
    comb2 = @(x) x.*(x-1)/2;
    sumC = sum(comb2(C(:)));
    sumA = sum(comb2(sum(C, 2)));
    sumB = sum(comb2(sum(C, 1)));
    expected = sumA*sumB/comb2(n);
    ari = (sumC - expected)/((sumA + sumB)/2 - expected);
end
