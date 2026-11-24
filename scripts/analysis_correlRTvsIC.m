% Test whether the distance between baseline state and IC manifold is
% predictive of reactions times on condition and trial-basis

% % Clear workspace
% ccc;

% Load session of interest
% session = 'j210805-codraw'; 
session = 'y180410-codraw';
% session = 'j210702-land';
% session = 'y180911-land';

cfg = v4a_config();
% load([cfg.datadir session '/' session '_gpfa.mat'])

data.savefig = 0;

ind_nooutlier = find(~isoutlier(data.RT(:, 1)));
ind_nonan = find(~isnan(data.RT(:, 1)));
ind2keep = intersect(ind_nooutlier, ind_nonan);

RT = data.RT(ind2keep, 1);
cond = data.cond(ind2keep);
reach_dir = data.reach_dir(ind2keep, 1);

% Plot the RT per condition/direction to check with the correspondance in
% neural data proximity of baseline state to initial condition
for iCond = 1:data.nCond
    RT_cond = RT(cond==iCond); % only center-out
    RT_mean_perCond(iCond) = mean(RT_cond);
    RT_sde_perCond(iCond) = std(RT_cond)/sqrt(length(RT_cond));
    reach_dir_perCond(iCond) = mean(reach_dir(cond==iCond, 1));
end

offset = zeros(1, data.nCond);
if strcmp(data.task, 'land')
    offset = offset + 15*[-1 1 -1 1 -1 1 -1 1];
end
figure;
for ii=1:2
b{ii} = bar(reach_dir_perCond(ii:2:end)+offset(ii:2:end), RT_mean_perCond(ii:2:end), 0.4, 'facecolor', 'k');
hold on
errorbar(reach_dir_perCond(ii:2:end)+offset(ii:2:end), RT_mean_perCond(ii:2:end), RT_sde_perCond(ii:2:end), 'color', 'k', 'LineStyle', 'none', 'LineWidth', 1)
% hold on
b{ii}.FaceColor = 'flat';
b{ii}.CData = data.cmap(ii:2:data.nCond, :);
end
xticks(unique(reach_dir_perCond));
ylim([0 0.5])
xlabel('Direction (°)')
ylabel('RT (s)')
title([data.fname])
fixTicks

% First project the baseline activity (and central target off) in 2D space
state_baseline = squeeze(data.factors.m(findIndex(0, data.neural_t), :, :))'; % trial x factor
proj_baseline = (state_baseline-data.mean_prep)*data.coeff2D_prep;

dist_baseline_IC = sqrt(sum((proj_baseline-data.IC_per_trial{1}).^2, 2));

% Plot the RT per condition/direction to check with the correspondance in
% neural data proximity of baseline state to initial condition
dist_clean = dist_baseline_IC(ind2keep);
for iCond = 1:data.nCond
    dist_cond = dist_clean(cond==iCond); % only center-out
    dist_mean_perCond(iCond) = mean(dist_cond);
    dist_sde_perCond(iCond) = std(dist_cond)/sqrt(length(dist_cond));
end

offset = zeros(1, data.nCond);
if strcmp(data.task, 'land')
    offset = offset + 15*[-1 1 -1 1 -1 1 -1 1];
end
figure;
for ii=1:2
b{ii} = bar(reach_dir_perCond(ii:2:end)+offset(ii:2:end), dist_mean_perCond(ii:2:end), 0.4, 'facecolor', 'k');
hold on
errorbar(reach_dir_perCond(ii:2:end)+offset(ii:2:end), dist_mean_perCond(ii:2:end), dist_sde_perCond(ii:2:end), 'color', 'k', 'LineStyle', 'none', 'LineWidth', 1)
% hold on
b{ii}.FaceColor = 'flat';
b{ii}.CData = data.cmap(ii:2:data.nCond, :);
end
xticks(unique(reach_dir_perCond));
xlabel('Direction (°)')
ylabel('RT (s)')
title([data.fname])
fixTicks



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