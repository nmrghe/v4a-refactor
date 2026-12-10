%% PLOT_BEHAVIOR - descriptive figures of the behavior of every session
%
% Loads data/<session>/<session>_behavior.mat and plots the figures
% selected below. Figures are saved in figs/<session>/behavior/ (if savefig).
%
% Available figures (set to true to produce them):
% - handVelAccel   : hand speed and acceleration of every trial with movement
%                    onset (o), peak speed (.), peak acceleration (x) and
%                    target on (-) / off (--) times (one pdf page per trial)
% - RTdistrib      : distribution of reaction times for every movement
% - eyeHeatmap     : 2D histogram of eye positions across all trials
% - hand2D_centerout : hand paths of the center-out reaches (+ condition averages)
% - hand2D_perCond : hand paths of all reaches, one panel per condition
% - hand2D_perTrial: hand path of every trial (64 trials per page)
% - hand2Dseg_perTrial: same, with the path cut into segments at the hand
%                    speed minima (getHandSegments; segMinProminence > 0
%                    ignores the small dips, e.g. at rest); segment k of every trial
%                    has the same color, from dark blue (first segment) to
%                    yellow (last), so trials can be compared

ccc;
cfg = v4a_config();

%% Parameters
sessions = cfg.sessions; % default list, see utils/v4a_config.m
savefig = 1;

plots.handVelAccel = false;      showFig_handVelAccel = 'off';
plots.RTdistrib = false;         showFig_RTdistrib = 'off';
plots.eyeHeatmap = false;
plots.hand2D_centerout = false;
plots.hand2D_perCond = false;
plots.hand2D_perTrial = false;
plots.hand2Dseg_perTrial = true; segMinProminence = 0; % cm/s, smallest speed dip that cuts a segment (0 = all minima, as hand_turnId_singleTrial)

%% Plot every session
nSession = length(sessions);
for iSession = 1:nSession
    disp(['Plotting session #' num2str(iSession) ' of ' num2str(nSession)])
    session = sessions{iSession};
    data = loadSession(session, 'behavior');
    data = initFigureOutput(data, session, 'behavior', savefig);

    if plots.handVelAccel,     plotHandVelAccel(data, showFig_handVelAccel); end
    if plots.RTdistrib,        plotRTdistrib(data, showFig_RTdistrib); end
    if plots.hand2D_centerout, plotHandTraj2D_centerout(data); end
    if plots.hand2D_perCond,   plotHandTraj2D_perCond(data); end
    if plots.hand2D_perTrial,  plotHandTraj2D_perTrial(data); end
    if plots.hand2Dseg_perTrial
        data = getHandSegments(data, 'MinProminence', segMinProminence);
        plotHandSeg2D_perTrial(data);
    end
    if plots.eyeHeatmap,       plotEyeHeatmap(data); end
end

disp('Done.')

%% Local functions

function plotEyeHeatmap(data)
% 2D histogram of the eye positions of all trials (work in progress)
    [N, Ex, Ey] = histcounts2(data.eye_x(:, :), data.eye_y(:, :), -20:0.1:20, -20:0.1:20);
    figure;
    imagesc(Ex, Ey, N');
end

function plotHandVelAccel(data, showFig)
% One figure (pdf page) per trial: hand speed (top) and acceleration (bottom)
    for iTrial = 1:data.nTrial
        figure('Visible', showFig);
        subplot(2, 1, 1)
        plotHandTrace(data.hand_vel, iTrial, data);
        ylabel('Hand vel. (cm/s)');
        fixTicks
        subplot(2, 1, 2)
        plotHandTrace(data.hand_accel, iTrial, data);
        ylabel('Hand accel. (cm/s^2)');
        fixTicks
        subtitle(data.fname);
        fixTicks

        saveFigure(gcf, data, 'hand_vel_accel_per_trial', iTrial>1)
        disp(['Saved trial #' num2str(iTrial)])
    end
end

function plotHandTrace(hand_trace, iTrial, data)
% Time course of a hand signal on one trial, with the movement events
% (onset o, peak speed ., peak acceleration x) and the target onsets (-)
% and offsets (--)
    trace = hand_trace(iTrial, :);
    yRange = [min(0, min(trace)) max(trace)];

    plot(data.behav_t, trace, 'k-', 'LineWidth', 1)
    hold on
    for iMove = 1:data.nMove
        ind_move = findIndex(data.move_t(iTrial, iMove), data.behav_t);
        plot(data.behav_t(ind_move), trace(ind_move), 'ko', 'markerfacecolor', 'w', 'Markersize', 4);
        hold on;
        ind_maxVel = findIndex(data.maxVel_t(iTrial, iMove), data.behav_t);
        plot(data.behav_t(ind_maxVel), trace(ind_maxVel), 'k.', 'Markersize', 12);
        hold on;
        ind_maxAccel = findIndex(data.maxAccel_t(iTrial, iMove), data.behav_t);
        plot(data.behav_t(ind_maxAccel), trace(ind_maxAccel), 'kx', 'Markersize', 6);
        hold on;
    end
    for iReach = 1:data.nReach+1
        plotVerticalLine(data.behav_t(findIndex(data.targoff_t(iTrial, iReach), data.behav_t)), yRange, 'k--');
        plotVerticalLine(data.behav_t(findIndex(data.targon_t(iTrial, iReach), data.behav_t)), yRange, 'k-');
    end
    xlabel(['Time from ' data.start_label ' (s)'])
    title(['Trial ' num2str(iTrial)])
    fixTicks;
    axis([data.behav_t(1) data.behav_t(end) yRange])
end

function plotRTdistrib(data, showFig)
% Histogram of the RTs of every movement, with the mean RT (triangle)
    figure('Visible', showFig);
    colors = brewermap(data.nMove, 'set1');
    for iMove = 1:data.nMove
        mean_RT(iMove) = nanmean(data.RT(:, iMove)*1e3);
        leg{iMove} = ['Move ' num2str(iMove) ': mean RT = ' num2str(floor(mean_RT(iMove))) ' ms'];
        h = histogram(data.RT(:, iMove)*1e3, -100:25:600, 'FaceColor', colors(iMove, :), 'DisplayName', leg{iMove});
        hold on;
        m(iMove) = max(h.BinCounts)+5;
    end
    legend(leg)
    legend('boxoff', 'FontSize', 6)
    for iMove = 1:data.nMove
        scatter(mean_RT(iMove), max(m), 80, 'v', 'MarkerFaceColor', colors(iMove, :), 'HandleVisibility', 'off');
        hold on
    end
    hold off;
    xlim([-100 600])
    xlabel('RT (ms)')
    ylabel('# Trials')
    fixTicks;
    title(data.fname);
    fixTicks;

    saveFigure(gcf, data, 'RT_distribution')
end

function plotHandTraj2D_centerout(data)
% Hand paths of the center-out reaches (trials < 1 s), with the
% condition averages in bold
    
    figure;
    for iTrial = 1:data.nTrial
        if data.targreached_t(iTrial, 2)<1 % exclude very long trials (>1s)
            t_start(iTrial) = data.targon_t(iTrial, 2); % from target on
            t_stop(iTrial) = data.targreached_t(iTrial, 2)+0.05; % up to target reached + buffer
            ind_start = findIndex(t_start(iTrial), data.behav_t);
            ind_stop = findIndex(t_stop(iTrial), data.behav_t); 
            plot(data.hand_x(iTrial, ind_start:ind_stop)-data.target_x(1), ...
                data.hand_y(iTrial, ind_start:ind_stop)-data.target_y(1), ...
                'color', [data.cmap(data.cond(iTrial), :) 0.5], 'linewidth', 0.2)
            hold on
        else
            t_start(iTrial) = nan;
            t_stop(iTrial) = nan;
        end
    end
    for iCond = 1:data.nCond
        mean_t_start = nanmean(t_start(data.cond==iCond));
        mean_t_stop = nanmean(t_stop(data.cond==iCond));
        ind_start = findIndex(mean_t_start, data.behav_t);
        ind_stop = findIndex(mean_t_stop, data.behav_t);
        plot(mean(data.hand_x(data.cond==iCond, ind_start:ind_stop), 1)-data.target_x(1), ...
            mean(data.hand_y(data.cond==iCond, ind_start:ind_stop), 1)-data.target_y(1), ...
            'color', data.cmap(iCond, :), 'linewidth', 3)
        hold on
    end
    plotTarget(data, 'centered');
    axis([min(data.target_x-data.target_x(1))-data.target_rlogic(1) ...
        max(data.target_x-data.target_x(1))+data.target_rlogic(1) ...
        min(data.target_y-data.target_y(1))-data.target_rlogic(1) ...
        max(data.target_y-data.target_y(1))+data.target_rlogic(1)])
    axis('equal');
    xticks(-10:1:10); yticks(-10:1:10);
    xlabel('Hand x (cm)')
    ylabel('Hand y (cm)')
    fixTicks
    subtitle(data.fname);
    fixTicks

    % save the plots as a pdf file
    filename = 'hand2Dtraj_centerout';
    saveFigure(gcf, data, filename)

end

function plotHandTraj2D_perCond(data)
% Hand paths of all the reaches of every trial, one panel per condition
    
    fig_fullscreen('landscape')
    for iCond = 1:data.nCond
        subplot(2, data.nCond/2, iCond)
        idTrial = data.cond==iCond;
        ind_targoff = findIndex(0, data.behav_t);
        plot(data.hand_x(idTrial, ind_targoff:end)'-data.target_x(1), ...
            data.hand_y(idTrial, ind_targoff:end)'-data.target_y(1), ...
            'color', [data.cmap(iCond, :) 1], 'linewidth', 0.3)
        hold on
        plotTarget(data, 'centered');
        hold off
        axis([min(data.target_x-data.target_x(1))-2*data.target_rlogic(1) ...
            max(data.target_x-data.target_x(1))+2*data.target_rlogic(1) ...
            min(data.target_y-data.target_y(1))-2*data.target_rlogic(1) ...
            max(data.target_y-data.target_y(1))+2*data.target_rlogic(1)])
        axis('equal');
        xticks(-10:2:10); yticks(-10:2:10);
        xlabel('Hand x (cm)')
        ylabel('Hand y (cm)')
        fixTicks
    end
    subtitle(data.fname);
    fixTicks
    tightfig;

    % save the plots as a pdf file
    filename = 'hand2Dtraj_perCond';
    saveFigure(gcf, data, filename)

end

function plotHandTraj2D_perTrial(data)
% Hand path of every trial (8 x 8 trials per page), with the positions
% at target 1 offset and when each target is reached
    
    nTrialPerPlot = 8^2;
    for iPlot = 1:ceil(data.nTrial/nTrialPerPlot)
        fig_fullscreen;
        for iTrial = ((iPlot-1)*nTrialPerPlot + 1) : iPlot*nTrialPerPlot
            if iTrial > data.nTrial
                break
            end
            subplot(sqrt(nTrialPerPlot), sqrt(nTrialPerPlot), mod(iTrial-1, nTrialPerPlot)+1)
            ind_central_targoff = findIndex(data.targoff_t(iTrial, 1), data.behav_t);
            ind_lastperiph_targreached = findIndex(data.targreached_t(iTrial, data.nReach+1), data.behav_t);
            plot(data.hand_x(iTrial, ind_central_targoff:ind_lastperiph_targreached)'-data.target_x(1), ...
            data.hand_y(iTrial, ind_central_targoff:ind_lastperiph_targreached)'-data.target_y(1), ...
            'color', [data.cmap(data.cond(iTrial), :) 1], 'linewidth', 1.5)
            hold on
            plot(data.hand_x(iTrial, ind_central_targoff)-data.target_x(1), ...
                data.hand_y(iTrial, ind_central_targoff)-data.target_y(1), ...
                'k.', 'markersize', 12)
            hold on
            for iReach = 2:data.nReach+1
                ind_targreached = findIndex(data.targreached_t(iTrial, iReach), data.behav_t);
                plot(data.hand_x(iTrial, ind_targreached)-data.target_x(1), ...
                    data.hand_y(iTrial, ind_targreached)-data.target_y(1), ...
                    'k.', 'markersize', 12)
                hold on
            end
            plotTarget(data, 'centered');
            hold off
            axis([min(data.target_x-data.target_x(1))-2*data.target_rlogic(1) ...
                max(data.target_x-data.target_x(1))+2*data.target_rlogic(1) ...
                min(data.target_y-data.target_y(1))-2*data.target_rlogic(1) ...
                max(data.target_y-data.target_y(1))+2*data.target_rlogic(1)])
            axis('equal');
            set(gca,'XTick',[]);
            set(gca,'YTick',[]);
            title(['Trial ' num2str(iTrial) ' - ' sprintf('%d', data.target_pos(data.target_seq(iTrial, :)))]);
        end
        subtitle(data.fname);
        fixTicks
        tightfig;
        
        % save the plots as one single pdf file
        filename = 'hand2Dtraj_perTrial';
        saveFigure(gcf, data, filename, iPlot>1)

        disp(['Saved trials #' num2str(((iPlot-1)*nTrialPerPlot + 1)) '-' num2str((iPlot*nTrialPerPlot))])
    end
    
end

function plotHandSeg2D_perTrial(data)
% Hand path of every trial (8 x 8 trials per page), cut into segments at
% the hand speed minima (data.handSeg, see getHandSegments). Segment k has
% the k-th color of a gradient (parula) shared by all the trials of the
% session, from the first segment (dark blue) to the largest number of
% segments in the session (yellow); black dots mark the hand turns.

    nSegMax = max(data.handSeg.nSeg);
    if isempty(nSegMax) || isnan(nSegMax)
        warning('No hand segments to plot.')
        return
    end
    cmap = parula(max(nSegMax, 2));
    nTrialPerPlot = 8^2;
    for iPlot = 1:ceil(data.nTrial/nTrialPerPlot)
        fig_fullscreen;
        for iTrial = ((iPlot-1)*nTrialPerPlot + 1) : iPlot*nTrialPerPlot
            if iTrial > data.nTrial
                break
            end
            ax = subplot(sqrt(nTrialPerPlot), sqrt(nTrialPerPlot), mod(iTrial-1, nTrialPerPlot)+1);
            bounds = data.handSeg.bounds{iTrial};
            for iSeg = 1:length(bounds)-1
                ind1 = findIndex(bounds(iSeg), data.behav_t);
                ind2 = findIndex(bounds(iSeg+1), data.behav_t);
                plot(data.hand_x(iTrial, ind1:ind2)-data.target_x(1), ...
                    data.hand_y(iTrial, ind1:ind2)-data.target_y(1), ...
                    'color', cmap(iSeg, :), 'linewidth', 1.5)
                hold on
            end
            for tTurn = data.handSeg.turn_t{iTrial}
                ind = findIndex(tTurn, data.behav_t);
                plot(data.hand_x(iTrial, ind)-data.target_x(1), data.hand_y(iTrial, ind)-data.target_y(1), ...
                    'k.', 'markersize', 8)
                hold on
            end
            plotTarget(data, 'centered');
            hold off
            axis([min(data.target_x-data.target_x(1))-2*data.target_rlogic(1) ...
                max(data.target_x-data.target_x(1))+2*data.target_rlogic(1) ...
                min(data.target_y-data.target_y(1))-2*data.target_rlogic(1) ...
                max(data.target_y-data.target_y(1))+2*data.target_rlogic(1)])
            axis('equal');
            set(gca,'XTick',[]);
            set(gca,'YTick',[]);
            title(sprintf('Trial %d - %d seg.', iTrial, length(bounds)-1));
        end
        subtitle(sprintf('%s - color = segment number (1 to %d), cut at hand speed minima', data.fname, nSegMax));
        fixTicks
        tightfig;

        % color scale of the segment numbers, on the right of the page
        colormap(ax, cmap);
        caxis(ax, [0.5 size(cmap, 1)+0.5]);
        axPos = get(ax, 'Position');
        cb = colorbar(ax);
        set(cb, 'Position', [0.965 0.3 0.01 0.4]);
        set(ax, 'Position', axPos); % the colorbar must not shrink the last panel
        set(cb, 'Ticks', unique(round(linspace(1, size(cmap, 1), min(size(cmap, 1), 8)))));
        ylabel(cb, 'Segment #');

        % save the plots as one single pdf file
        saveFigure(gcf, data, 'hand2Dseg_perTrial', iPlot>1)
        disp(['Saved trials #' num2str(((iPlot-1)*nTrialPerPlot + 1)) '-' num2str((iPlot*nTrialPerPlot))])
    end

end
