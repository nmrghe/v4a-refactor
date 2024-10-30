% Clear workspace
ccc;

% Load session of interest
sessions = ...
    {...
    'j210702-land'
    'y180911-land'
    'y180410-codraw'
    'j210805-codraw'
    };

savefig = 0;

nSession = length(sessions);
for iSession = 1:nSession

    disp(['Plotting session #' num2str(iSession) ' of ' num2str(nSession)])

    session = sessions{iSession};
    load(['../data/' session '/' session '_behavior.mat'])

    
    % Setup everything for saving the figures
    data.savepath = ['../figs/' session '/behavior/'];
    data.savefig = savefig;
    if ~exist(data.savepath, 'dir') && data.savefig
        mkdir(data.savepath)
        mkdir([data.savepath '/vectorized'])
    end 
     
    % Plot hand velocity and acceleration on every trial as single pdf
    % This takes a while to run so uncomment only when needed
    showFig = 'off';
    plotHandVelAccel(data, showFig);
    
    % Plot reaction time distributions
    showFig = 'on';
    plotRTdistrib(data, showFig);
    
    % % % Plot hand 2D trajectory for the center-out part only
    % plotHandTraj2D_centerout(data)
    % 
    % % Plot hand 2D trajectory for all conditions separately
    % plotHandTraj2D_perCond(data)
    % 
    % % Plot hand 2D trajectory for all trials separately
    % plotHandTraj2D_perTrial(data)
    
    % % Plot eye position heatmap across all trials
    % plotEyeHeatmap(data)

end

disp('Done.')

%% Plotting functions

function plotEyeHeatmap(data)
% TO be finished
    
    [N, Ex, Ey] = histcounts2(data.eye_x(:, :), data.eye_y(:, :), -20:0.1:20, -20:0.1:20);
    figure;
    imagesc(Ex, Ey, N');
end

function plotHandVelAccel(data, showFig)
    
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

        % save the plots as one single pdf file
        filename = 'hand_vel_accel_per_trial';
        if data.savefig && iTrial==1
            exportgraphics(gcf, [data.savepath filename '.pdf'])
            set(gcf, 'renderer', 'Painters')
            exportgraphics(gcf, [data.savepath 'vectorized/' filename '.pdf'])
        elseif data.savefig && iTrial>1
            exportgraphics(gcf, [data.savepath filename '.pdf'], 'Append', true)
            set(gcf, 'renderer', 'Painters')
            exportgraphics(gcf, [data.savepath 'vectorized/' filename '.pdf'], 'Append', true)
        end

        disp(['Saved trial #' num2str(iTrial)])
    end
    
end

function plotHandTrace(hand_trace, iTrial, data)
    plot(data.behav_t, hand_trace(iTrial, :), 'k-', 'LineWidth', 1)
    hold on
    for iMove = 1:data.nMove % for each submovement
        ind_move = findIndex(data.move_t(iTrial, iMove), data.behav_t);
        plot(data.behav_t(ind_move), hand_trace(iTrial, ind_move), 'ko', 'markerfacecolor', 'w', 'Markersize', 4);
        hold on;
        ind_maxVel = findIndex(data.maxVel_t(iTrial, iMove), data.behav_t);
        plot(data.behav_t(ind_maxVel), hand_trace(iTrial, ind_maxVel), 'k.', 'Markersize', 12);
        hold on;
        ind_maxAccel = findIndex(data.maxAccel_t(iTrial, iMove), data.behav_t);
        plot(data.behav_t(ind_maxAccel), hand_trace(iTrial, ind_maxAccel), 'kx', 'Markersize', 6);
        hold on;
    end
    for iReach = 1:data.nReach+1 % for each reach
        ind_targoff = findIndex(data.targoff_t(iTrial, iReach), data.behav_t);
        plot(data.behav_t(ind_targoff)*ones(size(min(0, min(hand_trace(iTrial, :))):max(hand_trace(iTrial, :)))), min(0, min(hand_trace(iTrial, :))):max(hand_trace(iTrial, :)), 'k--');
        hold on;
        ind_targon = findIndex(data.targon_t(iTrial, iReach), data.behav_t);
        plot(data.behav_t(ind_targon)*ones(size(min(0, min(hand_trace(iTrial, :))):max(hand_trace(iTrial, :)))), min(0, min(hand_trace(iTrial, :))):max(hand_trace(iTrial, :)), 'k-');
        hold on;
    end
    xlabel(['Time from ' data.start_label ' (s)'])
    title(['Trial ' num2str(iTrial)])
    fixTicks;
    axis([data.behav_t(1) data.behav_t(end) min(0, min(hand_trace(iTrial, :))) max(hand_trace(iTrial, :))])
end

function plotRTdistrib(data, showFig)
    
    figure('Visible', showFig);
    cmap_grey = brewermap(data.nMove, 'set1');
    for iMove = 1:data.nMove
        mean_RT(iMove) = nanmean(data.RT(:, iMove)*1e3);
        leg{iMove} = ['Move ' num2str(iMove) ': mean RT = ' num2str(floor(mean_RT(iMove))) ' ms'];
        h = histogram(data.RT(:, iMove)*1e3, -100:25:600, 'FaceColor', cmap_grey(iMove, :), 'DisplayName', leg{iMove}); 
        hold on; 
        m(iMove) = max(h.BinCounts)+5;
    end
    legend(leg)
    legend('boxoff', 'FontSize', 6)
    for iMove = 1:data.nMove
        scatter(mean_RT(iMove), max(m), 80, 'v', 'MarkerFaceColor', cmap_grey(iMove, :), 'HandleVisibility', 'off');
        hold on
    end
    hold off;
    xlim([-100 600])
    xlabel('RT (ms)')
    ylabel('# Trials')
    fixTicks;
    title(data.fname);
    fixTicks;
    
    % save the plots as a pdf file
    filename = 'RT_distribution';
    if data.savefig
        exportgraphics(gcf, [data.savepath filename '.pdf'])
        set(gcf, 'renderer', 'Painters')
        exportgraphics(gcf, [data.savepath 'vectorized/' filename '.pdf'])
    end

end

function plotHandTraj2D_centerout(data)
    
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
    if data.savefig
        exportgraphics(gcf, [data.savepath filename '.pdf'])
        set(gcf, 'renderer', 'Painters')
        exportgraphics(gcf, [data.savepath 'vectorized/' filename '.pdf'])
    end

end

function plotHandTraj2D_perCond(data)
    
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
    if data.savefig
        exportgraphics(gcf, [data.savepath filename '.pdf'])
        set(gcf, 'renderer', 'Painters')
        exportgraphics(gcf, [data.savepath 'vectorized/' filename '.pdf'])
    end

end

function plotHandTraj2D_perTrial(data)
    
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
        if data.savefig && iPlot==1
            exportgraphics(gcf, [data.savepath filename '.pdf'])
            set(gcf, 'renderer', 'Painters')
            exportgraphics(gcf, [data.savepath 'vectorized/' filename '.pdf'])
        elseif data.savefig && iPlot>1
            exportgraphics(gcf, [data.savepath filename '.pdf'], 'Append', true)
            set(gcf, 'renderer', 'Painters')
            exportgraphics(gcf, [data.savepath 'vectorized/' filename '.pdf'], 'Append', true)
        end

        disp(['Saved trials #' num2str(((iPlot-1)*nTrialPerPlot + 1)) '-' num2str((iPlot*nTrialPerPlot))])
    end
    
end
