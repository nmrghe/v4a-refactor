%% ANALYSIS_NEURALTURNSHANDPHASE - do neural turns lock to hand speed
% minima AND maxima, and only to these two moments of the hand speed cycle?
%
% Loads data/<session>/<session>_gpfa.mat. Neural turns are the minima of
% neural speed (data.neural_turnId_singleTrial), hand turns the minima of
% hand speed (data.hand_turnId_singleTrial), and hand speed maxima are
% data.hand_vel_peakId_singleTrial (all from getNeuralTurns, on neural_t).
% Neural turns are taken in the movement period (target 2 onset -> last
% target reached), without the first one (movement onset) if
% excludeFirstNeuralTurn.
%
% 1) Event-triggered probabilities: for every neural turn, the lag of the
%    closest hand speed minimum, and the lag of the closest hand speed
%    maximum, within lagWin -> probability of each lag.
% 2) Hand phase at the neural turns (see getHandSpeedPhase): 0 deg = hand
%    speed minimum, 180 deg = maximum, 90 / 270 deg = half-way through the
%    acceleration / deceleration. Phase histogram, and two statistics:
%    - R1 = resultant length of the phases (locking to ONE phase)
%    - R2 = resultant length of the doubled phases (locking to TWO opposite
%      phases, e.g. 0 and 180 deg, which doubling maps onto the same
%      angle); its axis angle(mean(exp(2i*phase)))/2 says which pair
%      (0 deg = min/max, 90 deg = acceleration/deceleration)
%    - fraction of neural turns within +/-45 deg of a hand minimum, and of
%      a hand maximum
% How to read them: R2 is large whenever the phases cluster on one phase OR
% on two opposite phases, so R2 alone does not show bimodality. Locking to
% hand minima AND maxima (and only to them) means: both lag probabilities
% peak at 0 above the null, the fractions near the min and near the max are
% both above the null, R2 is significant with an axis near 0 deg, R1 is
% not dominant, and the phase bins above the null are only around 0 and 180 deg.
% (Checked on synthetic data: turns at min+max, min only, 90+270 deg and
% random times are told apart.)
% Null (both analyses): the neural turn times of every trial are paired
% with the hand data of another trial (random permutation of the trials,
% nShuffle times). This keeps the timing statistics of both signals and
% how much time the hand spends in each phase, but breaks the trial-by-
% trial alignment. p-values are the fraction of shuffles at least as
% extreme as the data.
%
% Figure (one per session, figs/<session>/neural/turns/neuralTurns_handPhase.pdf
% if savefig): lag probabilities for hand minima and maxima, phase
% histogram with the null band (bins above the band marked *), and the
% statistics vs their null distributions. A table of the statistics of all
% sessions is printed at the end.

ccc;
cfg = v4a_config();

%% Parameters
sessions = cfg.sessions;        % default list, see utils/v4a_config.m
savefig = 0;
excludeFirstNeuralTurn = true;  % do not use the first neural turn of the period (movement onset)
lagWin = [-0.4 0.4];            % s, lags searched around every neural turn
nPhaseBin = 12;                 % phase histogram bins (30 deg each)
nearWidth = pi/4;               % "near" a hand min / max: within +/- 45 deg
nShuffle = 1000;                % trial permutations for the null
rng('default');                 % reproducible shuffles

%% Run every session
stats = table();
for iSession = 1:length(sessions)
    session = sessions{iSession};
    data = loadSession(session, 'gpfa');
    data = initFigureOutput(data, session, 'neural/turns', savefig);

    data = getHandSpeedPhase(data);
    turns = neuralTurnIndices(data, excludeFirstNeuralTurn); % {iTrial} neural_t indices
    perms = trialPermutations(data.nTrial, nShuffle);         % [nShuffle x nTrial]

    res = lagProbabilities(data, turns, perms, lagWin);
    ph = phaseStats(data, turns, perms, nPhaseBin, nearWidth);
    plotHandPhase(data, res, ph)

    row.session = string(session);
    row.nNeuralTurn = ph.n;
    row.R1 = ph.R1;            row.p_R1 = ph.p_R1;
    row.R2 = ph.R2;            row.p_R2 = ph.p_R2;
    row.axis_deg = rad2deg(ph.axis);
    row.fracNearMin = ph.fracMin;  row.fracNearMin_null = mean(ph.fracMin_null);  row.p_nearMin = ph.p_fracMin;
    row.fracNearMax = ph.fracMax;  row.fracNearMax_null = mean(ph.fracMax_null);  row.p_nearMax = ph.p_fracMax;
    stats = [stats; struct2table(row)];
end

disp(stats)
disp('Done.')

%% Local functions

function turns = neuralTurnIndices(data, excludeFirst)
% Indices (in neural_t) of the neural turns of every trial in the movement
% period (target 2 onset -> last target reached), without the first one
    turns = cell(data.nTrial, 1);
    for iTrial = 1:data.nTrial
        t0 = data.targon_t(iTrial, 2);
        t1 = data.targreached_t(iTrial, data.nReach+1);
        ind = find(data.neural_turnId_singleTrial(iTrial, :) & data.neural_t' >= t0 & data.neural_t' <= t1);
        if excludeFirst && ~isempty(ind)
            ind = ind(2:end);
        end
        turns{iTrial} = ind;
    end
end

function perms = trialPermutations(nTrial, nShuffle)
% Random permutations of the trials in which no trial is paired with itself
    perms = zeros(nShuffle, nTrial);
    for iShuffle = 1:nShuffle
        p = randperm(nTrial);
        while any(p == 1:nTrial)
            p = randperm(nTrial);
        end
        perms(iShuffle, :) = p;
    end
end

function res = lagProbabilities(data, turns, perms, lagWin)
% For every neural turn, lag of the closest hand speed minimum and of the
% closest hand speed maximum (within lagWin) -> probability of each lag,
% for the data and for every shuffle
    lags = round(lagWin(1)/data.neural_wbin):round(lagWin(2)/data.neural_wbin); % in bins
    res.lag_t = lags*data.neural_wbin;
    events = {data.hand_turnId_singleTrial, data.hand_vel_peakId_singleTrial}; % hand min, hand max
    trialOrder = 1:data.nTrial;
    for e = 1:2
        res.p{e} = lagHistogram(events{e}, turns, trialOrder, lags);
        res.p_null{e} = zeros(size(perms, 1), length(lags));
        for iShuffle = 1:size(perms, 1)
            res.p_null{e}(iShuffle, :) = lagHistogram(events{e}, turns, perms(iShuffle, :), lags);
        end
    end
end

function p = lagHistogram(eventId, turns, handTrial, lags)
% Probability that the closest hand event (eventId of trial handTrial(iTrial))
% to a neural turn of trial iTrial is at each lag (in bins)
    counts = zeros(1, length(lags));
    nTurn = 0;
    for iTrial = 1:length(turns)
        ind_events = find(eventId(handTrial(iTrial), :));
        for i = turns{iTrial}
            nTurn = nTurn + 1;
            if isempty(ind_events)
                continue
            end
            [~, k] = min(abs(ind_events - i));
            lag = ind_events(k) - i;
            if lag >= lags(1) && lag <= lags(end)
                counts(lag - lags(1) + 1) = counts(lag - lags(1) + 1) + 1;
            end
        end
    end
    p = counts/max(nTurn, 1);
end

function ph = phaseStats(data, turns, perms, nPhaseBin, nearWidth)
% Hand phase at the neural turns, its histogram and statistics, for the
% data and for every shuffle
    ph.edges = linspace(0, 2*pi, nPhaseBin+1);
    phase = phasesAt(data, turns, 1:data.nTrial);
    [ph.hist, ph.R1, ph.R2, ph.axis, ph.fracMin, ph.fracMax] = describe(phase, ph.edges, nearWidth);
    ph.n = length(phase);
    nShuffle = size(perms, 1);
    ph.hist_null = zeros(nShuffle, nPhaseBin);
    [ph.R1_null, ph.R2_null, ph.fracMin_null, ph.fracMax_null] = deal(zeros(nShuffle, 1));
    for iShuffle = 1:nShuffle
        phase_null = phasesAt(data, turns, perms(iShuffle, :));
        [ph.hist_null(iShuffle, :), ph.R1_null(iShuffle), ph.R2_null(iShuffle), ~, ...
            ph.fracMin_null(iShuffle), ph.fracMax_null(iShuffle)] = describe(phase_null, ph.edges, nearWidth);
    end
    pvalue = @(x, x_null) (1 + sum(x_null >= x))/(1 + length(x_null)); % one-sided permutation p
    ph.p_R1 = pvalue(ph.R1, ph.R1_null);
    ph.p_R2 = pvalue(ph.R2, ph.R2_null);
    ph.p_fracMin = pvalue(ph.fracMin, ph.fracMin_null);
    ph.p_fracMax = pvalue(ph.fracMax, ph.fracMax_null);
    ph.p_bin = arrayfun(@(b) pvalue(ph.hist(b), ph.hist_null(:, b)), 1:nPhaseBin);
end

function phase = phasesAt(data, turns, handTrial)
% Hand phase (of trial handTrial(iTrial)) at the neural turns of every trial
    phase = [];
    for iTrial = 1:length(turns)
        phase = [phase, data.handPhase(handTrial(iTrial), turns{iTrial})];
    end
    phase = phase(~isnan(phase));
end

function [h, R1, R2, axis2, fracMin, fracMax] = describe(phase, edges, nearWidth)
% Phase histogram (proportions), resultant lengths of the phases and of
% the doubled phases, axis of the doubled phases, and fractions near the
% hand minimum (0) and maximum (pi)
    h = histc(phase, edges);
    h = h(1:end-1)/max(length(phase), 1);
    R1 = abs(mean(exp(1i*phase)));
    m2 = mean(exp(2i*phase));
    R2 = abs(m2);
    axis2 = angle(m2)/2; % between -pi/2 and pi/2: 0 = min/max axis
    distMin = abs(angle(exp(1i*phase)));        % circular distance to 0
    distMax = abs(angle(exp(1i*(phase - pi)))); % circular distance to pi
    fracMin = mean(distMin <= nearWidth);
    fracMax = mean(distMax <= nearWidth);
end

function plotHandPhase(data, res, ph)
% Lag probabilities (hand min, hand max), phase histogram vs null, statistics
    fig_fullscreen;
    names = {'hand speed minimum', 'hand speed maximum'};
    for e = 1:2
        subplot(2, 3, e)
        [low, high] = bootstrapBounds(res.p_null{e}, 1, max(1, round(0.025*size(res.p_null{e}, 1))));
        ciplot(low, high, res.lag_t, [0.7 0.7 0.7])
        hold on
        plot(res.lag_t, res.p{e}, 'k-', 'LineWidth', 1.5)
        hold on
        xline(0, 'k--')
        xlabel('Lag of the hand event (s)')
        ylabel('Probability')
        title({['Closest ' names{e}], 'to a neural turn at 0 (grey: null 95%)'})
        fixTicks
    end

    % Phase histogram vs null
    subplot(2, 3, 3)
    centers = rad2deg((ph.edges(1:end-1) + ph.edges(2:end))/2);
    [low, high] = bootstrapBounds(ph.hist_null, 1, max(1, round(0.025*size(ph.hist_null, 1))));
    ciplot(low, high, centers, [0.7 0.7 0.7])
    hold on
    bar(centers, ph.hist, 1, 'FaceColor', 'none', 'EdgeColor', 'k', 'LineWidth', 1.5)
    hold on
    sig = ph.p_bin < 0.05;
    plot(centers(sig), ph.hist(sig) + 0.01, 'r*')
    xlim([0 360])
    xticks(0:90:360)
    xticklabels({'0 (min)', '90 (acc.)', '180 (max)', '270 (dec.)', '360'})
    xlabel('Hand phase at the neural turn (deg)')
    ylabel('Proportion of neural turns')
    title({sprintf('%d neural turns', ph.n), '* bins above the null (p < 0.05)'})
    fixTicks

    % Statistics vs their null distributions
    statNames = {'R1 (one phase)', 'R2 (two opposite phases)'};
    vals = {ph.R1, ph.R2}; nulls = {ph.R1_null, ph.R2_null}; ps = [ph.p_R1, ph.p_R2];
    for k = 1:2
        subplot(2, 3, 3 + k)
        histogram(nulls{k}, 30, 'FaceColor', [0.7 0.7 0.7], 'EdgeColor', 'none')
        hold on
        xline(vals{k}, 'r-', 'LineWidth', 2)
        xlim([0 1.1*max([nulls{k}; vals{k}])]) % make sure the data line is visible
        xlabel(statNames{k})
        ylabel('# shuffles')
        if k == 2
            title({sprintf('R2 = %.3f, p = %.3g', vals{k}, ps(k)), ...
                sprintf('axis = %.0f deg (0 = min/max, 90 = acc./dec.)', rad2deg(ph.axis))})
        else
            title(sprintf('R1 = %.3f, p = %.3g', vals{k}, ps(k)))
        end
        fixTicks
    end

    subplot(2, 3, 6)
    fr = [ph.fracMin ph.fracMax];
    fr_null = [ph.fracMin_null ph.fracMax_null];
    bar(1:2, fr, 0.5, 'FaceColor', 'k')
    hold on
    errorbar(1:2, mean(fr_null), mean(fr_null) - prctile(fr_null, 2.5), prctile(fr_null, 97.5) - mean(fr_null), ...
        'o', 'Color', [0.5 0.5 0.5], 'MarkerFaceColor', [0.5 0.5 0.5], 'LineWidth', 1.5)
    xlim([0.4 2.6])
    xticks(1:2)
    xticklabels({'near hand min', 'near hand max'})
    ylabel('Fraction of neural turns')
    title({sprintf('min: p = %.3g, max: p = %.3g', ph.p_fracMin, ph.p_fracMax), 'grey: null mean and 95%'})
    fixTicks

    subtitle('Neural turns vs the hand speed cycle');
    annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle', 'none');
    saveFigure(gcf, data, 'neuralTurns_handPhase')
end
