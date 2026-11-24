%% ANALYSIS_HANDVSNEURAL_DIR - lag between the neural direction (read
% out from the IC manifold) and the actual hand direction
%
% Loads data/<session>/<session>_gpfa.mat, compares the neural and hand
% directions of every trial at lags between -lag_max and +lag_max (getOTL)
% and plots the figures selected below. Figures are saved in
% figs/<session>/neural/decoding/ (if savefig).
%
% Available figures (set to true to produce them):
% - correl            : every comparison measure across trials and lags, and
%                       the optimal time lags (correl_HandVSNeural_direction)
% - decodedDirection  : single-trial neural vs hand direction, realigned by
%                       the optimal lag (handVSneuralDirection_realigned_allTrials)
% - warping           : same after dynamic time warping instead of a constant
%                       lag (handVSneuralDirection_warped_allTrials)
% - decodedTrajectory : (work in progress) hand path reconstructed from the
%                       decoded direction

ccc;
cfg = v4a_config();

%% Parameters
sessions = cfg.sessions; % default list, see utils/v4a_config.m
savefig = 1;
lag_max = 1;             % s
showFig = 'off';

plots.correl = true;
plots.decodedDirection = false;
plots.warping = false;
plots.decodedTrajectory = false;   trials_decodedTrajectory = 1;

%% Run every session
for iSession = 1:length(sessions)
    session = sessions{iSession};
    data = loadSession(session, 'gpfa');
    data = initFigureOutput(data, session, 'neural/decoding', savefig);

    % Compare hand and neural direction at multiple lags
    data = getOTL(data, lag_max);

    if plots.correl,            plotCorrel_HandVSNeural(data); end
    if plots.decodedDirection,  plotDecodedDirection_OTL(data, showFig); end
    if plots.warping
        data = computeWarping(data);
        plotWarpedTrajectories(data, showFig);
    end
    if plots.decodedTrajectory, computeDecodedTrajectory(data, trials_decodedTrajectory); end
end

%% Local functions

function plotCorrel_HandVSNeural(data)
% One page per measure of getOTL (data.correl): measure for every trial and
% lag with the OTL (.), distribution of the OTLs, and residual error at the OTL
    
    correls = fieldnames(data.correl);
    nCorrel = length(correls);
    for iCorrel = 1:nCorrel
        correl = correls{iCorrel};
        fig_fullscreen;
        subplot(2, 2, 1)
        imagesc(data.lags, 1:data.nTrial, abs(data.correl.(correl).corr))
        hold on
        plot(data.correl.(correl).OTL, 1:data.nTrial, 'k.')
        xlabel('Lag in s (>0 if neural precedes behavior)')
        ylabel('Trial')
        title(correl(end-3:end))
        fixTicks
        
        subplot(2, 2, 3)
        histogram(data.correl.(correl).OTL, data.lags(1):0.04:data.lags(end), 'FaceColor', 'k')
        hold on
        xline(0, 'Color', 'k', 'LineStyle', '--', 'LineWidth', 1.5);
        hold on
        xlim([data.lags(1) data.lags(end)])
        xlabel('OTL (s)')
        ylabel('# of trials')
        fixTicks

        % Plot the residual error associated with the max rnorm to check if there
        % is a bias or not
        subplot(2, 2, [2 4]) 
        plot(data.correl.(correl).OTL, rad2deg(data.correl.(correl).rmean_OTL), 'k.')
        hold on; xline(0, 'k--'); hold on; yline(0, 'k--')
        axis([data.lags(1) data.lags(end) -180 180])
        xlabel('OTL (s)')
        ylabel('Residual error (deg)')
        fixTicks
        
        annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle', 'none');

        % save the plots as a pdf file
        filename = ['correl_HandVSNeural_direction'];
        saveFigure(gcf, data, filename, iCorrel>1)

    end

    
end

function plotDecodedDirection_OTL(data, showFig)
% One page per trial: neural direction, hand direction, and both realigned
% by the optimal time lag (circ_rnrm measure)
    
    for iTrial = 1:data.nTrial
        id2keep = ~isnan(data.hand_dir(iTrial, :));
        behav_t = data.behav_t(id2keep);
        ind_neural_start = findIndex(behav_t(1), data.neural_t);
        ind_neural_end = findIndex(behav_t(end), data.neural_t);
        neural_t = data.neural_t(ind_neural_start:ind_neural_end);
        OTL = data.correl.circ_rnrm.OTL(iTrial); % optimal time lag (s)
        rmean_OTL = rad2deg(data.correl.circ_rnrm.rmean_OTL(iTrial));

        f=fig_fullscreen;
        f.Visible = showFig;

        subplot(3, 1, 1)
        plot(neural_t, wrapTo360(data.neural_dir(ind_neural_start:ind_neural_end, iTrial)), 'k-');
        xlim([data.behav_t(1) data.behav_t(end)])
        ylim([0 360])
        ylabel('Neural direction (°)')
        fixTicks
    
        subplot(3, 1, 2)
        plot(behav_t, wrapTo360(data.hand_dir(iTrial, id2keep)), 'b-');
        xlim([data.behav_t(1) data.behav_t(end)])
        ylim([0 360])
        ylabel('Hand direction (°)')
        fixTicks
    
        subplot(3, 1, 3)
        plot(behav_t, wrapTo360(data.hand_dir(iTrial, id2keep)), 'b-');
        hold on
        plot(neural_t+OTL, wrapTo360(data.neural_dir(ind_neural_start:ind_neural_end, iTrial)), 'k--');
        xlim([data.behav_t(1) data.behav_t(end)])
        ylim([0 360])
        ylabel('Direction (°)')
        xlabel('Time from Target 1 onset (s)')
        title(['Mean error = ' num2str(round(rmean_OTL, 1)) ' deg, lag = ' num2str(OTL) ' s'])
        fixTicks
        subtitle(['Trial ' num2str(iTrial)]);
        fixTicks
        annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle', 'none');

        tightfig;
        
        % save the plots as one single pdf file
        filename = 'handVSneuralDirection_realigned_allTrials';
        saveFigure(gcf, data, filename, iTrial>1)

        if strcmp(showFig, 'off')
            close(f)
        end

        disp(['Saved Trial #' num2str(iTrial)])

    end

    disp('Done.')

end

function data = computeWarping(data)
% Dynamic time warping (DTW) between the hand direction and the neural
% direction of every trial, from 40 ms after target 2 onset to the time
% the last target is reached.
% ADDS DTW.dist(iTrial), DTW.behav_t{iTrial} and DTW.neural_t{iTrial} (matched time points)
    
    for iTrial = 1:data.nTrial
        
        t_start = data.targon_t(iTrial, 2)+0.04;
        t_stop = data.targreached_t(iTrial, data.nReach+1);
        ind_t_start_behav = findIndex(t_start, data.behav_t);
        ind_t_stop_behav = findIndex(t_stop, data.behav_t);
        ind_t_start_neural = findIndex(t_start, data.neural_t);
        ind_t_stop_neural = findIndex(t_stop, data.neural_t);

        hand_dir = wrapTo360(data.hand_dir(iTrial, ind_t_start_behav:ind_t_stop_behav));
        behav_t = data.behav_t(ind_t_start_behav:ind_t_stop_behav);
        neural_dir = wrapTo360(data.neural_dir(ind_t_start_neural:ind_t_stop_neural, iTrial));
        neural_t = data.neural_t(ind_t_start_neural:ind_t_stop_neural);
        hand_dir_interp = interp1(behav_t, hand_dir, neural_t , 'spline');

        [dist, ix, iy] = dtw(hand_dir_interp, neural_dir);
        data.DTW.dist(iTrial) = dist;
        data.DTW.behav_t{iTrial} = neural_t(ix);
        data.DTW.neural_t{iTrial} = neural_t(iy);

    end

end

function plotWarpedTrajectories(data, showFig)
% Results of computeWarping: lag profile of all trials, then one page per
% trial with the warped directions, the lag profile, and the decoding
% error / lag along the hand path
    
    figure;
    axis([-0.1 4 -0.5 0.5])
    yline(0, 'k--', 'LineWidth', 1.5)
    hold on
    for iTrial=1:data.nTrial
        plot(data.DTW.behav_t{iTrial}, data.DTW.behav_t{iTrial}-data.DTW.neural_t{iTrial}, '-', 'Color', [0 0 0 0.2])
        hold on
    end
    xlabel('Time in behavior (s)')
    ylabel('Time in neural (s)')
    fixTicks

    cmap = flip(brewermap(180, 'RdYlGn'));
    win_delay = -0.5:0.02:0.5;
    cmap_delay = brewermap(length(win_delay), 'RdYlBu');

    for iTrial = 1:data.nTrial
        ind_behav_t = findIndex(data.DTW.behav_t{iTrial}', data.behav_t');
        ind_neural_t = findIndex(data.DTW.neural_t{iTrial}', data.neural_t);
        neural_dir = data.neural_dir(ind_neural_t, iTrial);
        hand_dir =  data.hand_dir(iTrial, ind_behav_t)';
        neural_dir_deg = wrapTo360(neural_dir);
        hand_dir_deg =  wrapTo360(hand_dir);
        
        f=fig_fullscreen;
        f.Visible = showFig;
    
        subplot(2, 2, 1)
        plot(data.behav_t(ind_behav_t), hand_dir_deg, 'k-');
        hold on
        plot(data.behav_t(ind_behav_t), neural_dir_deg, 'k--');
        legend('actual', 'decoded (warped)')       
        xlim([0 data.neural_t(ind_neural_t(end))])
        ylim([0 360])
        ylabel('Direction (°)')
        xlabel('Time from Target 1 onset (s)')
        title('Realigned hand/neural directions')
        fixTicks
        subtitle(['Trial ' num2str(iTrial)]);
        fixTicks
    
        subplot(2, 2, 3)
        delay = (data.behav_t(ind_behav_t)'-data.neural_t(ind_neural_t));
        ind_delay = findIndex(delay', win_delay');
        plot(data.DTW.behav_t{iTrial}, data.DTW.behav_t{iTrial}-data.DTW.neural_t{iTrial}, 'k-')
        axis([0 data.neural_t(ind_neural_t(end)) -0.5 0.5])
        hold on
        yline(0, 'k--');
        xlabel('Time from Target 1 onset (s)')
        ylabel('Lag in sec (>0 if behavior lags neural)')
        title('Lag profile')
        fixTicks        

        ax1 = subplot(2, 2, 2);
        hand_x = data.hand_x(iTrial, ind_behav_t);
        hand_y = data.hand_y(iTrial, ind_behav_t);
        mismatch = floor(abs(wrapTo180(neural_dir-hand_dir))); % between 0 and 179
        scatter(hand_x-data.target_x(1), hand_y-data.target_y(1), 30, cmap(mismatch+1, :), 'filled')
        colormap(ax1, cmap);
        c = colorbar;
        clim([0 180])
        c.Label.String = 'Decoding error in deg';
        c.FontSize = 14;
        hold on
        plotTarget(data, 'centered');
        hold off
        axis([min(data.target_x-data.target_x(1))-2*data.target_rlogic(1) ...
            max(data.target_x-data.target_x(1))+2*data.target_rlogic(1) ...
            min(data.target_y-data.target_y(1))-2*data.target_rlogic(1) ...
            max(data.target_y-data.target_y(1))+2*data.target_rlogic(1)])
        axis('equal');
        title('Decoding error between actual and decoded direction')
        fixTicks;
        set(gca,'XTick',[]);
        set(gca,'YTick',[]);

        ax2 = subplot(2, 2, 4);
        scatter(hand_x-data.target_x(1), hand_y-data.target_y(1), 30, cmap_delay(ind_delay, :), 'filled')
        colormap(ax2, cmap_delay);
        c = colorbar;
        clim([win_delay(1) win_delay(end)])
        c.Label.String = 'Lag in sec (>0 if behavior lags neural)';
        c.FontSize = 14;
        hold on
        plotTarget(data, 'centered');
        hold off
        axis([min(data.target_x-data.target_x(1))-2*data.target_rlogic(1) ...
            max(data.target_x-data.target_x(1))+2*data.target_rlogic(1) ...
            min(data.target_y-data.target_y(1))-2*data.target_rlogic(1) ...
            max(data.target_y-data.target_y(1))+2*data.target_rlogic(1)])
        axis('equal');
        set(gca,'XTick',[]);
        set(gca,'YTick',[]);
        title('Lag between behavior and neural direction')
        fixTicks

        subtitle(['Trial ' num2str(iTrial)]);
        fixTicks;

        annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle', 'none');
        
        % save the plots as one single pdf file
        filename = 'handVSneuralDirection_warped_allTrials';
        saveFigure(gcf, data, filename, iTrial>1)

        if strcmp(showFig, 'off')
            close(f)
        end

        disp(['Saved Trial #' num2str(iTrial)])

    end

    disp('Done.')

end

function computeDecodedTrajectory(data, trials)
% Work in progress: reconstruct the hand path of the given trials by
% integrating the hand speed along the decoded (neural) direction, after
% shifting the behavior by the OTL; plots actual (black) vs decoded (red)

    for iTrial = trials

        OTL = data.correl.circ_rnrm.OTL(iTrial);

        t_start = data.targon_t(iTrial, 2)+0.04;
        t_stop = data.targreached_t(iTrial, data.nReach+1)-OTL;
        ind_t_start_neural = findIndex(t_start, data.neural_t);
        ind_t_stop_neural = findIndex(t_stop, data.neural_t);
        
        hand_dir_decoded = data.neural_dir(ind_t_start_neural:ind_t_stop_neural, iTrial);

        % interpolate hand velocity to match the sampling of the neural
        % data
        hand_vel_interp = interp1(data.behav_t, data.hand_vel(iTrial, :), data.neural_t);
        hand_dir_interp = interp1(data.behav_t, data.hand_dir(iTrial, :), data.neural_t);
        hand_x_interp = interp1(data.behav_t, data.hand_x(iTrial, :), data.neural_t);
        hand_y_interp = interp1(data.behav_t, data.hand_y(iTrial, :), data.neural_t);
        hand_pos_interp = [hand_x_interp hand_y_interp];
        
        % Shift behavior by the OTL
        hand_vel_shifted = hand_vel_interp(floor(OTL/data.neural_wbin)+(ind_t_start_neural:ind_t_stop_neural));
        hand_dir_shifted = hand_dir_interp(floor(OTL/data.neural_wbin)+(ind_t_start_neural:ind_t_stop_neural));
        hand_pos_shifted = hand_pos_interp(floor(OTL/data.neural_wbin)+(ind_t_start_neural:ind_t_stop_neural), :);
        hand_pos_init = hand_pos_shifted(1, :);
        
        % Now integrate the decoded direction, starting from the initial
        % hand position to compute the decoded hand trajectory
        hand_pos_decoded = [];
        hand_pos_decoded(1, :) = hand_pos_init;
        for iBin = 2:length(hand_dir_decoded)
            hand_dir_rad = deg2rad(hand_dir_decoded(iBin-1)); % (use hand_dir_shifted to integrate the actual direction instead)
            hand_dx = hand_vel_shifted(iBin-1)*cos(hand_dir_rad)*data.neural_wbin;
            hand_dy = hand_vel_shifted(iBin-1)*sin(hand_dir_rad)*data.neural_wbin;
            hand_pos_decoded(iBin, 1) = hand_pos_decoded(iBin-1, 1) + hand_dx;
            hand_pos_decoded(iBin, 2) = hand_pos_decoded(iBin-1, 2) + hand_dy;
        end


        figure
        plot(hand_pos_shifted(:, 1), hand_pos_shifted(:, 2), 'k.-')
        hold on
        plot(hand_pos_decoded(:, 1), hand_pos_decoded(:, 2), 'r.-')
        hold on 
        plotTarget(data);

        figure;
        plot(wrapTo360(hand_dir_shifted), 'k');
        hold on
        plot(wrapTo360(hand_dir_decoded), 'r');
        
    end

end
