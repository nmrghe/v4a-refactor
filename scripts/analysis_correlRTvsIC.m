%% ANALYSIS_CORRELRTVSIC - does the distance between the baseline neural
% state and the initial condition (IC) predict the reaction time?
%
% Loads data/<session>/<session>_gpfa.mat and, for the center-out movement
% (outlier and NaN RTs excluded), plots:
% - mean RT (+ SEM) per reach direction
% - mean distance between the baseline state (target 1 offset, projected in
%   the prep subspace) and the single-trial IC, per reach direction
% - baseline states and ICs in the prep subspace
% - single-trial RT vs distance, with the regression line and correlation

ccc;
cfg = v4a_config();

%% Parameters
session = 'y180410-codraw'; % 'j210805-codraw', 'y180410-codraw', 'j210702-land', 'y180911-land'

%% Load and select the trials
data = loadSession(session, 'gpfa');
data.savefig = 0;

ind2keep = intersect(find(~isoutlier(data.RT(:, 1))), find(~isnan(data.RT(:, 1))));
RT = data.RT(ind2keep, 1);
cond = data.cond(ind2keep);
reach_dir = data.reach_dir(ind2keep, 1);
reach_dir_perCond = arrayfun(@(iCond) mean(reach_dir(cond == iCond, 1)), 1:data.nCond);

%% RT per direction
plotPerDirection(data, RT, cond, reach_dir_perCond, 'RT (s)', [0 0.5])

%% Distance between the baseline state and the IC
state_baseline = squeeze(data.factors.m(findIndex(0, data.neural_t), :, :))'; % trial x factor
proj_baseline = (state_baseline - data.mean_prep)*data.coeff2D_prep;
dist_baseline_IC = sqrt(sum((proj_baseline - data.IC_per_trial{1}).^2, 2));
plotPerDirection(data, dist_baseline_IC(ind2keep), cond, reach_dir_perCond, 'Baseline state to IC distance (a.u.)', [])

%% Baseline states and ICs in the prep subspace
figure;
scatter(proj_baseline(ind2keep, 1), proj_baseline(ind2keep, 2), 10, 'k', 'filled', 'MarkerFaceAlpha', 0.5)
hold on
scatter(mean(proj_baseline(ind2keep, 1)), mean(proj_baseline(ind2keep, 2)), 100, 'k', 'filled')
hold on
scatter(data.IC_per_trial{1}(ind2keep, 1), data.IC_per_trial{1}(ind2keep, 2), 10, data.cmap(cond, :), 'filled', 'MarkerFaceAlpha', 0.5)
hold on
scatter(mean(data.IC{1}(:, 1, :), 3), mean(data.IC{1}(:, 2, :), 3), 100, data.cmap(1:data.nCond, :), 'filled')
axis([-1.5 1.5 -1.5 1.5])
xlabel('PC1')
ylabel('PC2')
fixTicks

%% Single-trial RT vs distance
hFig = figure;
plotReg(dist_baseline_IC(ind2keep), RT, hFig, 'k', 0, 1);
hold on
scatter(dist_baseline_IC(ind2keep), RT, 20, data.cmap(cond, :), 'filled')
[rho, pval] = corr(dist_baseline_IC(ind2keep), RT);
hold on
xlabel('Baseline state to IC distance (a.u.)')
ylabel('RT (s)')
xlim([0 inf])
ylim([0 inf])
title(['r = ' num2str(rho) ', p = ' num2str(pval)])
fixTicks

%% Local functions

function plotPerDirection(data, values, cond, reach_dir_perCond, yLabel, yLim)
% Bar plot of the mean (+ SEM) of values per condition, at the reach
% direction of the condition (bars of adjacent conditions are offset by
% 15 deg in the landing task to avoid overlaps)
    for iCond = 1:data.nCond
        v = values(cond == iCond);
        mean_perCond(iCond) = mean(v);
        sem_perCond(iCond) = std(v)/sqrt(length(v));
    end
    offset = zeros(1, data.nCond);
    if strcmp(data.task, 'land')
        offset = offset + 15*[-1 1 -1 1 -1 1 -1 1];
    end
    figure;
    for ii = 1:2 % odd and even conditions
        b{ii} = bar(reach_dir_perCond(ii:2:end)+offset(ii:2:end), mean_perCond(ii:2:end), 0.4, 'facecolor', 'k');
        hold on
        errorbar(reach_dir_perCond(ii:2:end)+offset(ii:2:end), mean_perCond(ii:2:end), sem_perCond(ii:2:end), ...
            'color', 'k', 'LineStyle', 'none', 'LineWidth', 1)
        b{ii}.FaceColor = 'flat';
        b{ii}.CData = data.cmap(ii:2:data.nCond, :);
    end
    xticks(unique(reach_dir_perCond));
    if ~isempty(yLim)
        ylim(yLim)
    end
    xlabel('Direction (°)')
    ylabel(yLabel)
    title([data.fname])
    fixTicks
end
