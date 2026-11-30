%% ANALYSIS_TRAJECTORYCLUSTERS - cluster the hand trajectories and measure
% their variability around the nominal trajectory of each cluster
%
% Loads data/<session>/<session>_behavior.mat (or _gpfa.mat), resamples the
% hand trajectory of every trial (target 2 onset -> last target reached)
% and clusters them with k-means (getTrajectoryClusters). Each cluster is
% assumed to correspond to one nominal trajectory, its mean.
% feature = 'path'     : 2D path shape (points equally spaced along the path)
%           'pathTime' : 2D path with its timing (points equally spaced in time)
%           'speed'    : hand speed profile (normalized time)
%
% Figures (saved in figs/<session>/behavior/trajectoryClusters/ if savefig):
% - trajClusters_<feature>_overview : all trajectories colored by cluster
%   with the nominal trajectories, silhouette vs # clusters, and the number
%   of trials of every condition in every cluster (adjusted Rand index)
% - trajClusters_<feature>_perCluster : one panel per cluster with its
%   trials, nominal trajectory and variability band (+/- spread), the
%   spread along the trajectory, and the distribution of the deviation of
%   the trials from their nominal trajectory
% A table of the clusters of all sessions is printed at the end.

ccc;
cfg = v4a_config();

%% Parameters
sessions = cfg.sessions;  % default list, see utils/v4a_config.m
savefig = 0;
stage = 'behavior';       % 'behavior' or 'gpfa' (both contain the hand data)
feature = 'path';         % 'path', 'pathTime' or 'speed'
K = [];                   % # clusters; [] = chosen by the silhouette among KRange
KRange = 2:10;
nPoints = 100;            % resampled points per trial
excludeMisses = false;    % exclude the error trials (near passes, see getMissedTargets)
rng('default');           % reproducible k-means

%% Run every session
summary = table();
for iSession = 1:length(sessions)
    session = sessions{iSession};
    data = loadSession(session, stage);
    data = initFigureOutput(data, session, 'behavior/trajectoryClusters', savefig);

    trials = true(data.nTrial, 1);
    if excludeMisses
        data = getMissedTargets(data);
        trials = ~data.miss.isError;
    end
    data = getTrajectoryClusters(data, 'Feature', feature, 'K', K, 'KRange', KRange, ...
        'NPoints', nPoints, 'Trials', trials);

    plotClusterOverview(data)
    plotClusterVariability(data)

    tc = data.trajClust;
    for c = 1:tc.k
        row.session = string(session);
        row.cluster = c;
        row.nTrial = tc.nTrialPerCluster(c);
        [~, row.mainCond] = max(tc.condTable(:, c));
        row.purity = max(tc.condTable(:, c))/sum(tc.condTable(:, c)); % fraction of trials of the main condition
        row.medianDeviation = median(tc.deviation(tc.idx == c));
        row.meanSpread = mean(tc.spread(:, c));
        row.ARI = tc.ARI;
        summary = [summary; struct2table(row)];
    end
end

disp(summary)
disp('Done.')

%% Local functions

function [unitLabel, isPath] = featureInfo(tc)
% Units of the trajectories and whether they are 2D paths
    isPath = ~strcmp(tc.params.Feature, 'speed');
    if isPath
        unitLabel = 'cm';
    else
        unitLabel = 'cm/s';
    end
end

function plotTraj(data, T, x0, y0, isPath, varargin)
% Plot trajectories T [nTraj x nPoints x nDim]: paths in the plane
% (centered on the central target) or speed vs normalized time
    s = linspace(0, 1, size(T, 2));
    for i = 1:size(T, 1)
        if isPath
            plot(T(i, :, 1)-x0, T(i, :, 2)-y0, varargin{:})
        else
            plot(s, T(i, :, 1), varargin{:})
        end
        hold on
    end
end

function plotClusterOverview(data)
% All trajectories by cluster, silhouette vs k, and clusters vs conditions
    tc = data.trajClust;
    [unitLabel, isPath] = featureInfo(tc);
    colors = lines(tc.k);
    x0 = data.target_x(1); y0 = data.target_y(1);
    fig_fullscreen;

    subplot(2, 3, [1 4])
    for c = 1:tc.k
        plotTraj(data, tc.traj(tc.idx == c, :, :), x0, y0, isPath, '-', 'Color', [colors(c, :) 0.25], 'LineWidth', 0.5)
    end
    for c = 1:tc.k
        plotTraj(data, permute(tc.nominal(:, :, c), [3 1 2]), x0, y0, isPath, '-', 'Color', colors(c, :), 'LineWidth', 3)
    end
    if isPath
        plotTarget(data, 'centered');
        axis equal
        xlabel('Hand x (cm)'); ylabel('Hand y (cm)')
    else
        xlabel('Normalized time'); ylabel(['Hand speed (' unitLabel ')'])
    end
    title(sprintf('%d clusters (%s), %d trials', tc.k, tc.params.Feature, sum(tc.included)))
    fixTicks

    subplot(2, 3, 2)
    if numel(tc.kRange) > 1
        plot(tc.kRange, tc.silhouette, 'k.-', 'MarkerSize', 15)
        hold on
        xline(tc.k, 'r--')
        xlabel('# clusters')
        ylabel('Mean silhouette')
        title('Choice of the # clusters')
    else
        axis off
        title(sprintf('# clusters fixed to %d', tc.k))
    end
    fixTicks

    subplot(2, 3, 3)
    imagesc(tc.condTable)
    colormap(gca, flipud(gray))
    colorbar
    xlabel('Cluster')
    ylabel('Condition')
    xticks(1:tc.k); yticks(1:data.nCond)
    title(sprintf('# trials per condition and cluster (ARI = %.2f)', tc.ARI))
    fixTicks

    subplot(2, 3, [5 6])
    for c = 1:tc.k
        plot(linspace(0, 1, size(tc.spread, 1)), tc.spread(:, c), '-', 'Color', colors(c, :), 'LineWidth', 1.5)
        hold on
    end
    if isPath
        xlabel('Normalized position along the path')
    else
        xlabel('Normalized time')
    end
    ylabel(['Spread around the nominal (' unitLabel ')'])
    legend(arrayfun(@(c) sprintf('Cluster %d (n = %d)', c, tc.nTrialPerCluster(c)), 1:tc.k, 'UniformOutput', false), ...
        'Location', 'eastoutside')
    title('Variability along the trajectory (RMS distance to the nominal)')
    fixTicks

    annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle', 'none');
    saveFigure(gcf, data, ['trajClusters_' tc.params.Feature '_overview'])
end

function plotClusterVariability(data)
% One panel per cluster: trials, nominal trajectory and +/- spread band,
% then the distribution of the deviations of the trials of every cluster
    tc = data.trajClust;
    [unitLabel, isPath] = featureInfo(tc);
    colors = lines(tc.k);
    x0 = data.target_x(1); y0 = data.target_y(1);
    nCol = ceil(sqrt(tc.k + 1));
    nRow = ceil((tc.k + 1)/nCol);
    fig_fullscreen;

    for c = 1:tc.k
        subplot(nRow, nCol, c)
        plotTraj(data, tc.traj(tc.idx == c, :, :), x0, y0, isPath, '-', 'Color', [0.6 0.6 0.6], 'LineWidth', 0.5)
        nom = tc.nominal(:, :, c);
        if isPath
            % band: nominal +/- spread, perpendicular to the nominal path
            tangent = gradient(nom')';
            normal = [-tangent(:, 2) tangent(:, 1)] ./ max(hypot(tangent(:, 1), tangent(:, 2)), eps);
            band1 = nom + tc.spread(:, c).*normal;
            band2 = nom - tc.spread(:, c).*normal;
            plot(band1(:, 1)-x0, band1(:, 2)-y0, '--', 'Color', colors(c, :))
            hold on
            plot(band2(:, 1)-x0, band2(:, 2)-y0, '--', 'Color', colors(c, :))
            hold on
            plot(nom(:, 1)-x0, nom(:, 2)-y0, '-', 'Color', colors(c, :), 'LineWidth', 3)
            hold on
            plotTarget(data, 'centered');
            axis equal
            set(gca, 'XTick', [], 'YTick', [])
        else
            s = linspace(0, 1, size(nom, 1))';
            plot(s, nom + tc.spread(:, c), '--', 'Color', colors(c, :))
            hold on
            plot(s, nom - tc.spread(:, c), '--', 'Color', colors(c, :))
            hold on
            plot(s, nom, '-', 'Color', colors(c, :), 'LineWidth', 3)
            xlabel('Normalized time'); ylabel(['Speed (' unitLabel ')'])
        end
        [~, mainCond] = max(tc.condTable(:, c));
        title(sprintf('Cluster %d: n = %d, main cond. %d (%.0f%%)\nmedian deviation %.2f %s', c, ...
            tc.nTrialPerCluster(c), mainCond, 100*max(tc.condTable(:, c))/tc.nTrialPerCluster(c), ...
            median(tc.deviation(tc.idx == c)), unitLabel), 'FontSize', 8)
        fixTicks
    end

    % Deviation of every trial from its nominal trajectory, per cluster
    subplot(nRow, nCol, tc.k + 1)
    for c = 1:tc.k
        dev = tc.deviation(tc.idx == c);
        scatter(c + 0.15*randn(size(dev)), dev, 10, colors(c, :), 'filled')
        hold on
        plot(c + [-0.3 0.3], median(dev)*[1 1], 'k-', 'LineWidth', 2)
        hold on
    end
    xlim([0.5 tc.k+0.5])
    xticks(1:tc.k)
    xlabel('Cluster')
    ylabel(['Deviation from the nominal (' unitLabel ')'])
    title('Trial-to-trial variability')
    fixTicks

    subtitle(['Trajectory clusters (' tc.params.Feature '): trials (grey), nominal (thick), nominal +/- spread (dashed)']);
    annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle', 'none');
    saveFigure(gcf, data, ['trajClusters_' tc.params.Feature '_perCluster'])
end
