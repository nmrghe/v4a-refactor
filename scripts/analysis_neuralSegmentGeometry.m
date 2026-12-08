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

ccc;
cfg = v4a_config();

%% Parameters
sessions = cfg.sessions; % default list, see utils/v4a_config.m
savefig = 0;
syncWin = 0.06;          % s, max |neural turn - hand turn| of an anchor
shifts = -1:2;           % hand segment index - neural segment index (+1 = next submovement)
minSegBins = 5;          % shortest segment (neural bins, 20 ms each)
nPerm = 1000;            % random re-pairings for the null
rng('default');

%% Run every session
stats = table();
for iSession = 1:length(sessions)
    session = sessions{iSession};
    data = loadSession(session, 'gpfa');
    data = initFigureOutput(data, session, 'neural/turns', savefig);

    data = getSegmentGeometry(data, 'SyncWin', syncWin, 'Shifts', shifts, 'MinSegBins', minSegBins);
    s = segmentStats(data.segGeom, nPerm);
    plotSegmentGeometry(data, s)

    row = s.summary;
    row.session = string(session);
    stats = [stats; struct2table(row)];
end

stats = movevars(stats, 'session', 'Before', 1);
disp(stats)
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
