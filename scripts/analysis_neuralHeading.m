%% ANALYSIS_NEURALHEADING - between two neural turns, how early is the 2D
% neural trajectory heading toward the upcoming turn, and how early can the
% direction of the upcoming hand segment be decoded?
%
% Loads data/<session>/<session>_gpfa.mat. See getNeuralHeading. Neural
% turns (all, or only those synchronized with a hand turn: turnSet) cut the
% neural trajectory into segments, turn k-1 -> turn k (upcoming turn).
% 1) Geometry (decoder-free): angle alpha(t) between the instantaneous
%    direction of the trajectory and the start-end vector of its segment.
%    A straight segment heads toward the upcoming turn from its start
%    (alpha ~ 0 throughout), a curved one only shortly before the turn.
%    Alignment onset = first bin from which alpha < alignThresh until the
%    turn, as a fraction of the segment (0 = from the start) and as a lead
%    before the turn (ms). Compared with the straightness of the segment
%    (chord / path length; Spearman correlation, expected negative).
% 2) Decoding: at every bin before the upcoming turn (time to turn, up to
%    maxBack), the direction of the UPCOMING HAND SEGMENT (hand at turn k
%    -> hand at turn k+1) is decoded from
%    - POSITION: the closest manifold point to the current state (data.neural_dir)
%    - HEADING : where the current direction of the trajectory crosses the
%                manifold (extrapolation of the trajectory)
%    and compared with the direction decoded at the upcoming turn itself.
%    Error = mean absolute angular error at each time to turn; chance =
%    same with the targets randomly re-paired with the segments (nPerm
%    times). Earliest decoding times = earliest time to turn from which the
%    error stays below chance (p < 0.05 at every bin up to the turn), and
%    from which it stays below errCrit (accuracy criterion, e.g. 30 deg).
%    Alignment onsets ignore the slowest bins of each segment (speed <
%    minSpeedFrac x peak speed), where the direction is mostly noise.
%
% Exclusion (excludeOnsetBelow > 0): segments whose alignment onset is a
% fraction of the segment < excludeOnsetBelow are removed from all the
% statistics (alpha per straightness third, onset vs straightness, decoding),
% e.g. a cluster of segments at onset ~0 and straightness ~1 judged to be
% noise. NB: this selects segments on the measured onset itself, i.e. it
% removes the segments aligned from their start, which are those the
% straight (discrete) hypothesis predicts; the excluded segments are
% described (duration, chord length, straightness) in the summary table and
% shown in red in the onset vs straightness panel, to check what they are
% (e.g. short segments, or turns close to each other in the neural space).
%
% Figure (one per session, figs/<session>/neural/turns/neuralHeading.pdf if
% savefig); a table of all sessions is printed at the end.
% (Checked on synthetic data: neural segments built straight align from
% their start and their heading decodes the upcoming direction early; built
% curved, they align and decode only shortly before the turn; the position
% decoder only decodes it at the turn.)

ccc;
cfg = v4a_config();

%% Parameters
sessions = cfg.sessions; % default list, see utils/v4a_config.m
savefig = 0;
turnSet = 'synced';      % 'all' neural turns, or only those 'synced' with a hand turn within +/- syncWin
syncWin = 0.06;          % s
alignThresh = 30;        % deg, the trajectory is heading toward the upcoming turn if alpha < alignThresh
minSpeedFrac = 0.2;      % bins slower than this fraction of the segment's peak speed are ignored for the alignment onset
errCrit = 30;            % deg, accuracy criterion for the decoding (in addition to 'below chance')
excludeOnsetBelow = 0.2; % exclude segments with alignment onset (fraction of the segment) < this (0 = keep all)
maxBack = 0.4;           % s, bins analyzed before the upcoming turn
minSegBins = 4;          % shortest segment (neural bins)
nPerm = 500;             % random re-pairings for the chance level
rng('default');

%% Run every session
stats = table();
for iSession = 1:length(sessions)
    session = sessions{iSession};
    data = loadSession(session, 'gpfa');
    data = initFigureOutput(data, session, 'neural/turns', savefig);

    data = getNeuralHeading(data, 'Turns', turnSet, 'SyncWin', syncWin, 'AlignThresh', alignThresh, ...
        'MinSpeedFrac', minSpeedFrac, 'MaxBack', maxBack, 'MinSegBins', minSegBins);
    [data, excl] = excludeSegments(data, excludeOnsetBelow);
    s = headingStats(data, nPerm, errCrit);
    s.excl = excl;
    s.summary = mergeStructs(s.summary, excl.summary);
    plotNeuralHeading(data, s)

    row = s.summary;
    row.session = string(session);
    stats = [stats; struct2table(row)];
end

disp(movevars(stats, 'session', 'Before', 1))
disp('Done.')

%% Local functions

function [data, excl] = excludeSegments(data, threshold)
% Remove the segments with alignment onset fraction < threshold (segments
% never aligned, onset NaN, are kept) from data.neuralHeading; the removed
% segments are returned in excl.seg, with a description in excl.summary
    nh = data.neuralHeading;
    sg = nh.seg;
    keep = ~(sg.alignOnset_frac < threshold);
    excl.threshold = threshold;
    excl.seg = structfun(@(v) v(~keep), sg, 'UniformOutput', false);

    % remove them (segments and their bins), renumber the bins' segments
    data.neuralHeading.seg = structfun(@(v) v(keep), sg, 'UniformOutput', false);
    keepBin = keep(nh.bins.seg);
    data.neuralHeading.bins = structfun(@(v) v(keepBin), nh.bins, 'UniformOutput', false);
    newIndex = cumsum(keep);
    data.neuralHeading.bins.seg = newIndex(data.neuralHeading.bins.seg);

    % description of the excluded vs kept segments
    dur = sg.tEnd - sg.tStart;
    sm.excludeOnsetBelow = threshold;
    sm.nExcluded = sum(~keep);
    sm.fracExcluded = mean(~keep);
    sm.medianDuration_ms_excl_kept = 1000*[median(dur(~keep)) median(dur(keep))];
    sm.medianChord_excl_kept = [median(sg.chordLength(~keep)) median(sg.chordLength(keep))];
    sm.medianStraightness_excl_kept = [median(sg.straightness(~keep)) median(sg.straightness(keep))];
    excl.summary = sm;
end

function a = mergeStructs(a, b)
% Fields of b added to a
    for f = fieldnames(b)'
        a.(f{1}) = b.(f{1});
    end
end

function s = headingStats(data, nPerm, errCrit)
% Alignment onset vs straightness; decoding error vs time to turn, with
% permutation chance levels and earliest decoding times
    nh = data.neuralHeading;
    sg = nh.seg; bn = nh.bins;
    wbin = data.neural_t(2) - data.neural_t(1);
    s.tau = -round(nh.params.MaxBack/wbin):-1;           % time to turn, in bins
    iTau = round(bn.tToTurn/wbin) - s.tau(1) + 1;          % index of every bin in s.tau
    nTau = length(s.tau);
    s.tau = s.tau*wbin;                                    % s

    % ---- geometry
    s.straightness = sg.straightness;
    ok = ~isnan(sg.alignOnset_frac);
    s.rho_onsetStraight = corr(sg.straightness(ok), sg.alignOnset_frac(ok), 'type', 'Spearman');
    s.fracAligned = mean(ok);
    curv = prctile(sg.straightness, [100/3 200/3]);        % tertiles of straightness
    group = 1 + (sg.straightness > curv(1)) + (sg.straightness > curv(2)); % 1 curved ... 3 straight
    s.alphaTau = nan(3, nTau);
    for gI = 1:3
        k = group(bn.seg) == gI & ~isnan(bn.alpha);
        s.alphaTau(gI, :) = accumarray(iTau(k), bn.alpha(k), [nTau 1], @mean, nan)';
    end
    s.alphaTauAll = accumarray(iTau(~isnan(bn.alpha)), bn.alpha(~isnan(bn.alpha)), [nTau 1], @mean, nan)';

    % ---- decoding: 2 decoders x 2 targets
    decoders = {'decPosition', 'decHeading'};
    targets = {'handNext', 'turnDir'};
    nSeg = length(sg.trial);
    for iT = 1:2
        target = sg.(targets{iT});
        for iD = 1:2
            dec = bn.(decoders{iD});
            k = ~isnan(dec) & ~isnan(target(bn.seg));
            err = angDiff(dec(k), target(bn.seg(k)));
            meanErr = accumarray(iTau(k), err, [nTau 1], @mean, nan)';
            null = nan(nPerm, nTau);
            for iPerm = 1:nPerm
                perm = randperm(nSeg)';
                tSh = target(perm);
                kk = k & ~isnan(tSh(bn.seg));
                null(iPerm, :) = accumarray(iTau(kk), angDiff(dec(kk), tSh(bn.seg(kk))), [nTau 1], @mean, nan)';
            end
            p = (1 + sum(null <= meanErr, 1))/(nPerm + 1);
            r.err = meanErr;
            r.n = accumarray(iTau(k), 1, [nTau 1])';
            r.chance = mean(null, 1);
            r.chanceCI = prctile(null, [2.5 97.5], 1);
            r.p = p;
            r.earliest = earliestFrom(s.tau, p < 0.05);
            r.earliestCrit = earliestFrom(s.tau, meanErr < errCrit);
            s.dec.(targets{iT}).(decoders{iD}) = r;
        end
    end

    sm.turnSet = string(nh.params.Turns);
    sm.nSegment = nSeg;
    sm.fracAligned = s.fracAligned;
    sm.medianOnsetFrac = median(sg.alignOnset_frac(ok));
    sm.medianOnsetLead_ms = 1000*median(sg.alignOnset_lead(ok));
    sm.rho_onsetFrac_straightness = s.rho_onsetStraight;
    sm.earliest_hand_position_ms = 1000*s.dec.handNext.decPosition.earliest;
    sm.earliest_hand_heading_ms = 1000*s.dec.handNext.decHeading.earliest;
    sm.earliestCrit_hand_position_ms = 1000*s.dec.handNext.decPosition.earliestCrit;
    sm.earliestCrit_hand_heading_ms = 1000*s.dec.handNext.decHeading.earliestCrit;
    sm.earliest_turnDir_position_ms = 1000*s.dec.turnDir.decPosition.earliest;
    sm.earliest_turnDir_heading_ms = 1000*s.dec.turnDir.decHeading.earliest;
    sm.errCrit = errCrit;
    s.summary = sm;
    s.group = group;
    s.errCrit = errCrit;
end

function tEarliest = earliestFrom(tau, ok)
% Earliest time to turn from which ok is true at every bin up to the turn
% (NaN if not at the last bin before the turn)
    last = find(~ok, 1, 'last');
    if isempty(last)
        tEarliest = tau(1);
    elseif last == length(tau)
        tEarliest = nan;
    else
        tEarliest = tau(last + 1);
    end
end

function d = angDiff(a, b)
% Absolute angular difference (deg, 0-180)
    d = abs(mod(a - b + 180, 360) - 180);
end

function plotNeuralHeading(data, s)
% Example trial, alpha vs time to turn, alignment onset vs straightness,
% decoding error vs time to turn (two targets), onset leads
    nh = data.neuralHeading;
    sg = nh.seg; bn = nh.bins;
    fig_fullscreen;
    cPos = [0.5 0.5 0.5]; cHead = [0.85 0.33 0.1];
    gColors = [0.85 0.33 0.1; 0.6 0.6 0.6; 0 0.45 0.74]; % curved, middle, straight

    % 1) Example trial: neural trajectory colored by alpha, turns, start-end vectors
    subplot(2, 3, 1)
    [~, iTrial] = max(accumarray(sg.trial, 1, [data.nTrial 1]));
    kSeg = find(sg.trial == iTrial);
    states = data.proj2D_singletrial_state(:, :, iTrial);
    t = data.neural_t(:);
    plot(data.manifold(:, 1), data.manifold(:, 2), '-', 'Color', [0.8 0.8 0.8], 'LineWidth', 3)
    hold on
    ind = find(t >= sg.tStart(kSeg(1)) & t <= sg.tEnd(kSeg(end)));
    plot(states(ind, 1), states(ind, 2), '-', 'Color', [0.7 0.7 0.7])
    kb = ismember(bn.seg, kSeg);
    tb = sg.tEnd(bn.seg(kb)) + bn.tToTurn(kb);
    ib = findIndices(tb, t);
    scatter(states(ib, 1), states(ib, 2), 20, bn.alpha(kb), 'filled')
    caxis([0 90]); colormap(gca, flipud(parula(64)));
    cb = colorbar; ylabel(cb, 'alpha (deg)');
    for k = kSeg'
        i0 = findIndex(sg.tStart(k), t); i1 = findIndex(sg.tEnd(k), t);
        plot(states([i0 i1], 1), states([i0 i1], 2), 'k--')
        plot(states([i0 i1], 1), states([i0 i1], 2), 'k.', 'MarkerSize', 15)
    end
    axis equal
    xlabel('PC 1'); ylabel('PC 2')
    title({sprintf('Trial %d: alpha = angle to the start-end vector', iTrial), 'dashed: start-end vectors; grey: manifold'})
    fixTicks

    % 2) alpha vs time to turn, by straightness tertile
    subplot(2, 3, 2)
    for gI = [1 3 2]
        plot(1000*s.tau, s.alphaTau(gI, :), 'o-', 'Color', gColors(gI, :), 'MarkerFaceColor', gColors(gI, :), 'LineWidth', 1.5)
        hold on
    end
    yline(nh.params.AlignThresh, 'k:');
    xlabel('Time to the upcoming neural turn (ms)')
    ylabel('Mean alpha (deg)')
    legend('most curved third', 'straightest third', 'middle third', 'Location', 'best')
    title('Direction of the trajectory vs start-end vector')
    fixTicks

    % 3) Alignment onset vs straightness
    subplot(2, 3, 3)
    scatter(sg.straightness, sg.alignOnset_frac, 15, 'k', 'filled', 'MarkerFaceAlpha', 0.4)
    hold on
    ex = s.excl.seg;
    if ~isempty(ex.trial) % excluded segments
        scatter(ex.straightness, ex.alignOnset_frac, 15, [0.85 0.1 0.1], 'filled', 'MarkerFaceAlpha', 0.4)
        yline(s.excl.threshold, 'r:');
        legend('kept', sprintf('excluded (%d)', length(ex.trial)), 'Location', 'best')
    end
    xlabel('Straightness of the neural segment (chord / path)')
    ylabel({'Alignment onset', '(fraction of the segment elapsed)'})
    ylim([-0.05 1.05])
    title({sprintf('Spearman rho = %.2f (kept segments)', s.rho_onsetStraight), ...
        sprintf('%.0f%% of segments aligned before the turn (alpha < %d deg)', 100*s.fracAligned, nh.params.AlignThresh)})
    fixTicks

    % 4-5) Decoding error vs time to turn
    targets = {'handNext', 'turnDir'};
    labels = {'upcoming hand segment direction', 'direction decoded at the upcoming turn'};
    for iT = 1:2
        subplot(2, 3, 3 + iT)
        rP = s.dec.(targets{iT}).decPosition;
        rH = s.dec.(targets{iT}).decHeading;
        x = 1000*s.tau;
        fill([x fliplr(x)], [rH.chanceCI(1, :) fliplr(rH.chanceCI(2, :))], [0.9 0.9 0.9], 'EdgeColor', 'none')
        hold on
        plot(x, rP.err, 'o-', 'Color', cPos, 'MarkerFaceColor', cPos, 'LineWidth', 1.5)
        plot(x, rH.err, 'o-', 'Color', cHead, 'MarkerFaceColor', cHead, 'LineWidth', 1.5)
        yline(s.errCrit, 'k:');
        if ~isnan(rP.earliestCrit), xline(1000*rP.earliestCrit, '--', 'Color', cPos, 'LineWidth', 1.5); end
        if ~isnan(rH.earliestCrit), xline(1000*rH.earliestCrit, '--', 'Color', cHead, 'LineWidth', 1.5); end
        ylim([0 120])
        xlabel('Time to the upcoming neural turn (ms)')
        ylabel('Mean |error| (deg)')
        legend('chance 95%', 'position decoder', 'heading decoder', 'Location', 'southwest')
        title({['Decoding the ' labels{iT}], ...
            sprintf('below chance from: position %s, heading %s', msText(rP.earliest), msText(rH.earliest)), ...
            sprintf('below %d deg from (dashed): position %s, heading %s', s.errCrit, msText(rP.earliestCrit), msText(rH.earliestCrit))})
        fixTicks
    end

    % 6) Alignment onset lead
    subplot(2, 3, 6)
    histogram(1000*sg.alignOnset_lead, 0:20:1000*nh.params.MaxBack + 200, 'FaceColor', [0.5 0.5 0.5])
    xlabel('Alignment onset before the upcoming turn (ms)')
    ylabel('Segments')
    title({sprintf('median %.0f ms (%s turns)', s.summary.medianOnsetLead_ms, nh.params.Turns), ...
        sprintf('%d segments excluded (onset fraction < %.2f)', s.summary.nExcluded, s.excl.threshold)})
    fixTicks

    subtitle('How early does the neural trajectory head toward the upcoming turn?');
    annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle', 'none');
    saveFigure(gcf, data, 'neuralHeading')
end

function txt = msText(t)
% Time (s) as text in ms, 'never' if NaN
    if isnan(t)
        txt = 'never';
    else
        txt = sprintf('%d ms', round(1000*t));
    end
end
