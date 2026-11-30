%% ANALYSIS_MISSEDTARGETS - "error trials": the hand stopped near a target
% without reaching it, and had to go back to it
%
% Loads data/<session>/<session>_behavior.mat (or _gpfa.mat) and detects
% the misses of every trial with getMissedTargets (see its header for the
% definition and the parameters below). Figures (saved in
% figs/<session>/behavior/missedTargets/ if savefig):
% - missedTargets_perTrial : hand path of every trial (8 x 8 = 64 trials per
%   page, all pages in one pdf, as plotHandTraj2D_perTrial in plot_behavior),
%   from the onset of target 2 to the time the last target is reached.
%   Misses are highlighted: red cross at the hand position of the miss,
%   missed submovement in orange, correction (miss -> target reached) in
%   red, missed target filled. Error trials have a red title.
% - missedTargets_summary : all hand paths with the misses, distance of the
%   misses to the target edge, and proportion of reaches with a miss for
%   every reach of the trial and for every target position.
% The number of error trials of every session is printed at the end.

ccc;
cfg = v4a_config();

%% Parameters
sessions = cfg.sessions; % default list, see utils/v4a_config.m
savefig = 1;
stage = 'behavior';      % 'behavior' or 'gpfa' (both contain the hand data)
missParams = {'SpeedFrac', 0.2, 'MaxDistFactor', 3, 'MinApproach', 1}; % see getMissedTargets
nTrialPerPage = 64;      % trials per pdf page (8 x 8), must be a perfect square
showFig = 'off';         % show the per-trial pages while plotting

plots.perTrial = true;
plots.summary = true;

%% Run every session
summary = cell(length(sessions), 1);
for iSession = 1:length(sessions)
    session = sessions{iSession};
    data = loadSession(session, stage);
    data = initFigureOutput(data, session, 'behavior/missedTargets', savefig);

    data = getMissedTargets(data, missParams{:});

    if plots.perTrial, plotTrialsWithMisses(data, nTrialPerPage, showFig); end
    if plots.summary,  plotMissSummary(data); end

    summary{iSession} = sprintf('%s: %d/%d error trials (%.0f%%), %d misses', session, ...
        sum(data.miss.isError), data.nTrial, 100*mean(data.miss.isError), length(data.miss.trial));
end

fprintf('%s\n', summary{:});
disp('Done.')

%% Local functions

function [ind, t_win] = trialPathIndices(data, iTrial)
% behav_t indices from the onset of target 2 to the time the last target is reached
    t_win = [data.targon_t(iTrial, 2), data.targreached_t(iTrial, data.nReach+1)];
    ind = findIndex(t_win(1), data.behav_t):findIndex(t_win(2), data.behav_t);
end

function plotTrialsWithMisses(data, nTrialPerPage, showFig)
% Hand path of every trial with the misses highlighted (several pages)
    nRow = sqrt(nTrialPerPage);
    x0 = data.target_x(1); y0 = data.target_y(1); % centered on the central target
    r = 2*data.target_rlogic(1);
    axLim = [min(data.target_x-x0)-r max(data.target_x-x0)+r min(data.target_y-y0)-r max(data.target_y-y0)+r];

    nPage = ceil(data.nTrial/nTrialPerPage);
    for iPage = 1:nPage
        f = fig_fullscreen;
        f.Visible = showFig;
        trials = ((iPage-1)*nTrialPerPage + 1):min(iPage*nTrialPerPage, data.nTrial);
        for iTrial = trials
            subplot(nRow, nRow, iTrial - (iPage-1)*nTrialPerPage)
            iMiss = find(data.miss.trial == iTrial)';
            plotTarget(data, 'centered', 'filled', data.miss.target(iMiss));
            hold on
            ind = trialPathIndices(data, iTrial);
            plot(data.hand_x(iTrial, ind)-x0, data.hand_y(iTrial, ind)-y0, 'k-', 'LineWidth', 1)
            hold on
            for k = iMiss
                plotMiss(data, k, x0, y0)
            end
            axis(axLim)
            axis equal
            set(gca, 'XTick', [], 'YTick', []);
            if isempty(iMiss)
                title(['Trial ' num2str(iTrial)], 'FontSize', 7)
            else
                title(['Trial ' num2str(iTrial) ' (' num2str(length(iMiss)) ' miss)'], 'FontSize', 7, 'Color', 'r')
            end
        end
        subtitle([data.fname ' - misses: x, missed submovement: orange, correction: red']);
        tightfig;
        saveFigure(gcf, data, 'missedTargets_perTrial', iPage>1)
        if strcmp(showFig, 'off')
            close(f)
        end
        disp(['Saved trials #' num2str(trials(1)) '-' num2str(trials(end))])
    end
end

function plotMiss(data, k, x0, y0)
% Missed submovement (orange), correction up to the target (red) and miss position (x)
    iTrial = data.miss.trial(k);
    ind_missed = findIndex(data.miss.t_start(k), data.behav_t):findIndex(data.miss.t_miss(k), data.behav_t);
    ind_corr = findIndex(data.miss.t_miss(k), data.behav_t):findIndex(data.miss.t_reached(k), data.behav_t);
    plot(data.hand_x(iTrial, ind_missed)-x0, data.hand_y(iTrial, ind_missed)-y0, '-', 'Color', [1 0.6 0], 'LineWidth', 1.5)
    hold on
    plot(data.hand_x(iTrial, ind_corr)-x0, data.hand_y(iTrial, ind_corr)-y0, 'r-', 'LineWidth', 1.5)
    hold on
    plot(data.miss.x(k)-x0, data.miss.y(k)-y0, 'rx', 'MarkerSize', 8, 'LineWidth', 1.5)
    hold on
end

function plotMissSummary(data)
% All hand paths with the misses, distance of the misses to the target,
% and miss rate per reach and per target position
    m = data.miss;
    x0 = data.target_x(1); y0 = data.target_y(1);
    r = 2*data.target_rlogic(1);
    fig_fullscreen;

    % All paths: correct trials in grey, error trials in black, misses in red
    subplot(2, 3, [1 4])
    for iTrial = [find(~m.isError)' find(m.isError)']
        ind = trialPathIndices(data, iTrial);
        if m.isError(iTrial), c = [0 0 0 0.6]; else, c = [0.6 0.6 0.6 0.3]; end
        plot(data.hand_x(iTrial, ind)-x0, data.hand_y(iTrial, ind)-y0, '-', 'Color', c, 'LineWidth', 0.5)
        hold on
    end
    plotTarget(data, 'centered');
    hold on
    scatter(m.x-x0, m.y-y0, 30, 'r', 'x', 'LineWidth', 1.5)
    axis equal
    axis([min(data.target_x-x0)-r max(data.target_x-x0)+r min(data.target_y-y0)-r max(data.target_y-y0)+r])
    xlabel('Hand x (cm)')
    ylabel('Hand y (cm)')
    title(sprintf('%d/%d error trials (%.0f%%), %d misses', sum(m.isError), data.nTrial, ...
        100*mean(m.isError), length(m.trial)))
    fixTicks

    % Distance of the hand to the target edge at the miss
    subplot(2, 3, 2)
    if ~isempty(m.dist)
        histogram(m.dist, 'FaceColor', 'k')
    end
    xlabel('Hand to target edge at the miss (cm)')
    ylabel('# misses')
    fixTicks

    % Proportion of reaches with a miss, per reach of the trial
    subplot(2, 3, 3)
    nReachTotal = sum(~isnan(data.targreached_t(:, 2:data.nReach+1)), 1); % reaches completed
    missRate_reach = arrayfun(@(iReach) numel(unique(m.trial(m.reach == iReach))), 1:data.nReach) ./ nReachTotal;
    bar(1:data.nReach, missRate_reach, 'FaceColor', 'k')
    xticks(1:data.nReach)
    xlabel('Reach # in the trial')
    ylabel('Reaches with a miss')
    fixTicks

    % ... and per target position
    subplot(2, 3, [5 6])
    [positions, missRate_pos] = missRatePerPosition(data);
    bar(positions, missRate_pos, 'FaceColor', 'k')
    xticks(positions)
    xlabel('Target position (2 = rightmost, then counterclockwise)')
    ylabel('Reaches with a miss')
    fixTicks

    annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle', 'none');
    saveFigure(gcf, data, 'missedTargets_summary')
end

function [positions, missRate] = missRatePerPosition(data)
% Proportion of the reaches to every target position that include a miss
% (position 1 = center, 2 = rightmost, then counterclockwise)
    m = data.miss;
    targets = data.target_seq(:, 2:data.nReach+1);
    positions = unique(data.target_pos(targets(~isnan(targets))));
    positions = positions(:)';
    missRate = zeros(size(positions));
    for k = 1:length(positions)
        targ = find(data.target_pos == positions(k));
        nReach = sum(targets(:) == targ);
        nMissed = size(unique([m.trial(m.target == targ) m.reach(m.target == targ)], 'rows'), 1);
        missRate(k) = nMissed/nReach;
    end
end
