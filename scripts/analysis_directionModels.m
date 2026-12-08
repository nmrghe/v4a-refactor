%% ANALYSIS_DIRECTIONMODELS - does the decoded neural direction follow the
% hand direction continuously (at some lag), or is it updated discretely,
% at the neural turns, to the direction of the next submovement?
%
% Loads data/<session>/<session>_gpfa.mat and compares two models of the
% decoded neural direction data.neural_dir during the movement (movement
% onset -> last target reached), see getDirectionModels:
% - CONTINUOUS: neural_dir(t) = hand direction at t + lag (best lag)
% - DISCRETE  : neural_dir is constant between neural turns, equal to the
%               straight-line direction of the submovement that starts at
%               the synchronized hand turn (movement onset for the first
%               neural turn) and ends at the next hand turn
% Tests:
% 1) Overall fit: mean angular error of each model per trial, on the same
%    neural bins, compared across trials (paired, Wilcoxon signed-rank).
% 2) Rotation within the intervals between consecutive neural turns: change
%    of neural_dir (last third vs first third of the interval) against the
%    change of the lagged hand direction over the same bins. CONTINUOUS
%    predicts a slope of 1 (the neural direction rotates with the hand,
%    e.g. along curved submovements), DISCRETE a slope of 0 (it stays
%    constant between turns). Slope by least squares, 95% CI by bootstrap
%    over the intervals.
% Note: the continuous model gets its best lag, i.e. one fitted parameter.
%
% Figure (one per session, figs/<session>/neural/decoding/directionModels.pdf
% if savefig): example trial, error vs lag, per-trial errors, interval
% rotations. A table of all sessions is printed at the end.
% (Checked on synthetic data generated under each model: the continuous
% data give a lower continuous error and a slope near 1, the discrete data
% a lower discrete error and a slope near 0.)

ccc;
cfg = v4a_config();

%% Parameters
sessions = cfg.sessions; % default list, see utils/v4a_config.m
savefig = 0;
lags = 0:0.02:0.6;       % s, candidate lags of the continuous model
maxLag = 0.2;            % s, max distance between a neural turn and its synchronized hand turn
minIntervalBins = 6;     % shortest interval between neural turns used for the rotations (bins)
nBoot = 1000;            % bootstrap resamples of the intervals (slope CI)
rng('default');

%% Run every session
stats = table();
for iSession = 1:length(sessions)
    session = sessions{iSession};
    data = loadSession(session, 'gpfa');
    data = initFigureOutput(data, session, 'neural/decoding', savefig);

    data = getDirectionModels(data, 'Lags', lags, 'MaxLag', maxLag, 'MinIntervalBins', minIntervalBins);
    s = modelStats(data.dirModels, nBoot);
    plotDirectionModels(data, s)

    s.session = string(session);
    stats = [stats; struct2table(s)];
end

stats = movevars(stats, 'session', 'Before', 1);
disp(stats)
disp('Done.')

%% Local functions

function s = modelStats(dm, nBoot)
% Model comparison and within-interval rotation slope
    ok = ~isnan(dm.errCont) & ~isnan(dm.errDisc);
    s.nTrial = sum(ok);
    s.coverage = dm.coverage;
    s.bestLag = dm.bestLag;
    s.errCont = mean(dm.errCont(ok));
    s.errDisc = mean(dm.errDisc(ok));
    s.fracTrialsDiscBetter = mean(dm.errDisc(ok) < dm.errCont(ok));
    s.p_err = signrank(dm.errCont(ok), dm.errDisc(ok));

    iv = dm.intervals;
    s.nInterval = length(iv.trial);
    s.slope = olsSlope(iv.handChange, iv.neuralChange);
    boot = nan(nBoot, 1);
    for iBoot = 1:nBoot
        k = randi(s.nInterval, s.nInterval, 1);
        boot(iBoot) = olsSlope(iv.handChange(k), iv.neuralChange(k));
    end
    s.slope_CI = prctile(boot, [2.5 97.5]);
end

function b = olsSlope(x, y)
% Least-squares slope of y on x (with intercept)
    coef = [ones(size(x)) x] \ y;
    b = coef(2);
end

function plotDirectionModels(data, s)
% Example trial, error vs lag, per-trial errors, interval rotations
    dm = data.dirModels;
    fig_fullscreen;

    % 1) Example trial: the one with the most intervals
    subplot(2, 2, 1)
    [~, iTrial] = max(accumarray(dm.intervals.trial, 1, [data.nTrial 1]));
    ok = ~isnan(dm.predDisc(iTrial, :));
    t = data.neural_t(:)';
    plot(t(ok), data.neural_dir(ok, iTrial), 'k.', 'MarkerSize', 8)
    hold on
    plotWrapped(t, dm.predCont(iTrial, :), 'b-')
    plotWrapped(t, dm.predDisc(iTrial, :), 'r-')
    for tTurn = t(data.neural_turnId_singleTrial(iTrial, :) & ok)
        xline(tTurn, 'k:');
        hold on
    end
    ylim([0 360]); yticks(0:90:360)
    xlim([min(t(ok)) max(t(ok))])
    xlabel('Time (s)')
    ylabel('Direction (deg)')
    legend('neural dir', sprintf('continuous (hand dir at t + %.2f s)', dm.bestLag), ...
        'discrete (next submovement)', 'Location', 'eastoutside')
    title(sprintf('Trial %d (dotted: neural turns)', iTrial))
    fixTicks

    % 2) Error of the continuous model vs lag, and of the discrete model
    subplot(2, 2, 2)
    plot(dm.lags, dm.errCont_lag, 'b.-', 'MarkerSize', 12)
    hold on
    yline(s.errDisc, 'r-', 'LineWidth', 2);
    xline(dm.bestLag, 'b--');
    xlabel('Lag of the hand direction (s)')
    ylabel('Mean angular error (deg)')
    legend('continuous', 'discrete', 'Location', 'best')
    title(sprintf('Best lag %.2f s (%.0f%% of the movement bins evaluated)', dm.bestLag, 100*dm.coverage))
    fixTicks

    % 3) Per-trial errors
    subplot(2, 2, 3)
    scatter(dm.errCont, dm.errDisc, 20, 'k', 'filled', 'MarkerFaceAlpha', 0.5)
    hold on
    lim = [0 max([dm.errCont; dm.errDisc; 1])*1.05];
    plot(lim, lim, 'k--')
    axis([lim lim])
    axis square
    xlabel('Error, continuous model (deg)')
    ylabel('Error, discrete model (deg)')
    title({sprintf('Mean: continuous %.1f, discrete %.1f deg (p = %.2g)', s.errCont, s.errDisc, s.p_err), ...
        sprintf('Discrete better in %.0f%% of trials (below the diagonal)', 100*s.fracTrialsDiscBetter)})
    fixTicks

    % 4) Rotation within the intervals between neural turns
    subplot(2, 2, 4)
    iv = dm.intervals;
    scatter(iv.handChange, iv.neuralChange, 15, 'k', 'filled', 'MarkerFaceAlpha', 0.4)
    hold on
    plot([-180 180], [-180 180], 'b--', 'LineWidth', 1.5)   % continuous: slope 1
    plot([-180 180], [0 0], 'r--', 'LineWidth', 1.5)        % discrete: slope 0
    coef = [ones(size(iv.handChange)) iv.handChange] \ iv.neuralChange;
    plot([-180 180], coef(1) + coef(2)*[-180 180], 'k-', 'LineWidth', 2)
    axis([-180 180 -180 180])
    axis square
    xticks(-180:90:180); yticks(-180:90:180)
    xlabel('Rotation of the lagged hand direction (deg)')
    ylabel('Rotation of the neural direction (deg)')
    legend('intervals', 'continuous (slope 1)', 'discrete (slope 0)', 'fit', 'Location', 'eastoutside')
    title({sprintf('Within intervals between neural turns (n = %d)', s.nInterval), ...
        sprintf('slope %.2f [%.2f %.2f]', s.slope, s.slope_CI)})
    fixTicks

    subtitle('Decoded neural direction: continuous tracking or discrete updates at neural turns?');
    annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle', 'none');
    saveFigure(gcf, data, 'directionModels')
end

function plotWrapped(t, dirs, lineSpec)
% Plot a direction time course (deg), breaking the line where it wraps around 0/360
    dirs = dirs(:)';
    jumps = [false abs(diff(dirs)) > 180];
    dirs(jumps) = nan;
    plot(t, dirs, lineSpec, 'LineWidth', 1.5)
    hold on
end
