%% ANALYSIS_TURNCOUNTS - do trials with more hand turns also have more
% neural turns?
%
% Turns are the minima of hand speed / neural speed (see getNeuralTurns).
% Loads data/<session>/<session>_gpfa.mat, counts the hand and neural
% turns of every trial within a period (getTurnCounts) and correlates the
% counts across trials.
%
% The neural trajectory also turns when the hand starts moving from rest
% (initial condition), with no hand turn (the hand accelerates from rest).
% With excludeFirstNeuralTurn (default), the first neural turn of the
% period is not counted; to check that it is the turn at movement onset,
% its median lag to the movement onset (data.move_t(:, 1)) and the
% interquartile range of this lag are reported (see getTurnCounts).
%
% Longer trials have more turns of both kinds, which alone creates a
% positive correlation. The script therefore also reports:
% - the partial correlation of the counts controlling for the duration
% - the comparison of the turn rates (turns per second of the period): are
%   neural turns as frequent as hand turns? Paired across trials (each
%   trial gives one hand rate and one neural rate): Wilcoxon signed-rank
%   test on the per-trial differences rateNeural - rateHand. The means of
%   the two rates and of their per-trial difference are given with their
%   95% CI (mean +/- t(0.975, n-1) x SEM, n = # trials)
%
% Affine fit of the counts, # neural turns = slope * # hand turns + offset,
% to test whether neural and hand turns match one to one (slope 1, offset 0):
% - OLS : ordinary least squares, with 95% CI and t-tests of slope = 1 and
%         offset = 0. OLS assumes no noise on the hand counts, which biases
%         the slope towards 0 when both counts are noisy.
% - TLS : total least squares (orthogonal regression, symmetric in the two
%         counts), with 95% CI from a bootstrap over trials.
%
% Figure (one per session, saved in figs/<session>/neural/turns/
% turnCounts_<period>.pdf if savefig):
% - left   : # neural turns vs # hand turns (dot area = # trials), OLS
%            (red) and TLS (blue) fits, identity line (dashed)
% - middle : violin plots of the hand and neural turn rates across trials
%            (mean: white dot, median: black line), grey lines join the two
%            rates of each trial
% - right  : # turns vs duration of the period, hand (blue) and neural (black)
% The statistics of all sessions are printed as a table at the end.

ccc;
cfg = v4a_config();

%% Parameters
sessions = cfg.sessions; % default list, see utils/v4a_config.m
savefig = 1;
period = 'movement';     % 'movement' (target 2 onset -> last target reached) or 'trial'
excludeFirstNeuralTurn = true; % do not count the first neural turn of the period (movement onset)
nBoot = 1000;            % bootstrap resamples for the TLS confidence intervals
rng('default');          % reproducible bootstrap

%% Run every session
stats = table();
for iSession = 1:length(sessions)
    session = sessions{iSession};
    data = loadSession(session, 'gpfa');
    data = initFigureOutput(data, session, 'neural/turns', savefig);

    data = getTurnCounts(data, period, 'ExcludeFirstNeuralTurn', excludeFirstNeuralTurn);
    s = turnCountStats(data.turnCount, nBoot);
    s.session = string(session);
    stats = [stats; struct2table(s)];

    plotTurnCounts(data, s)
end

stats = movevars(stats, 'session', 'Before', 1);
disp(stats)
disp('Done.')

%% Local functions

function s = turnCountStats(tc, nBoot)
% Correlations and affine fits across trials (trials with a NaN count are excluded)
    ok = ~isnan(tc.nHand) & ~isnan(tc.nNeural) & tc.duration > 0;
    nHand = tc.nHand(ok);
    nNeural = tc.nNeural(ok);
    s.nTrial = sum(ok);
    s.meanHandTurns = mean(nHand);
    s.meanNeuralTurns = mean(nNeural);
    if tc.excludeFirstNeuralTurn
        lag = tc.firstNeuralTurn_lag(ok & ~isnan(tc.firstNeuralTurn_lag)); % s, first neural turn - movement onset
        s.medianFirstTurnLag = median(lag);
        s.firstTurnLag_IQR = prctile(lag, [25 75]);
    end
    [s.r_counts, s.p_counts] = corr(nHand, nNeural, 'Type', 'Pearson');
    [s.rho_counts, s.p_rho_counts] = corr(nHand, nNeural, 'Type', 'Spearman');
    [s.r_partial, s.p_partial] = partialcorr(nHand, nNeural, tc.duration(ok));
    % Turn rates: paired comparison (same trials)
    s.meanRateHand = mean(tc.rateHand(ok));
    s.rateHand_CI = meanCI(tc.rateHand(ok));
    s.meanRateNeural = mean(tc.rateNeural(ok));
    s.rateNeural_CI = meanCI(tc.rateNeural(ok));
    s.meanRateDiff = mean(tc.rateNeural(ok) - tc.rateHand(ok));       % paired: neural - hand, per trial
    s.rateDiff_CI = meanCI(tc.rateNeural(ok) - tc.rateHand(ok));
    s.medianRateDiff = median(tc.rateNeural(ok) - tc.rateHand(ok));
    s.p_rates = signrank(tc.rateNeural(ok), tc.rateHand(ok));

    % Affine fits: nNeural = slope * nHand + offset
    ols = olsFit(nHand, nNeural);
    s.ols_slope = ols.b(2);   s.ols_slope_CI = ols.CI(2, :);   s.p_ols_slope_eq1 = ols.p_slope_eq1;
    s.ols_offset = ols.b(1);  s.ols_offset_CI = ols.CI(1, :);  s.p_ols_offset_eq0 = ols.p_offset_eq0;
    [s.tls_slope, s.tls_offset] = tlsFit(nHand, nNeural);
    boot = nan(nBoot, 2);
    for iBoot = 1:nBoot
        ind = randi(length(nHand), length(nHand), 1);
        [boot(iBoot, 1), boot(iBoot, 2)] = tlsFit(nHand(ind), nNeural(ind));
    end
    s.tls_slope_CI = prctile(boot(:, 1), [2.5 97.5]);
    s.tls_offset_CI = prctile(boot(:, 2), [2.5 97.5]);
end

function CI = meanCI(x)
% 95% confidence interval of the mean of x: mean +/- t(0.975, n-1) x SEM
    n = length(x);
    sem = std(x)/sqrt(n);
    CI = mean(x) + [-1 1]*tinv(0.975, n-1)*sem;
end

function fit = olsFit(x, y)
% Ordinary least squares y = b(1) + b(2)*x, 95% CI of b, and t-tests of
% slope = 1 and offset = 0
    n = length(x);
    X = [ones(n, 1) x];
    fit.b = X \ y;
    resid = y - X*fit.b;
    se = sqrt(diag(sum(resid.^2)/(n-2) * inv(X'*X)));
    tcrit = tinv(0.975, n-2);
    fit.CI = [fit.b - tcrit*se, fit.b + tcrit*se];
    fit.p_slope_eq1 = 2*(1 - tcdf(abs((fit.b(2) - 1)/se(2)), n-2));
    fit.p_offset_eq0 = 2*(1 - tcdf(abs(fit.b(1)/se(1)), n-2));
end

function [slope, offset] = tlsFit(x, y)
% Total least squares: the line along the first principal axis of (x, y)
    [V, D] = eig(cov([x y]));
    [~, iMax] = max(diag(D));
    slope = V(2, iMax)/V(1, iMax);
    offset = mean(y) - slope*mean(x);
end

function plotTurnCounts(data, s)
% Counts, rates and counts vs duration (see the script header)
    tc = data.turnCount;
    ok = ~isnan(tc.nHand) & ~isnan(tc.nNeural) & tc.duration > 0;
    fig_fullscreen;

    % Counts: integers, so identical pairs are shown as one dot whose area
    % is proportional to the number of trials
    subplot(1, 3, 1)
    [pairs, ~, ic] = unique([tc.nHand(ok) tc.nNeural(ok)], 'rows');
    nPerPair = accumarray(ic, 1);
    scatter(pairs(:, 1), pairs(:, 2), 15*nPerPair, 'k', 'filled', 'MarkerFaceAlpha', 0.5)
    hold on
    lim = [0 max([pairs(:); 1])+1];
    plot(lim, s.ols_offset + s.ols_slope*lim, 'r-', 'LineWidth', 1.5)
    hold on
    plot(lim, s.tls_offset + s.tls_slope*lim, 'b-', 'LineWidth', 1.5)
    hold on
    plot(lim, lim, 'k--')
    axis([lim lim])
    axis square
    xlabel('# hand turns')
    ylabel('# neural turns')
    legend('Trials', 'OLS', 'TLS', 'Identity', 'Location', 'northwest')
    title({sprintf('r = %.2f (p = %.2g)', s.r_counts, s.p_counts), ...
        sprintf('partial r | duration = %.2f (p = %.2g)', s.r_partial, s.p_partial), ...
        sprintf('OLS: slope %.2f [%.2f %.2f]', s.ols_slope, s.ols_slope_CI), ...
        sprintf('        offset %.1f [%.1f %.1f]', s.ols_offset, s.ols_offset_CI), ...
        sprintf('TLS: slope %.2f [%.2f %.2f]', s.tls_slope, s.tls_slope_CI), ...
        sprintf('        offset %.1f [%.1f %.1f]', s.tls_offset, s.tls_offset_CI)})
    fixTicks

    % Rates: hand vs neural, paired by trial
    subplot(1, 3, 2)
    rateHand = tc.rateHand(ok);
    rateNeural = tc.rateNeural(ok);
    plot([1 2], [rateHand rateNeural]', '-', 'Color', [0.7 0.7 0.7 0.3]) % one line per trial
    hold on
    plotViolin(1, rateHand, [0 0 1])
    plotViolin(2, rateNeural, [0 0 0])
    xlim([0.4 2.6])
    xticks([1 2])
    xticklabels({'Hand', 'Neural'})
    ylabel('Turns / s')
    axis square
    title({'Turns/s, mean [95% CI]', ...
        sprintf('Hand: %.2f [%.2f %.2f]', s.meanRateHand, s.rateHand_CI), ...
        sprintf('Neural: %.2f [%.2f %.2f]', s.meanRateNeural, s.rateNeural_CI), ...
        sprintf('Neural - hand: %.2f [%.2f %.2f], p = %.2g', s.meanRateDiff, s.rateDiff_CI, s.p_rates)})
    fixTicks

    % Confound: counts vs duration
    subplot(1, 3, 3)
    scatter(tc.duration(ok), tc.nHand(ok), 15, 'b', 'filled', 'MarkerFaceAlpha', 0.5)
    hold on
    scatter(tc.duration(ok), tc.nNeural(ok), 15, 'k', 'filled', 'MarkerFaceAlpha', 0.5)
    axis square
    xlabel('Duration of the period (s)')
    ylabel('# turns')
    legend('Hand', 'Neural', 'Location', 'northwest')
    title('Longer periods have more turns')
    fixTicks

    figTitle = ['Turns per trial (' tc.period ' period, ' num2str(s.nTrial) ' trials)'];
    if tc.excludeFirstNeuralTurn
        figTitle = sprintf(['%s - first neural turn not counted (lag to movement onset: median %+.0f ms, ' ...
            'IQR %+.0f to %+.0f ms)'], figTitle, 1e3*s.medianFirstTurnLag, 1e3*s.firstTurnLag_IQR);
    end
    subtitle(figTitle);
    annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle', 'none');
    saveFigure(gcf, data, ['turnCounts_' tc.period])
end
