%% ANALYSIS_NEURALTURNSMANIFOLD - where do neural turns occur relative to
% the IC manifold, and does the direction decoded at a neural turn predict
% the next hand movement?
%
% Loads data/<session>/<session>_gpfa.mat and, for every neural turn of the
% movement period (getTurnSegments):
% 1) Position relative to the manifold: neural state at the turn vs all
%    neural states of the period (radius ratio: 1 = on the manifold,
%    < 1 inside, > 1 outside; and distance to the closest manifold point).
% 2) Prediction of the hand direction: the decoded direction at the neural
%    turn is compared with the direction of the hand displacement between
%    the synchronized hand turn (closest hand turn within +/- maxLag) and
%    the next hand turn. Null: decoded directions paired with the hand
%    segments of other neural turns (random permutations).
%    NB: this null keeps the overall distribution of directions but breaks
%    the trial structure; part of any prediction may come from both
%    directions being related to the target directions of the trial.
%
% One figure per session (figs/<session>/neural/turns/neuralTurns.pdf if savefig):
% - top row    : turn states on the manifold (with a direction color wheel),
%                radius ratio and distance to the manifold, turns vs all states
% - bottom row : decoded vs hand segment direction, prediction error vs
%                null, error vs neural-hand turn lag
% The statistics of all sessions are printed as a table at the end.

ccc;
cfg = v4a_config();

%% Parameters
sessions = cfg.sessions; % default list, see utils/v4a_config.m
savefig = 0;
period = 'movement';     % neural turns taken from target 2 onset to the last target reached
maxLag = 0.2;            % s, max lag between a neural turn and its synchronized hand turn
nShuffle = 1000;         % permutations for the null distribution
rng('default');          % reproducible permutations

%% Run every session
stats = table();
for iSession = 1:length(sessions)
    session = sessions{iSession};
    data = loadSession(session, 'gpfa');
    data = initFigureOutput(data, session, 'neural/turns', savefig);

    data = getTurnSegments(data, maxLag, period);
    s = turnStats(data.turnSeg, nShuffle);
    plotNeuralTurns(data, s)

    s = rmfield(s, {'err', 'err_null'});
    s.session = string(session);
    stats = [stats; struct2table(s)];
end

stats = movevars(stats, 'session', 'Before', 1);
disp(stats)
disp('Done.')

%% Local functions

function s = turnStats(ts, nShuffle)
% Statistics of the position of the turns and of the direction prediction
    % Position relative to the manifold: turns vs all states of the period
    s.nTurn = length(ts.trial);
    s.median_ratio_turns = median(ts.radius_ratio);
    s.median_ratio_all = median(ts.all.radius_ratio);
    s.p_ratio = ranksum(ts.radius_ratio, ts.all.radius_ratio);
    s.median_dist_turns = median(ts.dist_manifold);
    s.median_dist_all = median(ts.all.dist_manifold);
    s.p_dist = ranksum(ts.dist_manifold, ts.all.dist_manifold);

    % Prediction of the hand segment direction
    ok = ~isnan(ts.hand_dir);
    decoded = deg2rad(ts.decoded_dir(ok));
    hand = deg2rad(ts.hand_dir(ok));
    s.nSegment = sum(ok);
    s.fracSynched = mean(~isnan(ts.t_hand));
    s.err = abs(rad2deg(angle(exp(1i*(decoded - hand))))); % 0-180 deg
    s.mean_err = mean(s.err);
    s.circ_corr = circ_corrcc(decoded, hand);
    s.err_null = nan(nShuffle, 1);
    for iShuffle = 1:nShuffle
        perm = randperm(length(hand));
        s.err_null(iShuffle) = mean(abs(rad2deg(angle(exp(1i*(decoded - hand(perm)))))));
    end
    s.mean_err_null = mean(s.err_null);
    s.p_err = (1 + sum(s.err_null <= s.mean_err))/(1 + nShuffle); % one-sided permutation test
end

function plotNeuralTurns(data, s)
% One figure, 2 x 3 panels: position of the turns relative to the manifold
% (top row) and prediction of the hand direction (bottom row)
    fig_fullscreen;
    plotTurnsOnManifold(data, s)
    plotHandDirPrediction(data, s)
    subtitle(sprintf('%d neural turns (%s period), %d hand segments (%.0f%% of turns synched within %d ms)', ...
        s.nTurn, data.turnSeg.period, s.nSegment, 100*s.fracSynched, round(1e3*data.turnSeg.maxLag)));
    annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle', 'none');
    saveFigure(gcf, data, 'neuralTurns')
end

function plotTurnsOnManifold(data, s)
% Top row: turn states on the manifold, and their radius ratio / distance
% to the manifold compared with all the neural states of the period
    ts = data.turnSeg;

    subplot(2, 3, 1)
    scatter(ts.all.state(:, 1), ts.all.state(:, 2), 2, [0.7 0.7 0.7], 'filled')
    hold on
    scatter(ts.state(:, 1), ts.state(:, 2), 10, data.cmap2(ts.decoded_dir+1, :), 'filled')
    hold on
    plot(data.manifold([1:end 1], 1), data.manifold([1:end 1], 2), 'k-', 'LineWidth', 1.5)
    axis equal
    xlabel('PC 1')
    ylabel('PC 2')
    title('Neural turns (colored by decoded direction)')
    fixTicks
    plotColorWheel(gca, data.cmap2); % which color is which direction

    subplot(2, 3, 2)
    edges = 0:0.1:max([2; ts.radius_ratio; ts.all.radius_ratio]);
    histogram(ts.all.radius_ratio, edges, 'Normalization', 'probability', 'FaceColor', [0.7 0.7 0.7])
    hold on
    histogram(ts.radius_ratio, edges, 'Normalization', 'probability', 'FaceColor', 'k', 'FaceAlpha', 0.5)
    hold on
    xline(1, 'r--', 'LineWidth', 1.5)
    xlabel('Radius ratio (1 = on the manifold)')
    ylabel('Proportion')
    legend('All states', 'Neural turns')
    title(sprintf('Median: turns %.2f vs all %.2f (p = %.2g)', s.median_ratio_turns, s.median_ratio_all, s.p_ratio))
    fixTicks

    subplot(2, 3, 3)
    edges = linspace(0, max([ts.dist_manifold; ts.all.dist_manifold]), 30);
    histogram(ts.all.dist_manifold, edges, 'Normalization', 'probability', 'FaceColor', [0.7 0.7 0.7])
    hold on
    histogram(ts.dist_manifold, edges, 'Normalization', 'probability', 'FaceColor', 'k', 'FaceAlpha', 0.5)
    xlabel('Distance to the manifold (a.u.)')
    ylabel('Proportion')
    title(sprintf('Median: turns %.2f vs all %.2f (p = %.2g)', s.median_dist_turns, s.median_dist_all, s.p_dist))
    fixTicks
end

function plotHandDirPrediction(data, s)
% Bottom row: decoded direction at the neural turn vs direction of the
% following hand segment, prediction error vs null, and error vs lag
% between the turns
    ts = data.turnSeg;
    ok = ~isnan(ts.hand_dir);

    subplot(2, 3, 4)
    scatter(ts.hand_dir(ok), ts.decoded_dir(ok), 10, 'k', 'filled', 'MarkerFaceAlpha', 0.5)
    hold on
    plot([0 360], [0 360], 'r--')
    axis([0 360 0 360])
    axis square
    xticks(0:90:360); yticks(0:90:360);
    xlabel('Hand segment direction (deg)')
    ylabel('Decoded direction at neural turn (deg)')
    title(sprintf('circ. corr = %.2f', s.circ_corr))
    fixTicks

    subplot(2, 3, 5)
    histogram(s.err_null, 'Normalization', 'probability', 'FaceColor', [0.7 0.7 0.7])
    hold on
    xline(s.mean_err, 'r-', 'LineWidth', 2)
    xl = [min([s.err_null; s.mean_err]) max([s.err_null; s.mean_err])];
    xlim(xl + [-0.1 0.1]*max(diff(xl), 1)) % make sure the data line is visible
    xlabel('Mean prediction error (deg)')
    ylabel('Proportion of permutations')
    legend('Null (permuted)', 'Data')
    title(sprintf('Mean error: data %.1f vs null %.1f deg (p = %.3g)', s.mean_err, s.mean_err_null, s.p_err))
    fixTicks

    subplot(2, 3, 6)
    scatter(ts.lag(ok)*1e3, s.err, 10, 'k', 'filled', 'MarkerFaceAlpha', 0.5)
    hold on
    xline(0, 'k--')
    xlabel('Hand turn - neural turn (ms)')
    ylabel('Prediction error (deg)')
    ylim([0 180])
    yticks(0:45:180)
    title('Error vs lag between the turns')
    fixTicks
end
