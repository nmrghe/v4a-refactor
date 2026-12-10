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
% PART 2 (plots.turnHandDir) - does the direction decoded at a neural turn
% predict the hand movement that follows? See getNeuralTurnHandDir: the hand
% path is cut at the neural turns (movement period); segment k goes from
% neural turn k to neural turn k+1. The direction decoded at turn k
% (data.neural_dir) is compared with two directions of hand segment k:
% - INITIAL    : direction of the hand displacement over the first initWin s
% - START-END  : direction of the straight line from the hand position at
%                neural turn k to the hand position at neural turn k+1
% For each model: circular correlation (Fisher & Lee) between the decoded and
% the hand directions, with a null from randomly re-pairing them (nPerm
% times), and the mean absolute angular error. The two models are compared
% on the same segments: difference of correlations with a bootstrap 95% CI
% over segments, and Wilcoxon signed-rank test on the absolute errors. The
% correlations are also shown as a function of a delay of the hand segment
% relative to the neural turns (handLags).
% Figure: figs/<session>/neural/turns/neuralTurnHandDir.pdf (if savefig);
% a table of all sessions is printed at the end.
% (Checked on synthetic data: decoded directions generated as the initial
% direction of curved submovements favor the INITIAL model, generated as the
% start-to-end direction favor the START-END model.)

%
% PART 3 (plots.turnHandDirGeom) - does the direction decoded at a neural turn
% point PERPENDICULAR to the hand path, or toward the CENTER OF CURVATURE
% of the hand segment? Same segments as part 2, restricted to curved ones
% (straightness <= maxStraightness). Predicted directions of segment k:
% - INITIAL (tangent) and START-END : as in part 2
% - PERPENDICULAR : initial direction +/- 90 deg, either side (the error is
%                   the distance to the closer of the two)
% - CENTER        : from the hand position at the start of the segment to the
%                   center of the circle fitted to the hand segment (on the
%                   inner side of the curve: one of the two perpendiculars)
% Rotation-invariant correlations cannot separate these models (the
% initial and perpendicular directions differ by a constant 90 deg), so the
% models are compared by their angular errors, relative to chance: mean
% error / mean error when the decoded directions are randomly re-paired
% with the segments (nPerm times; chance is ~90 deg for a single direction,
% ~45 deg for PERPENDICULAR, which has two). Paired comparison of the
% relative errors per segment (Wilcoxon signed-rank). Main panel: decoded -
% initial direction, mirrored so that the inner side of the curve is +90:
% TANGENT -> 0, CENTER -> +90, PERPENDICULAR -> +90 and -90, START-END ->
% between 0 and +90.
% Figure: figs/<session>/neural/turns/neuralTurnHandDirGeom.pdf (if savefig)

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
plots.turnHandDir = true;     % part 2: direction decoded at neural turns vs hand directions
plots.turnHandDirGeom = true; % part 3: perpendicular to the hand path or toward the center of curvature?
maxStraightness = 0.98;  % (part 3) curved segments only: chord / path length <= this
handLag = 0;             % s, (part 2) delay of the hand segment relative to the neural turns
handLags = 0:0.02:0.3;   % s, (part 2) delays shown in the correlation-vs-delay panel
initWin = 0.1;           % s, (part 2) window of the initial hand direction
minDist = 0.2;           % cm, (part 2) smallest hand displacement for a direction
nBoot = 1000;            % (part 2) bootstrap resamples of the segments
rng('default');

%% Run every session
stats = table();
statsDir = table();
statsGeom = table();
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
        % correlations as a function of the hand delay
        lagCurve = nan(length(handLags), 2); % [initial, start-end]
        for iLag = 1:length(handLags)
            d = getNeuralTurnHandDir(data, 'HandLag', handLags(iLag), 'InitWin', initWin, 'MinDist', minDist);
            ok = ~isnan(d.turnHandDir.initDir) & ~isnan(d.turnHandDir.chordDir);
            lagCurve(iLag, 1) = circCorrDeg(d.turnHandDir.neuralDir(ok), d.turnHandDir.initDir(ok));
            lagCurve(iLag, 2) = circCorrDeg(d.turnHandDir.neuralDir(ok), d.turnHandDir.chordDir(ok));
        end
        data = getNeuralTurnHandDir(data, 'HandLag', handLag, 'InitWin', initWin, 'MinDist', minDist);
        sd = turnHandDirStats(data.turnHandDir, nPerm, nBoot);
        sd.lags = handLags;
        sd.lagCurve = lagCurve;
        plotTurnHandDir(data, sd)
        row = sd.summary;
        row.session = string(session);
        statsDir = [statsDir; struct2table(row)];
    end

    if plots.turnHandDirGeom
        data = getNeuralTurnHandDir(data, 'HandLag', handLag, 'InitWin', initWin, 'MinDist', minDist);
        sg = turnHandDirGeomStats(data.turnHandDir, maxStraightness, nPerm);
        plotTurnHandDirGeom(data, sg)
        row = sg.summary;
        row.session = string(session);
        statsGeom = [statsGeom; struct2table(row)];
    end
end

if plots.segmentGeometry
    disp('Part 1: segment geometry')
    disp(movevars(stats, 'session', 'Before', 1))
end
if plots.turnHandDir
    disp('Part 2: direction decoded at neural turns vs hand directions')
    disp(movevars(statsDir, 'session', 'Before', 1))
end
if plots.turnHandDirGeom
    disp('Part 3: perpendicular vs center of curvature (errors relative to chance)')
    disp(movevars(statsGeom, 'session', 'Before', 1))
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

function s = turnHandDirStats(th, nPerm, nBoot)
% Circular correlation and absolute error of the two models (initial and
% start-to-end hand direction), on the segments where both are defined
    ok = ~isnan(th.initDir) & ~isnan(th.chordDir) & ~isnan(th.neuralDir);
    s.ok = ok;
    neural = th.neuralDir(ok);
    hand = {th.initDir(ok), th.chordDir(ok)};
    names = {'init', 'chord'};
    n = sum(ok);
    s.n = n;
    for iM = 1:2
        s.rho.(names{iM}) = circCorrDeg(neural, hand{iM});
        null = nan(nPerm, 1);
        for iPerm = 1:nPerm
            null(iPerm) = circCorrDeg(neural, hand{iM}(randperm(n)));
        end
        s.p.(names{iM}) = (1 + sum(null >= s.rho.(names{iM})))/(nPerm + 1);
        s.err.(names{iM}) = angDiff(neural, hand{iM});
    end

    % model comparison on the same segments
    boot = nan(nBoot, 1);
    for iBoot = 1:nBoot
        k = randi(n, n, 1);
        boot(iBoot) = circCorrDeg(neural(k), hand{2}(k)) - circCorrDeg(neural(k), hand{1}(k));
    end
    s.dRho = s.rho.chord - s.rho.init;
    s.dRho_CI = prctile(boot, [2.5 97.5]);
    s.p_err = signrank(s.err.chord, s.err.init);

    sm.nSegment = length(th.trial);
    sm.nUsed = n;
    sm.rho_init = s.rho.init;
    sm.p_init = s.p.init;
    sm.rho_chord = s.rho.chord;
    sm.p_chord = s.p.chord;
    sm.dRho_chordMinusInit = s.dRho;
    sm.dRho_CI = s.dRho_CI;
    sm.meanErr_init = mean(s.err.init);
    sm.meanErr_chord = mean(s.err.chord);
    sm.p_err = s.p_err;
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

function plotTurnHandDir(data, s)
% Example trial, decoded vs hand directions for both models, errors,
% correlation vs hand delay, model comparison
    th = data.turnHandDir;
    fig_fullscreen;
    cInit = [0.85 0.33 0.1];
    cChord = [0 0.45 0.74];

    % 1) Example trial: the one with the most segments
    subplot(2, 3, 1)
    [~, iTrial] = max(accumarray(th.trial, 1, [data.nTrial 1]));
    k = find(th.trial == iTrial);
    x0 = data.target_x(1); y0 = data.target_y(1);
    ind = findIndex(th.t1(k(1)) + th.params.HandLag, data.behav_t):findIndex(th.t2(k(end)) + th.params.HandLag, data.behav_t);
    plot(data.hand_x(iTrial, ind) - x0, data.hand_y(iTrial, ind) - y0, '-', 'Color', [0.7 0.7 0.7], 'LineWidth', 1.5)
    hold on
    L = 1; % cm, arrow length
    for j = k'
        i1 = findIndex(th.t1(j) + th.params.HandLag, data.behav_t);
        i2 = findIndex(th.t2(j) + th.params.HandLag, data.behav_t);
        p1 = [data.hand_x(iTrial, i1) - x0, data.hand_y(iTrial, i1) - y0];
        p2 = [data.hand_x(iTrial, i2) - x0, data.hand_y(iTrial, i2) - y0];
        plot([p1(1) p2(1)], [p1(2) p2(2)], '--', 'Color', cChord, 'LineWidth', 1)
        color = data.cmap2(th.neuralDir(j)+1, :);
        quiver(p1(1), p1(2), L*cosd(th.neuralDir(j)), L*sind(th.neuralDir(j)), 0, 'Color', color, 'LineWidth', 2, 'MaxHeadSize', 0.8)
        plot(p1(1), p1(2), 'k.', 'MarkerSize', 12)
    end
    plotTarget(data, 'centered');
    axis equal
    xlabel('Hand x (cm)'); ylabel('Hand y (cm)')
    title({sprintf('Trial %d: hand cut at neural turns (dots)', iTrial), ...
        'arrows: decoded direction; dashed: start-end line'})
    fixTicks

    % 2-3) Decoded vs hand directions
    names = {'init', 'chord'};
    labels = {'Initial hand direction (deg)', 'Start-to-end hand direction (deg)'};
    colors = [cInit; cChord];
    for iM = 1:2
        subplot(2, 3, 1 + iM)
        hand = th.([names{iM} 'Dir'])(s.ok);
        neural = th.neuralDir(s.ok);
        neural = hand + wrapDiff(neural - hand); % unwrap around the diagonal
        scatter(hand, neural, 12, colors(iM, :), 'filled', 'MarkerFaceAlpha', 0.4)
        hold on
        plot([0 360], [0 360], 'k--')
        axis([0 360 -180 540]); xticks(0:90:360); yticks(-180:90:540)
        axis square
        xlabel(labels{iM})
        ylabel('Decoded direction at the neural turn (deg)')
        title({sprintf('circ. corr = %.2f, p = %.3g (n = %d)', s.rho.(names{iM}), s.p.(names{iM}), s.n), ...
            sprintf('mean |error| = %.1f deg', mean(s.err.(names{iM})))})
        fixTicks
    end

    % 4) Signed errors
    subplot(2, 3, 4)
    edges = -180:15:180;
    histogram(wrapDiff(th.neuralDir(s.ok) - th.initDir(s.ok)), edges, 'FaceColor', cInit, 'FaceAlpha', 0.5)
    hold on
    histogram(wrapDiff(th.neuralDir(s.ok) - th.chordDir(s.ok)), edges, 'FaceColor', cChord, 'FaceAlpha', 0.5)
    xticks(-180:90:180)
    xlabel('Decoded - hand direction (deg)')
    ylabel('Segments')
    legend('initial', 'start-to-end', 'Location', 'best')
    title(sprintf('|error|: initial vs start-end, signed-rank p = %.3g', s.p_err))
    fixTicks

    % 5) Correlation vs delay of the hand segment
    subplot(2, 3, 5)
    plot(1000*s.lags, s.lagCurve(:, 1), 'o-', 'Color', cInit, 'MarkerFaceColor', cInit, 'LineWidth', 1.5)
    hold on
    plot(1000*s.lags, s.lagCurve(:, 2), 'o-', 'Color', cChord, 'MarkerFaceColor', cChord, 'LineWidth', 1.5)
    xline(1000*th.params.HandLag, 'k:');
    xlabel('Delay of the hand segment after the neural turns (ms)')
    ylabel('Circular correlation')
    legend('initial', 'start-to-end', 'Location', 'best')
    title('Correlation vs hand delay')
    fixTicks

    % 6) Model comparison
    subplot(2, 3, 6)
    bar(1, s.rho.init, 'FaceColor', cInit)
    hold on
    bar(2, s.rho.chord, 'FaceColor', cChord)
    xticks([1 2]); xticklabels({'initial', 'start-to-end'})
    xlim([0.4 2.6])
    ylabel('Circular correlation')
    title({sprintf('start-end - initial = %.2f', s.dRho), sprintf('95%% CI [%.2f %.2f] (bootstrap)', s.dRho_CI)})
    fixTicks

    subtitle(sprintf('Direction decoded at neural turns vs hand segment until the next neural turn (hand delay %d ms)', ...
        round(1000*th.params.HandLag)));
    annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle', 'none');
    saveFigure(gcf, data, 'neuralTurnHandDir')
end

function d = wrapDiff(d)
% Wrap angle differences (deg) to [-180, 180)
    d = mod(d + 180, 360) - 180;
end

% ---------------------------------------------------------------- part 3

function s = turnHandDirGeomStats(th, maxStraightness, nPerm)
% Angular errors of the four models on the same curved segments, relative
% to chance (decoded directions randomly re-paired with the segments)
    ok = ~isnan(th.neuralDir) & ~isnan(th.initDir) & ~isnan(th.chordDir) & ~isnan(th.centerDir) ...
        & th.straightness <= maxStraightness;
    s.ok = ok;
    s.maxStraightness = maxStraightness;
    s.models = {'init', 'chord', 'perp', 'center'};
    s.labels = {'initial (tangent)', 'start-to-end', 'perpendicular', 'center of curvature'};
    neural = th.neuralDir(ok);
    n = sum(ok);
    s.n = n;
    s.nCandidates = sum(~isnan(th.neuralDir) & ~isnan(th.initDir));
    for iM = 1:4
        s.err.(s.models{iM}) = modelError(neural, th, ok, s.models{iM});
        null = nan(nPerm, 1);
        for iPerm = 1:nPerm
            null(iPerm) = mean(modelError(neural(randperm(n)), th, ok, s.models{iM}));
        end
        s.chance.(s.models{iM}) = mean(null);
        s.relErr.(s.models{iM}) = mean(s.err.(s.models{iM}))/s.chance.(s.models{iM});
        s.p.(s.models{iM}) = (1 + sum(null <= mean(s.err.(s.models{iM}))))/(nPerm + 1);
    end
    % perpendicular vs center, per segment, errors relative to chance
    s.p_perpVsCenter = signrank(s.err.perp/s.chance.perp, s.err.center/s.chance.center);

    % decoded - initial direction, mirrored so that the inner side of the curve is +90
    side = sign(wrapDiff(th.centerDir(ok) - th.initDir(ok)));
    s.dirRelTangent = wrapDiff(neural - th.initDir(ok)).*side;
    s.chordRelTangent = wrapDiff(th.chordDir(ok) - th.initDir(ok)).*side;
    s.rho_center = circCorrDeg(neural, th.centerDir(ok));

    sm.nSegment = n;
    for iM = 1:4
        sm.(['meanErr_' s.models{iM}]) = mean(s.err.(s.models{iM}));
        sm.(['relErr_' s.models{iM}]) = s.relErr.(s.models{iM});
        sm.(['p_' s.models{iM}]) = s.p.(s.models{iM});
    end
    sm.p_perpVsCenter = s.p_perpVsCenter;
    s.summary = sm;
end

function err = modelError(neural, th, ok, model)
% Absolute angular error (deg) of the decoded directions for one model
    switch model
        case 'init'
            err = angDiff(neural, th.initDir(ok));
        case 'chord'
            err = angDiff(neural, th.chordDir(ok));
        case 'perp'   % closer of initial +/- 90
            err = abs(angDiff(neural, th.initDir(ok)) - 90);
        case 'center'
            err = angDiff(neural, th.centerDir(ok));
    end
end

function plotTurnHandDirGeom(data, s)
% Example trial, decoded direction relative to the tangent, errors of the
% four models relative to chance, decoded vs center direction
    th = data.turnHandDir;
    fig_fullscreen;
    colors = [0.85 0.33 0.1; 0 0.45 0.74; 0.49 0.18 0.56; 0.47 0.67 0.19];

    % 1) Example trial: the one with the most curved segments
    subplot(2, 2, 1)
    [~, iTrial] = max(accumarray(th.trial(s.ok), 1, [data.nTrial 1]));
    k = find(th.trial == iTrial);
    x0 = data.target_x(1); y0 = data.target_y(1);
    lag = th.params.HandLag;
    ind = findIndex(th.t1(k(1)) + lag, data.behav_t):findIndex(th.t2(k(end)) + lag, data.behav_t);
    plot(data.hand_x(iTrial, ind) - x0, data.hand_y(iTrial, ind) - y0, '-', 'Color', [0.7 0.7 0.7], 'LineWidth', 1.5)
    hold on
    L = 1; % cm
    for j = k'
        i1 = findIndex(th.t1(j) + lag, data.behav_t);
        p1 = [data.hand_x(iTrial, i1) - x0, data.hand_y(iTrial, i1) - y0];
        if ~isnan(th.initDir(j)) % perpendicular line, both sides
            plot(p1(1) + 0.8*L*cosd(th.initDir(j) + [90 -90]), p1(2) + 0.8*L*sind(th.initDir(j) + [90 -90]), ':', ...
                'Color', colors(3, :), 'LineWidth', 1.5)
        end
        if ~isnan(th.centerDir(j)) % toward the center of curvature
            plot(p1(1) + [0 0.8*L*cosd(th.centerDir(j))], p1(2) + [0 0.8*L*sind(th.centerDir(j))], '-', ...
                'Color', colors(4, :), 'LineWidth', 1.5)
        end
        color = data.cmap2(th.neuralDir(j)+1, :);
        quiver(p1(1), p1(2), L*cosd(th.neuralDir(j)), L*sind(th.neuralDir(j)), 0, 'Color', color, 'LineWidth', 2, 'MaxHeadSize', 0.8)
        plot(p1(1), p1(2), 'k.', 'MarkerSize', 12)
    end
    plotTarget(data, 'centered');
    axis equal
    xlabel('Hand x (cm)'); ylabel('Hand y (cm)')
    title({sprintf('Trial %d: arrows = decoded direction at neural turns (dots)', iTrial), ...
        'dotted: perpendicular; green: toward the center of curvature'})
    fixTicks

    % 2) Decoded direction relative to the tangent, inner side of the curve = +90
    subplot(2, 2, 2)
    histogram(s.dirRelTangent, -180:15:180, 'FaceColor', [0.5 0.5 0.5])
    hold on
    yl = ylim;
    plot([0 0], yl, '-', 'Color', colors(1, :), 'LineWidth', 2)
    plot([90 90], yl, '-', 'Color', colors(4, :), 'LineWidth', 2)
    plot([-90 -90], yl, ':', 'Color', colors(3, :), 'LineWidth', 2)
    plot([90 90], yl, ':', 'Color', colors(3, :), 'LineWidth', 2, 'HandleVisibility', 'off')
    plot(median(s.chordRelTangent)*[1 1], yl, '-', 'Color', colors(2, :), 'LineWidth', 2)
    ylim(yl)
    xticks(-180:90:180)
    xlabel({'Decoded - initial hand direction (deg)', '(+90 = toward the inner side of the curve)'})
    ylabel('Segments')
    legend('segments', 'tangent', 'center', 'perpendicular', 'start-end (median)', 'Location', 'eastoutside')
    title(sprintf('%d curved segments (straightness <= %.2f)', s.n, s.maxStraightness))
    fixTicks

    % 3) Errors relative to chance
    subplot(2, 2, 3)
    for iM = 1:4
        bar(iM, s.relErr.(s.models{iM}), 0.6, 'FaceColor', colors(iM, :))
        hold on
        text(iM, s.relErr.(s.models{iM}) + 0.03, sprintf('%.0f deg\np = %.3g', mean(s.err.(s.models{iM})), s.p.(s.models{iM})), ...
            'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', 'FontSize', 9)
    end
    plot([0.4 4.6], [1 1], 'k--')
    xticks(1:4); xticklabels(s.labels)
    xlim([0.4 4.6]); ylim([0 1.3])
    ylabel('Mean error / chance')
    title({'Lower = better (1 = chance)', sprintf('perpendicular vs center: signed-rank p = %.3g', s.p_perpVsCenter)})
    fixTicks

    % 4) Decoded vs center direction
    subplot(2, 2, 4)
    hand = th.centerDir(s.ok);
    neural = hand + wrapDiff(th.neuralDir(s.ok) - hand);
    scatter(hand, neural, 12, colors(4, :), 'filled', 'MarkerFaceAlpha', 0.4)
    hold on
    plot([0 360], [0 360], 'k--')
    axis([0 360 -180 540]); xticks(0:90:360); yticks(-180:90:540)
    axis square
    xlabel('Direction toward the center of curvature (deg)')
    ylabel('Decoded direction (deg)')
    title(sprintf('circ. corr = %.2f', s.rho_center))
    fixTicks

    subtitle('Direction decoded at neural turns: perpendicular to the hand path, or toward the center of curvature?');
    annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle', 'none');
    saveFigure(gcf, data, 'neuralTurnHandDirGeom')
end
