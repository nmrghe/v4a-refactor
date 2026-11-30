%% ANALYSIS_TURNCOUNTS - do trials with more hand turns also have more
% neural turns?
%
% Turns are the minima of hand speed / neural speed (see getNeuralTurns).
% Loads data/<session>/<session>_gpfa.mat, counts the hand and neural
% turns of every trial within a period (getTurnCounts) and correlates the
% counts across trials.
%
% Longer trials have more turns of both kinds, which alone creates a
% positive correlation. The script therefore also reports:
% - the partial correlation of the counts controlling for the duration
% - the correlation of the turn rates (turns per second)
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
% - middle : turn rates
% - right  : # turns vs duration of the period, hand (blue) and neural (black)
% The statistics of all sessions are printed as a table at the end.

ccc;
cfg = v4a_config();

%% Parameters
sessions = cfg.sessions; % default list, see utils/v4a_config.m
savefig = 0;
period = 'movement';     % 'movement' (target 2 onset -> last target reached) or 'trial'
nBoot = 1000;            % bootstrap resamples for the TLS confidence intervals
rng('default');          % reproducible bootstrap

%% Run every session
stats = table();
for iSession = 1:length(sessions)
    session = sessions{iSession};
    data = loadSession(session, 'gpfa');
    data = initFigureOutput(data, session, 'neural/turns', savefig);

    data = getTurnCounts(data, period);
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
    [s.r_counts, s.p_counts] = corr(nHand, nNeural, 'Type', 'Pearson');
    [s.rho_counts, s.p_rho_counts] = corr(nHand, nNeural, 'Type', 'Spearman');
    [s.r_partial, s.p_partial] = partialcorr(nHand, nNeural, tc.duration(ok));
    [s.r_rates, s.p_rates] = corr(tc.rateHand(ok), tc.rateNeural(ok), 'Type', 'Pearson');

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
    figure;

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
    title(sprintf(['r = %.2f (p = %.2g), partial r | duration = %.2f (p = %.2g)\n' ...
        'OLS: slope %.2f [%.2f %.2f], offset %.1f [%.1f %.1f]\n' ...
        'TLS: slope %.2f [%.2f %.2f], offset %.1f [%.1f %.1f]'], ...
        s.r_counts, s.p_counts, s.r_partial, s.p_partial, ...
        s.ols_slope, s.ols_slope_CI, s.ols_offset, s.ols_offset_CI, ...
        s.tls_slope, s.tls_slope_CI, s.tls_offset, s.tls_offset_CI), 'FontSize', 8)
    fixTicks

    % Rates
    subplot(1, 3, 2)
    scatter(tc.rateHand(ok), tc.rateNeural(ok), 15, 'k', 'filled', 'MarkerFaceAlpha', 0.5)
    hold on
    plotFit(tc.rateHand(ok), tc.rateNeural(ok))
    axis square
    xlabel('Hand turns / s')
    ylabel('Neural turns / s')
    title(sprintf('r = %.2f (p = %.2g)', s.r_rates, s.p_rates))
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
    fixTicks

    subtitle(['Turns per trial (' tc.period ' period, ' num2str(s.nTrial) ' trials)']);
    annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle', 'none');
    saveFigure(gcf, data, ['turnCounts_' tc.period])
end

function plotFit(x, y)
% Least-squares line over the range of x
    b = polyfit(x, y, 1);
    xx = [min(x) max(x)];
    plot(xx, polyval(b, xx), 'r-', 'LineWidth', 1.5)
    hold on
end
