%% ANALYSIS_NEURALVSHANDTURNS - are hand turns and neural turns synchronized?
%
% Turns are the minima of hand speed / neural speed (see getNeuralTurns).
% Loads data/<session>/<session>_gpfa.mat and plots:
% - distribution of the intervals between consecutive turns, and their
%   mean per trial (neural vs hand)
% - neural states (prep subspace) at the hand turns, with the IC manifold
% - number of hand vs neural turns per trial
% - lag_HandVSNeural_turn : probability of a hand turn at lag t given a
%   neural turn at 0, vs a null distribution where the hand turns are taken
%   from other trials (trials circularly shifted by 1..nBootstrap)
% The last figure is saved in figs/<session>/neural/decoding/ (if savefig).

ccc;
cfg = v4a_config();

%% Parameters
sessions = {'j210702-land'}; % e.g. cfg.sessions
savefig = 0;

%% Run every session
for iSession = 1:length(sessions)
    session = sessions{iSession};
    data = loadSession(session, 'gpfa');
    data = initFigureOutput(data, session, 'neural/decoding', savefig);

    neural_turnId = data.neural_turnId_singleTrial;
    hand_turnId = data.hand_turnId_singleTrial;

    % Lag of the hand turns relative to the neural turns: data and null
    res = compute_delay(data, neural_turnId, hand_turnId);
    counts_delay = histcounts(res.hand_turnDelay_all, res.lag_peri_turn, "Normalization", "probability");
    counts_delay_null = [];
    for iBoot = 1:data.nBootstrap
        hand_turnId_shuffled = circshift(hand_turnId, iBoot, 1); % hand turns of other trials
        boot = compute_delay(data, neural_turnId, hand_turnId_shuffled);
        counts_delay_null(iBoot, :) = histcounts(boot.hand_turnDelay_all, res.lag_peri_turn, "Normalization", "probability");
    end

    plotInterTurnIntervals(data, neural_turnId, hand_turnId)
    plotNeuralStatesAtHandTurns(data, hand_turnId)
    plotTurnCounts(neural_turnId, hand_turnId)
    plotTurnDelay(data, res.lag_peri_turn, counts_delay, counts_delay_null)
end

disp('Done.')

%% Local functions

function plotInterTurnIntervals(data, neural_turnId, hand_turnId)
% Distribution of the intervals between consecutive turns (all trials),
% and mean interval per trial (neural vs hand)
    neural_intervals_all = [];
    hand_intervals_all = [];
    for iTrial = 1:data.nTrial
        neural_intervals = diff(data.neural_t(neural_turnId(iTrial, :)));
        hand_intervals = diff(data.neural_t(hand_turnId(iTrial, :)));
        neural_intervals_all = [neural_intervals_all; neural_intervals];
        hand_intervals_all = [hand_intervals_all; hand_intervals];
        mean_neural_interval(iTrial) = mean(neural_intervals);
        mean_hand_interval(iTrial) = mean(hand_intervals);
    end
    figure;
    histogram(neural_intervals_all, 0:0.02:0.8)
    hold on
    histogram(hand_intervals_all, 0:0.02:0.8)
    figure;
    plot(mean_neural_interval, mean_hand_interval, 'k.')
end

function plotNeuralStatesAtHandTurns(data, hand_turnId)
% Neural states (prep subspace) at the hand turns after 300 ms, with the
% center-out IC manifold
    figure;
    for iTrial = 1:data.nTrial
        ind_turn = find(hand_turnId(iTrial, :));
        ind_turn(data.neural_t(ind_turn) < 0.3) = [];
        scatter(data.proj2D_singletrial_state(ind_turn, 1, iTrial), ...
                data.proj2D_singletrial_state(ind_turn, 2, iTrial), ...
                10, 'k', 'filled')
        hold on
    end
    hold on
    plot(data.manifold_centerout(:, 1), data.manifold_centerout(:, 2), 'k-', 'LineWidth', 2)
end

function plotTurnCounts(neural_turnId, hand_turnId)
% 2D histogram of the number of hand vs neural turns per trial, with the
% identity (black) and y = 2x (red) lines
    nHandTurn = sum(logical(hand_turnId), 2);
    nNeuralTurn = sum(logical(neural_turnId), 2);
    [rho, pval] = corr(nHandTurn, nNeuralTurn);
    figure;
    N = histcounts2(nHandTurn, nNeuralTurn, 0:30, 0:30);
    imagesc(N')
    set(gca, 'YDir', 'normal')
    hold on
    h = refline(1, 0);
    h.Color = 'k';
    hold on
    h = refline(2, 0);
    h.Color = 'r';
    axis([1 30 1 30])
    xlabel('# of hand turns')
    ylabel('# of neural turns')
    title(['\rho = ' num2str(rho) ', p = ' num2str(pval)])
    fixTicks;
end

function plotTurnDelay(data, lag_peri_turn, counts_delay, counts_delay_null)
% P(hand turn at lag t | neural turn at 0): data vs null (2nd smallest to
% 2nd largest null value)
    figure;
    x = (lag_peri_turn(1:end-1) + lag_peri_turn(2:end))/2; % bin centers
    [null_low, null_high] = bootstrapBounds(counts_delay_null, 1, 2);
    plot(x, counts_delay, 'k-', 'LineWidth', 1)
    hold on
    ciplot(null_low, null_high, x, 'k')
    legend('Data', 'Null', 'Location', 'northwest')
    hold on
    xline(0, 'k--', 'HandleVisibility', 'off')
    hold on
    M = ceil(max(counts_delay)*100)/100;
    axis([-0.35 0.35 0 M])
    xlabel('Lag (s)')
    ylabel('Proba.')
    title('Probability of hand turn | neural turn @ t=0')
    fixTicks
    annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle', 'none');
    saveFigure(gcf, data, 'lag_HandVSNeural_turn')
end

function out = compute_delay(data, neural_turnId, hand_turnId)
% For every neural turn (not too close to the trial edges), the lag of the
% closest hand turn within +/-400 ms.
% OUTPUT: out.hand_turnDelay_all [nPair x 1] lags (s, > 0 if the hand turn
% follows the neural turn), out.lag_peri_turn lag bins
    
    win_peri_turn = [-0.4 0.4]; % in s
    win_peri_turn_bins = win_peri_turn/data.neural_wbin; % neural bins
    lag_peri_turn = win_peri_turn(1):data.neural_wbin:win_peri_turn(2);
     
    hand_turnDelay_all = [];
    for iTrial = 1:data.nTrial
        ind_neural_turns = find(neural_turnId(iTrial, :));
        % crop indices so that we're sure we can look in the window around
        % the index without going out of bounds
        ind_neural_turns(ind_neural_turns+win_peri_turn_bins(1)<=0) = [];
        ind_neural_turns(ind_neural_turns+win_peri_turn_bins(2)>length(data.neural_t)) = [];
        if ~isempty(ind_neural_turns)
            for ind_neural_turn = ind_neural_turns
                local_hand_turnIds = hand_turnId(iTrial, (ind_neural_turn+win_peri_turn_bins(1)):(ind_neural_turn+win_peri_turn_bins(2)));
                ind_potential_hand_turns = find(local_hand_turnIds);
                if ~isempty(ind_potential_hand_turns)
                    [~, ind_min_delay] =  min(abs(lag_peri_turn(ind_potential_hand_turns))); % find the hand turn closest to the neural turn
                    hand_turnDelay_all = [hand_turnDelay_all; lag_peri_turn(ind_potential_hand_turns(ind_min_delay))];
                end
                
            end
        end
    end

    out.hand_turnDelay_all = hand_turnDelay_all;
    out.lag_peri_turn = lag_peri_turn;

end
