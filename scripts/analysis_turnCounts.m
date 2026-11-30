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
% Figure (one per session, saved in figs/<session>/neural/turns/
% turnCounts_<period>.pdf if savefig):
% - left   : # neural turns vs # hand turns (dot area = # trials),
%            least-squares line (red) and identity line (dashed)
% - middle : turn rates
% - right  : # turns vs duration of the period, hand (blue) and neural (black)
% The statistics of all sessions are printed as a table at the end.

ccc;
cfg = v4a_config();

%% Parameters
sessions = cfg.sessions; % default list, see utils/v4a_config.m
savefig = 0;
period = 'movement';     % 'movement' (target 2 onset -> last target reached) or 'trial'

%% Run every session
stats = table();
for iSession = 1:length(sessions)
    session = sessions{iSession};
    data = loadSession(session, 'gpfa');
    data = initFigureOutput(data, session, 'neural/turns', savefig);

    data = getTurnCounts(data, period);
    s = turnCountStats(data.turnCount);
    s.session = string(session);
    stats = [stats; struct2table(s)];

    plotTurnCounts(data, s)
end

stats = movevars(stats, 'session', 'Before', 1);
disp(stats)
disp('Done.')

%% Local functions

function s = turnCountStats(tc)
% Correlations across trials (trials with a NaN count are excluded)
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
    plotFit(tc.nHand(ok), tc.nNeural(ok))
    lim = [0 max([pairs(:); 1])+1];
    plot(lim, lim, 'k--')
    axis([lim lim])
    axis square
    xlabel('# hand turns')
    ylabel('# neural turns')
    title(sprintf('r = %.2f (p = %.2g)\npartial r | duration = %.2f (p = %.2g)', ...
        s.r_counts, s.p_counts, s.r_partial, s.p_partial))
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
