%% ANALYSIS_NEURALSEGMENTGEOMETRY - is the 2D neural trajectory between two
% neural turns a (linearly transformed) copy of the next hand submovement
% (SELF-SIMILAR, continuous representation), or a straight jump from one
% state to the next whatever the shape of the submovement (DISCRETE,
% "pointy" trajectory)? Decoder-free: uses the 2D states
% data.proj2D_singletrial_state directly, not data.neural_dir.
%
% Loads data/<session>/<session>_gpfa.mat. See getSegmentGeometry:
% - anchors = pairs of a neural turn and a hand turn within +/- syncWin
%   (one to one), in the movement period (target 2 onset -> last target
%   reached); unpaired turns are ignored
% - neural segment m = neural trajectory from anchor m to anchor m+1, hand
%   segment m = hand path from anchor m to anchor m+1
% - neural segment m (neural turn N-1 -> N) is compared with hand segment
%   m+1 (hand turn N -> N+1, the submovement that follows), shift = +1;
%   other shifts (0 = concurrent hand segment, ...) are controls
% Measures of every segment: straightness (chord / path length), rotation
% within the segment (heading over the last quarter of the path minus over
% the first quarter) and corner at the start anchor (change of chord
% direction from the previous segment).
% Predictions at shift +1:
% - SELF-SIMILAR: neural straightness and |rotation| correlate with the
%   hand ones (curved submovement <-> curved neural segment)
% - DISCRETE: no correlation, neural segments straight (straightness ~ 1)
% - both: neural corners correlate with hand corners (successive neural
%   states encode successive directions) -> sanity check, not a test
% Absolute rotations and corners are compared because the hand -> neural
% mapping may mirror left and right. Spearman correlations; null = hand
% segments randomly re-paired with the neural segments (nPerm times),
% one-sided p (positive correlation).
%
% Figure (one per session, figs/<session>/neural/turns/segmentGeometry.pdf
% if savefig): example trial (neural and hand segments, matched colors),
% the three measures neural vs hand at shift +1, correlation vs shift,
% straightness distributions, anchor lags. A table of all sessions is
% printed at the end.
% (Checked on synthetic data: neural trajectories built as straight jumps
% give rho ~ 0 for straightness and rotation, built as copies of the next
% submovement give rho ~ 0.85-0.95 at shift +1 only; corners rho ~ 1 in both.)

%
% PART 2 (plots.turnHandDir) - which direction of the hand path does the
% direction decoded at a neural turn (data.neural_dir) point to? See
% getNeuralTurnHandDir. Turns: all neural turns of the movement period, or
% only those synchronized with a hand turn within +/- syncWin
% (turnSet = 'all' or 'synced'). Hypotheses, at neural turn k (hand
% position P(k)):
% - H1 start-to-end : from P(k) to the hand position at the next neural turn
% - H2 initial      : average hand direction over the 3 neural bins (60 ms)
%                     following the turn
% - H3 center       : toward the center of a circle fitted to the two hand
%                     segments joined at turn k (turn k-1 -> k -> k+1)
% - H4 tangent      : tangent of that circle at P(k), along the travel
% All four are compared on the same turns (all four defined), restricted to
% curved paths (straightness of the two joined segments <= maxStraightness,
% where H3 and H4 are defined). For each hypothesis:
% - circular correlation (Fisher & Lee) between decoded and hand
%   directions, with a null from randomly re-pairing them (nPerm times)
% - mean absolute angular error, relative to chance (mean error when the
%   decoded directions are randomly re-paired, ~90 deg)
% Pairwise comparison of the hypotheses: Wilcoxon signed-rank test on the
% absolute errors of the same turns. The correlations are also shown as a
% function of a delay of the hand relative to the neural turns (handLags).
% Main panel: decoded - tangent (H4) direction, mirrored so that the center
% of the circle is at +90: H4 -> 0, H3 -> +90, H1 and H2 -> in between.
% Figure: figs/<session>/neural/turns/neuralTurnHandDir.pdf (if savefig);
% a table of all sessions is printed at the end.
% (Checked on synthetic data generated under each hypothesis: the true
% hypothesis has the smallest error and the largest correlation.)

ccc;
cfg = v4a_config();

%% Parameters
sessions = cfg.sessions; % default list, see utils/v4a_config.m
savefig = 0;
syncWin = 0.06;          % s, max |neural turn - hand turn| of an anchor
shifts = -1:2;           % hand segment index - neural segment index (+1 = next submovement)
minSegBins = 5;          % shortest segment (neural bins, 20 ms each)
nPerm = 1000;            % random re-pairings for the null
plots.segmentGeometry = true; % part 1: shape of neural vs hand segments between synchronized turns
plots.turnHandDir = true;     % part 2: direction decoded at neural turns vs hand directions H1-H4
turnSet = 'synced';         % (part 2) 'all' neural turns, or only those 'synced' with a hand turn within +/- syncWin
handLag = 0;             % s, (part 2) delay of the hand relative to the neural turns
handLags = 0:0.02:0.3;   % s, (part 2) delays shown in the correlation-vs-delay panel
initBins = 3;            % (part 2) H2: number of 20-ms bins after the turn
minDist = 0.2;           % cm, (part 2) smallest hand displacement for H1, H3, H4
minDistInit = 0.05;      % cm, (part 2) smallest hand displacement over the initBins bins for H2
maxStraightness = 0.98;  % (part 2) curved paths only: chord / path length of the two joined segments <= this
rng('default');

%% Run every session
stats = table();
statsDir = table();
for iSession = 1:length(sessions)
    session = sessions{iSession};
    data = loadSession(session, 'gpfa');
    data = initFigureOutput(data, session, 'neural/turns', savefig);

    if plots.segmentGeometry
        data = getSegmentGeometry(data, 'SyncWin', syncWin, 'Shifts', shifts, 'MinSegBins', minSegBins);
        s = segmentStats(data.segGeom, nPerm);
        plotSegmentGeometry(data, s)
        row = s.summary;
        row.session = string(session);
        stats = [stats; struct2table(row)];
    end

    if plots.turnHandDir
        opts = {'Turns', turnSet, 'SyncWin', syncWin, 'InitBins', initBins, 'MinDist', minDist, 'MinDistInit', minDistInit};
        % correlations as a function of the hand delay
        lagCurve = nan(length(handLags), 4); % H1-H4
        for iLag = 1:length(handLags)
            d = getNeuralTurnHandDir(data, opts{:}, 'HandLag', handLags(iLag));
            [ok, hand] = selectTurns(d.turnHandDir, maxStraightness);
            for iH = 1:4
                lagCurve(iLag, iH) = circCorrDeg(d.turnHandDir.neuralDir(ok), hand{iH}(ok));
            end
        end
        data = getNeuralTurnHandDir(data, opts{:}, 'HandLag', handLag);
        sd = turnHandDirStats(data.turnHandDir, maxStraightness, nPerm);
        sd.lags = handLags;
        sd.lagCurve = lagCurve;
        plotTurnHandDir(data, sd)
        row = sd.summary;
        row.session = string(session);
        statsDir = [statsDir; struct2table(row)];
    end
end

if plots.segmentGeometry
    disp('Part 1: segment geometry')
    disp(movevars(stats, 'session', 'Before', 1))
end
if plots.turnHandDir
    disp('Part 2: direction decoded at neural turns vs hand directions H1-H4')
    disp(movevars(statsDir, 'session', 'Before', 1))
end
disp('Done.')

%% Local functions

function s = segmentStats(g, nPerm)
% Spearman correlations neural vs hand for every shift, with permutation nulls
    sg = g.seg;
    measures = {'straight', 'absRot', 'absCorner'};
    nShift = length(g.shifts);
    for iM = 1:length(measures)
        s.rho.(measures{iM}) = nan(1, nShift);
        s.p.(measures{iM}) = nan(1, nShift);
        s.null.(measures{iM}) = nan(2, nShift); % 2.5 and 97.5 percentiles
    end
    s.n = zeros(1, nShift);
    for iShift = 1:nShift
        pr = g.pairs{iShift};
        s.n(iShift) = size(pr, 1);
        for iM = 1:length(measures)
            [xN, xH] = measurePair(sg, pr, measures{iM});
            if length(xN) < 5
                continue
            end
            s.rho.(measures{iM})(iShift) = corr(xN, xH, 'type', 'Spearman');
            null = nan(nPerm, 1);
            for iPerm = 1:nPerm
                null(iPerm) = corr(xN, xH(randperm(length(xH))), 'type', 'Spearman');
            end
            s.p.(measures{iM})(iShift) = (1 + sum(null >= s.rho.(measures{iM})(iShift)))/(nPerm + 1);
            s.null.(measures{iM})(:, iShift) = prctile(null, [2.5 97.5]);
        end
    end

    % summary at shift +1 (one table row per session)
    i1 = find(g.shifts == 1, 1);
    s.iMain = i1;
    sm.nAnchor = length(g.anchors.trial);
    sm.fracNeuralTurnsAnchored = sm.nAnchor/sum(g.nTurnsNeural(~isnan(g.nTurnsNeural)));
    sm.fracHandTurnsAnchored = sm.nAnchor/sum(g.nTurnsHand(~isnan(g.nTurnsHand)));
    sm.nSeg = length(sg.trial);
    sm.medianStraight_neural = median(sg.neural_straight);
    sm.medianStraight_hand = median(sg.hand_straight);
    if ~isempty(i1)
        sm.nPair = s.n(i1);
        for iM = 1:length(measures)
            sm.(['rho_' measures{iM}]) = s.rho.(measures{iM})(i1);
            sm.(['p_' measures{iM}]) = s.p.(measures{iM})(i1);
        end
    end
    s.summary = sm;
end

function [xN, xH] = measurePair(sg, pr, measure)
% Values of a measure for the neural (xN) and hand (xH) segments of the pairs pr
    switch measure
        case 'straight'
            xN = sg.neural_straight(pr(:, 1));  xH = sg.hand_straight(pr(:, 2));
        case 'absRot'
            xN = abs(sg.neural_rot(pr(:, 1)));  xH = abs(sg.hand_rot(pr(:, 2)));
        case 'absCorner'
            xN = abs(sg.neural_cornerIn(pr(:, 1)));  xH = abs(sg.hand_cornerIn(pr(:, 2)));
    end
    ok = ~isnan(xN) & ~isnan(xH);
    xN = xN(ok);
    xH = xH(ok);
end

function plotSegmentGeometry(data, s)
% Example trial, measures at shift +1, correlation vs shift, distributions
    g = data.segGeom;
    sg = g.seg;
    fig_fullscreen;
    if isempty(s.iMain)
        warning('Shift +1 not in shifts: nothing to plot.')
        return
    end
    pr = g.pairs{s.iMain};

    % 1-2) Example trial: the one with the most pairs; neural segment m and
    % hand segment m+1 in the same color
    if ~isempty(pr)
        [~, iTrial] = max(accumarray(sg.trial(pr(:, 1)), 1, [data.nTrial 1]));
        prT = pr(sg.trial(pr(:, 1)) == iTrial, :);
        colors = lines(size(prT, 1));
        states = data.proj2D_singletrial_state(:, :, iTrial);
        t = data.neural_t(:)';
        handX = interp1(data.behav_t(:), data.hand_x(iTrial, :)', t);
        handY = interp1(data.behav_t(:), data.hand_y(iTrial, :)', t);
        inPeriod = t >= data.targon_t(iTrial, 2) & t <= data.targreached_t(iTrial, data.nReach+1);
        anc = g.anchors.trial == iTrial;

        subplot(2, 4, 1)
        plot(states(inPeriod, 1), states(inPeriod, 2), '-', 'Color', [0.75 0.75 0.75], 'LineWidth', 1)
        hold on
        for j = 1:size(prT, 1)
            b = sg.iNeural1(prT(j, 1)):sg.iNeural2(prT(j, 1));
            plot(states(b, 1), states(b, 2), '-', 'Color', colors(j, :), 'LineWidth', 2.5)
        end
        plot(states(g.anchors.iNeural(anc), 1), states(g.anchors.iNeural(anc), 2), 'ko', 'MarkerFaceColor', 'k')
        axis equal
        xlabel('Neural dim 1'); ylabel('Neural dim 2')
        title({sprintf('Trial %d: neural trajectory', iTrial), 'dots: anchors (synchronized turns)'})
        fixTicks

        subplot(2, 4, 2)
        plot(handX(inPeriod), handY(inPeriod), '-', 'Color', [0.75 0.75 0.75], 'LineWidth', 1)
        hold on
        for j = 1:size(prT, 1)
            b = sg.iHand1(prT(j, 2)):sg.iHand2(prT(j, 2));
            plot(handX(b), handY(b), '-', 'Color', colors(j, :), 'LineWidth', 2.5)
        end
        plot(handX(g.anchors.iHand(anc)), handY(g.anchors.iHand(anc)), 'ko', 'MarkerFaceColor', 'k')
        axis equal
        xlabel('Hand x (cm)'); ylabel('Hand y (cm)')
        title({'Hand path; same color = matched segment', '(neural turn N-1 -> N  vs  hand turn N -> N+1)'})
        fixTicks
    end

    % 3-5) The three measures, neural vs hand, at shift +1
    measures = {'straight', 'absRot', 'absCorner'};
    labels = {'Straightness (chord / path)', '|Rotation within segment| (deg)', '|Corner at start anchor| (deg)'};
    for iM = 1:3
        subplot(2, 4, 2 + iM)
        [xN, xH] = measurePair(sg, pr, measures{iM});
        if isempty(xN)
            continue
        end
        scatter(xH, xN, 15, 'k', 'filled', 'MarkerFaceAlpha', 0.4)
        lim = [min([xH; xN]) max([xH; xN])];
        lim = lim + [-0.03 0.03]*diff(lim);
        hold on
        plot(lim, lim, 'k--')
        axis([lim lim])
        axis square
        xlabel(['Hand: ' labels{iM}])
        ylabel(['Neural: ' labels{iM}])
        ttl = {sprintf('rho = %.2f, p = %.3g (n = %d)', s.rho.(measures{iM})(s.iMain), s.p.(measures{iM})(s.iMain), length(xN))};
        if iM == 3
            ttl{end+1} = '(sanity check: predicted by both models)'; %#ok<AGROW>
        else
            ttl{end+1} = 'self-similar: rho > 0, discrete: rho ~ 0'; %#ok<AGROW>
        end
        title(ttl)
        fixTicks
    end

    % 6) Correlation vs shift
    subplot(2, 4, 6)
    sh = g.shifts;
    null = s.null.straight;
    ok = ~isnan(null(1, :));
    fill([sh(ok) fliplr(sh(ok))], [null(1, ok) fliplr(null(2, ok))], [0.85 0.85 0.85], 'EdgeColor', 'none')
    hold on
    mcolors = [0 0.45 0.74; 0.85 0.33 0.1; 0.47 0.67 0.19];
    for iM = 1:3
        plot(sh, s.rho.(measures{iM}), 'o-', 'Color', mcolors(iM, :), 'MarkerFaceColor', mcolors(iM, :), 'LineWidth', 1.5)
    end
    yline(0, 'k:');
    xticks(sh)
    ylim([-0.5 1])
    xlabel('Shift (hand segment - neural segment)')
    ylabel('Spearman rho, neural vs hand')
    legend('null 95% (shuffled pairs)', 'straightness', '|rotation|', '|corner|', 'Location', 'eastoutside')
    title({'+1 = next submovement, 0 = concurrent', sprintf('n pairs: %s', mat2str(s.n))})
    fixTicks

    % 7) Straightness of all segments
    subplot(2, 4, 7)
    plotViolin(1, sg.neural_straight, [0.2 0.2 0.8])
    plotViolin(2, sg.hand_straight, [0.8 0.2 0.2])
    xlim([0.4 2.6]); xticks([1 2]); xticklabels({'neural', 'hand'})
    ylabel('Straightness (chord / path)')
    title({sprintf('Median: neural %.2f, hand %.2f', median(sg.neural_straight), median(sg.hand_straight)), ...
        'discrete predicts neural ~ 1'})
    fixTicks

    % 8) Anchor lags
    subplot(2, 4, 8)
    histogram(1000*g.anchors.lag, -1000*g.params.SyncWin-10:20:1000*g.params.SyncWin+10, 'FaceColor', [0.5 0.5 0.5])
    xticks(-1000*g.params.SyncWin:20:1000*g.params.SyncWin)
    xlabel('Neural turn - hand turn (ms)')
    ylabel('Anchors')
    title({sprintf('%d anchors: %.0f%% of neural turns, %.0f%% of hand turns', s.summary.nAnchor, ...
        100*s.summary.fracNeuralTurnsAnchored, 100*s.summary.fracHandTurnsAnchored), ...
        sprintf('%d segments', s.summary.nSeg)})
    fixTicks

    subtitle('Neural trajectory between synchronized turns: self-similar to the next submovement, or straight (discrete)?');
    annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle', 'none');
    saveFigure(gcf, data, 'segmentGeometry')
end

% ---------------------------------------------------------------- part 2

function [ok, hand] = selectTurns(th, maxStraightness)
% Turns where the four hypotheses are defined, on curved paths; hand
% directions of the hypotheses H1-H4 {startEnd, initial, center, tangent}
    hand = {th.startEnd, th.initial, th.center, th.tangent};
    ok = ~isnan(th.neuralDir) & th.straightness <= maxStraightness;
    for iH = 1:4
        ok = ok & ~isnan(hand{iH});
    end
end

function s = turnHandDirStats(th, maxStraightness, nPerm)
% Correlation and errors of H1-H4 on the same turns, permutation nulls and
% pairwise comparisons
    [ok, hand] = selectTurns(th, maxStraightness);
    s.ok = ok;
    s.maxStraightness = maxStraightness;
    s.names = {'H1 start-to-end', 'H2 initial', 'H3 center', 'H4 tangent'};
    s.short = {'H1_startEnd', 'H2_initial', 'H3_center', 'H4_tangent'};
    neural = th.neuralDir(ok);
    n = sum(ok);
    s.n = n;
    s.nTurns = length(th.trial);
    for iH = 1:4 % turns where each hypothesis is defined (before the common selection)
        s.nDefined(iH) = sum(~isnan(hand{iH}));
    end
    s.nCurved = sum(th.straightness <= maxStraightness);
    for iH = 1:4
        h = hand{iH}(ok);
        s.rho(iH) = circCorrDeg(neural, h);
        s.err{iH} = angDiff(neural, h);
        [nullRho, nullErr] = deal(nan(nPerm, 1));
        for iPerm = 1:nPerm
            shuffled = neural(randperm(n));
            nullRho(iPerm) = circCorrDeg(shuffled, h);
            nullErr(iPerm) = mean(angDiff(shuffled, h));
        end
        s.p_rho(iH) = (1 + sum(nullRho >= s.rho(iH)))/(nPerm + 1);
        s.chance(iH) = mean(nullErr);
        s.relErr(iH) = mean(s.err{iH})/s.chance(iH);
        s.p_err(iH) = (1 + sum(nullErr <= mean(s.err{iH})))/(nPerm + 1);
    end
    % pairwise comparisons of the errors (same turns)
    s.p_pair = nan(4);
    for i = 1:4
        for j = i+1:4
            s.p_pair(i, j) = signrank(s.err{i}, s.err{j});
            s.p_pair(j, i) = s.p_pair(i, j);
        end
    end
    % decoded - tangent, mirrored so that the center of the circle is at +90
    side = sign(wrapDiff(th.center(ok) - th.tangent(ok)));
    s.relTangent.neural = wrapDiff(neural - th.tangent(ok)).*side;
    s.relTangent.startEnd = wrapDiff(th.startEnd(ok) - th.tangent(ok)).*side;
    s.relTangent.initial = wrapDiff(th.initial(ok) - th.tangent(ok)).*side;

    sm.turnSet = string(th.params.Turns);
    sm.nTurns = s.nTurns;
    sm.nUsed = n;
    sm.nDefined_H1_H4 = s.nDefined;
    sm.nCurved = s.nCurved;
    for iH = 1:4
        sm.(['rho_' s.short{iH}]) = s.rho(iH);
        sm.(['meanErr_' s.short{iH}]) = mean(s.err{iH});
        sm.(['relErr_' s.short{iH}]) = s.relErr(iH);
    end
    [~, best] = min(s.relErr);
    sm.best = string(s.names{best});
    s.summary = sm;
end

function rho = circCorrDeg(a, b)
% Circular correlation of Fisher & Lee (1983) between two sets of
% directions a and b (deg): 1 if b = a + constant, -1 if b = -a + constant
% (mirror), 0 if unrelated. Unlike circ_corrcc (CircStat), it does not
% depend on the mean directions, which are undefined when the directions
% cover the whole circle (as here).
% rho = 4(AB - CD) / sqrt((n^2 - E^2 - F^2)(n^2 - G^2 - H^2)), with
% A = sum(cos a cos b), B = sum(sin a sin b), C = sum(cos a sin b),
% D = sum(sin a cos b), E, F = sum(cos 2a), sum(sin 2a), G, H = same for b.
    a = a(:); b = b(:);
    n = length(a);
    A = sum(cosd(a).*cosd(b)); B = sum(sind(a).*sind(b));
    C = sum(cosd(a).*sind(b)); D = sum(sind(a).*cosd(b));
    denom = sqrt((n^2 - sum(cosd(2*a))^2 - sum(sind(2*a))^2)*(n^2 - sum(cosd(2*b))^2 - sum(sind(2*b))^2));
    rho = 4*(A*B - C*D)/denom;
end

function d = angDiff(a, b)
% Absolute angular difference (deg, 0-180)
    d = abs(mod(a - b + 180, 360) - 180);
end

function d = wrapDiff(d)
% Wrap angle differences (deg) to [-180, 180)
    d = mod(d + 180, 360) - 180;
end

function plotTurnHandDir(data, s)
% Example trial, decoded direction relative to the tangent, errors and
% correlations of H1-H4, correlation vs hand delay, pairwise comparisons
    th = data.turnHandDir;
    fig_fullscreen;
    colors = [0 0.45 0.74; 0.85 0.33 0.1; 0.47 0.67 0.19; 0.49 0.18 0.56]; % H1-H4
    hand = {th.startEnd, th.initial, th.center, th.tangent};
    lag = th.params.HandLag;

    % 1) Example trial: the one with the most turns used
    subplot(2, 3, 1)
    [~, iTrial] = max(accumarray(th.trial(s.ok), 1, [data.nTrial 1]));
    k = find(th.trial == iTrial);
    x0 = data.target_x(1); y0 = data.target_y(1);
    ind = findIndex(th.t(k(1)) + lag, data.behav_t):findIndex(th.t(k(end)) + lag, data.behav_t);
    plot(data.hand_x(iTrial, ind) - x0, data.hand_y(iTrial, ind) - y0, '-', 'Color', [0.7 0.7 0.7], 'LineWidth', 1.5)
    hold on
    L = 1; % cm
    for j = k'
        i1 = findIndex(th.t(j) + lag, data.behav_t);
        P = [data.hand_x(iTrial, i1) - x0, data.hand_y(iTrial, i1) - y0];
        for iH = 1:4
            if ~isnan(hand{iH}(j))
                plot(P(1) + [0 0.7*L*cosd(hand{iH}(j))], P(2) + [0 0.7*L*sind(hand{iH}(j))], '-', ...
                    'Color', colors(iH, :), 'LineWidth', 1)
            end
        end
        color = data.cmap2(th.neuralDir(j)+1, :);
        quiver(P(1), P(2), L*cosd(th.neuralDir(j)), L*sind(th.neuralDir(j)), 0, 'Color', color, 'LineWidth', 2.5, 'MaxHeadSize', 0.8)
        plot(P(1), P(2), 'k.', 'MarkerSize', 12)
    end
    plotTarget(data, 'centered');
    axis equal
    xlabel('Hand x (cm)'); ylabel('Hand y (cm)')
    title({sprintf('Trial %d: neural turns (dots), decoded direction (arrows)', iTrial), ...
        'thin lines: H1 blue, H2 orange, H3 green, H4 purple'})
    fixTicks

    % 2) Decoded direction relative to the tangent, center of the circle at +90
    subplot(2, 3, 2)
    histogram(s.relTangent.neural, -180:15:180, 'FaceColor', [0.5 0.5 0.5])
    hold on
    yl = ylim;
    plot(median(s.relTangent.startEnd)*[1 1], yl, '-', 'Color', colors(1, :), 'LineWidth', 2)
    plot(median(s.relTangent.initial)*[1 1], yl, '-', 'Color', colors(2, :), 'LineWidth', 2)
    plot([90 90], yl, '-', 'Color', colors(3, :), 'LineWidth', 2)
    plot([0 0], yl, '-', 'Color', colors(4, :), 'LineWidth', 2)
    ylim(yl)
    xticks(-180:90:180)
    xlabel({'Decoded - tangent (H4) direction (deg)', '(+90 = toward the center of the circle)'})
    ylabel('Neural turns')
    legend('decoded', 'H1 (median)', 'H2 (median)', 'H3', 'H4', 'Location', 'best')
    title({sprintf('%d of %d turns used (%s turns, straightness <= %.2f)', s.n, s.nTurns, th.params.Turns, s.maxStraightness), ...
        sprintf('defined: H1 %d, H2 %d, H3-H4 %d; curved: %d', s.nDefined(1), s.nDefined(2), s.nDefined(3), s.nCurved)})
    fixTicks

    % 3) Errors relative to chance
    subplot(2, 3, 3)
    for iH = 1:4
        bar(iH, s.relErr(iH), 0.6, 'FaceColor', colors(iH, :))
        hold on
        text(iH, s.relErr(iH) + 0.03, sprintf('%.0f deg\np = %.3g', mean(s.err{iH}), s.p_err(iH)), ...
            'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', 'FontSize', 9)
    end
    plot([0.4 4.6], [1 1], 'k--')
    xticks(1:4); xticklabels(s.names)
    xlim([0.4 4.6]); ylim([0 1.3])
    ylabel('Mean |error| / chance')
    title('Angular error (lower = better, 1 = chance)')
    fixTicks

    % 4) Correlations
    subplot(2, 3, 4)
    for iH = 1:4
        bar(iH, s.rho(iH), 0.6, 'FaceColor', colors(iH, :))
        hold on
        text(iH, max(s.rho(iH), 0) + 0.03, sprintf('p = %.3g', s.p_rho(iH)), ...
            'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', 'FontSize', 9)
    end
    xticks(1:4); xticklabels(s.names)
    xlim([0.4 4.6]); ylim([min([s.rho 0]) - 0.05, 1.1])
    ylabel('Circular correlation (Fisher-Lee)')
    title('Decoded vs hand direction (higher = better)')
    fixTicks

    % 5) Correlation vs delay of the hand
    subplot(2, 3, 5)
    for iH = 1:4
        plot(1000*s.lags, s.lagCurve(:, iH), 'o-', 'Color', colors(iH, :), 'MarkerFaceColor', colors(iH, :), 'LineWidth', 1.5)
        hold on
    end
    xline(1000*lag, 'k:');
    xlabel('Delay of the hand after the neural turns (ms)')
    ylabel('Circular correlation')
    legend(s.names, 'Location', 'best')
    title('Correlation vs hand delay')
    fixTicks

    % 6) Pairwise comparisons of the errors
    subplot(2, 3, 6)
    axis off
    txt = {'Signed-rank p, |errors| (same turns):', ''};
    for i = 1:4
        for j = i+1:4
            if mean(s.err{i}) < mean(s.err{j})
                better = s.names{i};
            else
                better = s.names{j};
            end
            txt{end+1} = sprintf('%s vs %s: p = %.3g (%s better)', s.names{i}(1:2), s.names{j}(1:2), ...
                s.p_pair(i, j), better(1:2)); %#ok<AGROW>
        end
    end
    text(0, 1, txt, 'VerticalAlignment', 'top', 'FontSize', 11)

    subtitle(sprintf('Direction decoded at neural turns vs hand directions H1-H4 (hand delay %d ms)', round(1000*lag)));
    annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle', 'none');
    saveFigure(gcf, data, 'neuralTurnHandDir')
end
