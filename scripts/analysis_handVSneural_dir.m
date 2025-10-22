% Correlate the decoded neural angle along the manifold with the actual
% hand direction on every trial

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

savefig = 1;

nSession = length(sessions);
for iSession = 1:nSession
    
    session = sessions{iSession};
    load(['../data/' session '/' session '_gpfa.mat'])

    % Setup everything for saving the figures
    data.savepath = ['../figs/' session '/neural/decoding/'];
    data.savefig = savefig;
    if ~exist(data.savepath, 'dir') && data.savefig
        mkdir(data.savepath)
        mkdir([data.savepath '/vectorized'])
    end 
    
    % First correlate hand and neural direction at multiple lags
    lag_max = 1; % in seconds
    data = computeCorrelHandVSNeural_allTrial(data, lag_max);
    
    data = computeOTL(data);
    
    plotCorrel_HandVSNeural(data);
     
    % % Plot the aligned neural and hand direction for all trials
    % showFig = 'off';
    % plotDecodedDirection_singleTrial(data, showFig);

    % data = computeWarping(data);
    % 
    % % Plot the warped trajectories based on DTW
    % showFig = 'off';
    % plotWarpedTrajectories(data, showFig);
    
end


%% Functions

function plotWarpedTrajectories(data, showFig)
    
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
        % scatter(data.DTW.behav_t{iTrial}, data.DTW.behav_t{iTrial}-data.DTW.neural_t{iTrial}, 20, cmap_delay(ind_delay, :), 'filled')%, 'MarkerEdgeColor', 'k')
        axis([0 data.neural_t(ind_neural_t(end)) -0.5 0.5])
        hold on
        yline(0, 'k--');
        % h=refline(1, 0);
        % h.LineWidth=1; h.Color='k';h.LineStyle='--';
        xlabel('Time from Target 1 onset (s)')
        ylabel('Lag in sec (>0 if behavior lags neural)')
        title('Lag profile')
        fixTicks        

        ax1 = subplot(2, 2, 2);
        hand_x = data.hand_x(iTrial, ind_behav_t);
        hand_y = data.hand_y(iTrial, ind_behav_t);
        mismatch = floor(abs(wrapTo180(neural_dir-hand_dir))); % between 0 and 179
        scatter(hand_x-data.target_x(1), hand_y-data.target_y(1), 30, cmap(mismatch+1, :), 'filled')%, 'MarkerEdgeColor', 'k')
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
        % scatter(hand_x-data.target_x(1), hand_y-data.target_y(1), 20, cmap(mismatch+1, :), 'filled')
        scatter(hand_x-data.target_x(1), hand_y-data.target_y(1), 30, cmap_delay(ind_delay, :), 'filled')%, 'MarkerEdgeColor', 'k')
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
        % tightfig;

        subtitle(['Trial ' num2str(iTrial)]);
        fixTicks;

        annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle', 'none');
        
        % save the plots as one single pdf file
        filename = 'handVSneuralDirection_warped_allTrials';
        if data.savefig && iTrial==1
            exportgraphics(gcf, [data.savepath filename '.pdf'])
            set(gcf, 'renderer', 'Painters')
            exportgraphics(gcf, [data.savepath 'vectorized/' filename '.pdf'])
        elseif data.savefig && iTrial>1
            exportgraphics(gcf, [data.savepath filename '.pdf'], 'Append', true)
            set(gcf, 'renderer', 'Painters')
            exportgraphics(gcf, [data.savepath 'vectorized/' filename '.pdf'], 'Append', true)
        end

        if showFig==0
            close(f)
        end

        disp(['Saved Trial #' num2str(iTrial)])

    end

    disp('Done.')

end
function data = computeWarping(data)
    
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

function plotCorrel_HandVSNeural(data)
    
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
        if data.savefig && iCorrel==1
            exportgraphics(gcf, [data.savepath filename '.pdf'])
            set(gcf, 'renderer', 'Painters')
            exportgraphics(gcf, [data.savepath 'vectorized/' filename '.pdf'])
        elseif data.savefig && iCorrel>1
            exportgraphics(gcf, [data.savepath filename '.pdf'], 'Append', true)
            set(gcf, 'renderer', 'Painters')
            exportgraphics(gcf, [data.savepath 'vectorized/' filename '.pdf'], 'Append', true)
        end

    end

    
end


function data = computeCorrelHandVSNeural_allTrial(data, lag_max)

    lags = -lag_max:data.neural_wbin:lag_max; % in seconds

    % Only use data following target 1 onset + 40 ms where they start to be
    % meaningul direcitonal information in the neural data
    for iTrial = 1:data.nTrial
        t_start = data.targon_t(iTrial, 2)+0.04;
        t_stop = data.targreached_t(iTrial, data.nReach+1);
        ind_t_start_behav = findIndex(t_start, data.behav_t);
        ind_t_stop_behav = findIndex(t_stop, data.behav_t);
        ind_t_start_neural = findIndex(t_start, data.neural_t);
        ind_t_stop_neural = findIndex(t_stop, data.neural_t);

        hand_dir = deg2rad(data.hand_dir(iTrial, ind_t_start_behav:ind_t_stop_behav));
        behav_t = data.behav_t(ind_t_start_behav:ind_t_stop_behav);
        neural_dir = deg2rad(data.neural_dir(ind_t_start_neural:ind_t_stop_neural, iTrial));
        neural_t = data.neural_t(ind_t_start_neural:ind_t_stop_neural);
        hand_dir_interp = interp1(behav_t, hand_dir, neural_t , 'spline');

        for iShift = 1:(lag_max/data.neural_wbin)
            % Here we correl future hand_dir with current neural_dir
            v1 = hand_dir_interp(iShift:end);
            v2 = neural_dir(1:length(v1));
            rho = circ_corrcc(v1, v2);
            circ_corr_poslag(iTrial, iShift) = rho;
            % % NEED to be careful with resultant since it can be biased if there is a
            % % constant offset between neural and hand direction...
            circ_r_poslag(iTrial, iShift) = circ_r(v1-v2); % this will be max when v1 and v2 are aligned
            circ_rmean_poslag(iTrial, iShift) = circ_mean(v1-v2);

            % Here we correl future neural_dir with current hand_dir
            v1 = neural_dir(iShift:end);
            v2 = hand_dir_interp(1:length(v1));
            rho = circ_corrcc(v1, v2);
            circ_corr_neglag(iTrial, iShift) = rho;
            circ_r_neglag(iTrial, iShift) = circ_r(v2-v1);
            circ_rmean_neglag(iTrial, iShift) = circ_mean(v2-v1);
        end

    end

    data.lags = lags(2:end-1);
    data.correl.circ_rnorm.corr = [flip(circ_r_neglag, 2) circ_r_poslag(:, 2:end)]; % resultant norm
    data.correl.circ_rmean.corr = [flip(circ_rmean_neglag, 2) circ_rmean_poslag(:, 2:end)]; % resultant avg direction
    data.correl.circ_corr.corr = [flip(circ_corr_neglag, 2) circ_corr_poslag(:, 2:end)]; % xcorr
    data.correl.circ_rnrm.corr = data.correl.circ_rnorm.corr - abs(data.correl.circ_rmean.corr); % mixed to maximize

    % % Here find all minima for the mean, and take the one that is >0
    % ind_zero = findIndex(-0.1, data.lags);
    % ismin = islocalmin(abs(data.circ_rmean), 2);
    % for iTrial = 1:data.nTrial
    %     ind_min_rmean = find(ismin(iTrial, :));
    %     ind_min_rmean = ind_min_rmean(ind_min_rmean>ind_zero); 
    %     [min_circ_rmean3, ind_min_circ_rmean3] = min(abs(data.circ_rmean(iTrial, ind_min_rmean)));
    %     if ~isempty(ind_min_rmean)
    %         data.correl.circ_rnorm.OTL(iTrial, 1) = data.lags(ind_min_rmean(ind_min_circ_rmean3));
    %         data.correl.circ_rmean.min(iTrial, 1) = min_circ_rmean3;
    %     else
    %         data.circ_rmean_OTL(iTrial, 1) = nan;
    %         data.circ_rmean_min(iTrial, 1) = nan;
    %     end
    % end

    % % Here fist find all maxima for the resultant (corresponding to all
    % % error vectors pointing a given direction) and then among them take
    % % the one associated with the smallest mean error. 
    % % ONLY take if the delay is greater than zero
    % ismax = islocalmax(data.circ_r, 2);
    % ind_zero = findIndex(0, data.lags);
    % for iTrial = 1:data.nTrial
    %     ind_max_r = find(ismax(iTrial, :));
    %     ind_max_r = ind_max_r(ind_max_r>ind_zero); 
    %     [min_circ_rmean2, ind_min_circ_rmean2] = min(abs(data.circ_rmean(iTrial, ind_max_r)));
    %     if ~isempty(ind_max_r)
    %         data.circ_rmean_OTL2(iTrial, 1) = data.lags(ind_max_r(ind_min_circ_rmean2));
    %         data.circ_rmean_min2(iTrial, 1) = min_circ_rmean2;
    %     else
    %         data.circ_rmean_OTL2(iTrial, 1) = nan;
    %         data.circ_rmean_min2(iTrial, 1) = nan;
    %     end
    % end

end

function data = computeOTL(data)
    correls = fieldnames(data.correl);
    nCorrel = length(correls);
    for iCorrel = 1:nCorrel
        correl = correls{iCorrel};
        if strcmp(correl, 'circ_corr') || strcmp(correl, 'circ_rnorm') || strcmp(correl, 'circ_rnrm')
             [extrema_correl, ind_extrema_correl] = max(data.correl.(correl).corr, [], 2);
        elseif strcmp(correl, 'circ_rmean')
            [extrema_correl, ind_extrema_correl] = min(abs(data.correl.(correl).corr), [], 2);
        end
        data.correl.(correl).OTL = data.lags(ind_extrema_correl)';
        data.correl.(correl).optimum = extrema_correl;

        ind_OTL = findIndex(data.correl.(correl).OTL', data.lags')';
        data.correl.(correl).rmean_OTL = getElemByColumn(data.correl.circ_rmean.corr, ind_OTL)';
    end
end

% function plotCorrelHandVSNeural_perTarg(data, thresh)
% 
%     trials = 1:data.nTrial;
% 
%     fig_fullscreen;
%     for iMove=1:data.nMove
%         subplot(2, data.nMove, iMove)
%         imagesc(data.lags_perTarg, trials, data.circ_r_perTarg{iMove})
%         hold on
%         plot(data.circ_r_OTL_perTarg{iMove}, trials(data.circ_r_max_perTarg{iMove}>thresh), 'k.')
%         xlabel('Lag in s (>0 if neural precedes behavior)')
%         ylabel('Trial')
%         title(['Target' num2str(iMove)])
%         fixTicks
% 
%         subplot(2, data.nMove, data.nMove+iMove)
%         histogram(data.circ_r_OTL_perTarg{iMove}, data.lags_perTarg(1):0.04:data.lags_perTarg(end), 'FaceColor', 'k')
%         hold on
%         xline(0, 'Color', 'k', 'LineStyle', '--', 'LineWidth', 1.5);
%         hold on
%         % xline(median(data.lags(ind_max_distr(max_distr>thresh))), 'Color', 'r', 'LineStyle', '-', 'LineWidth', 1.5);
%         xlim([data.lags_perTarg(1) data.lags_perTarg(end)])
%         % xticks(-nShift:100:nShift);
%         % xticklabels
%         xlabel('Lag in s (>0 if neural precedes behavior)')
%         ylabel('# of trials')
%         fixTicks
%     end
% 
% end

function plotDecodedDirection_OTL(data, showFig)
    
    for iTrial = 1:data.nTrial
        id2keep = ~isnan(data.hand_dir(iTrial, :));
        behav_t = data.behav_t(id2keep);
        ind_neural_start = findIndex(behav_t(1), data.neural_t);
        ind_neural_end = findIndex(behav_t(end), data.neural_t);
        neural_t = data.neural_t(ind_neural_start:ind_neural_end);
        OTL = data.correl.circ_rnrm.OTL(iTrial); % optimal time lag in ms;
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
        if data.savefig && iTrial==1
            exportgraphics(gcf, [data.savepath filename '.pdf'])
            set(gcf, 'renderer', 'Painters')
            exportgraphics(gcf, [data.savepath 'vectorized/' filename '.pdf'])
        elseif data.savefig && iTrial>1
            exportgraphics(gcf, [data.savepath filename '.pdf'], 'Append', true)
            set(gcf, 'renderer', 'Painters')
            exportgraphics(gcf, [data.savepath 'vectorized/' filename '.pdf'], 'Append', true)
        end


        if showFig==0
            close(f)
        end

        disp(['Saved Trial #' num2str(iTrial)])

    end

    disp('Done.')

end

function computeDecodedTrajectory(data)

    for iTrial = 1:1%data.nTrial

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
            hand_dir_rad = deg2rad(hand_dir_decoded(iBin-1));%deg2rad(hand_dir_shifted(iBin-1));%
            hand_dx = hand_vel_shifted(iBin-1)*cos(hand_dir_rad)*data.neural_wbin;
            hand_dy = hand_vel_shifted(iBin-1)*sin(hand_dir_rad)*data.neural_wbin;
            hand_pos_decoded(iBin, 1) = hand_pos_decoded(iBin-1, 1) + hand_dx;
            hand_pos_decoded(iBin, 2) = hand_pos_decoded(iBin-1, 2) + hand_dy;
        end

        % fig_fullscreen;
        % subplot(1, 2, 1)
        % plot(hand_pos_shifted(:, 1), hand_pos_shifted(:, 2), 'k.-')
        % hold on 
        % plotTarget(data);
        % subplot(1, 2, 2)
        % plot(hand_pos_decoded(:, 1), hand_pos_decoded(:, 2), 'k.-')
        % hold on
        % plotTarget(data);
        % subtitle(['Trial : ' num2str(iTrial)])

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


% function data = computeCorrelHandVSNeural_perTarg(data, lag_max)
% 
%     % running this should be temporary, useless once I've updated the
%     % pipeline to align data properly in getStateAlignedPerTarg
%     % and save again
%     data = getStateAlignedPerTarg(data);
% 
%     lags = -lag_max:data.neural_wbin:lag_max; % in seconds
% 
%     % may want to cut also the part where the hand is not moving
%     for iMove = 1:data.nMove
% 
%         for iTrial = 1:data.nTrial
%             hand_dir = deg2rad(data.hand_dir_perTarg{iMove}(:, iTrial));
%             neural_dir = deg2rad(data.neural_dir_perTarg{iMove}(:, iTrial));
% 
%             for iShift = 1:(lag_max/data.neural_wbin)
%                 % Here we correl future hand_dir with current neural_dir
%                 v1 = hand_dir(iShift:end);
%                 v2 = neural_dir(1:length(v1));
%                 rho = circ_corrcc(v1, v2);
%                 circ_corr_poslag{iMove}(iTrial, iShift) = rho;
%                 circ_r_poslag{iMove}(iTrial, iShift) = circ_r(v1-v2); % this will be max when v1 and v2 are aligned
% 
%                 % Here we correl future neural_dir with current hand_dir
%                 v1 = neural_dir(iShift:end);
%                 v2 = hand_dir(1:length(v1));
%                 rho = circ_corrcc(v1, v2);
%                 circ_corr_neglag{iMove}(iTrial, iShift) = rho;
%                 circ_r_neglag{iMove}(iTrial, iShift) = circ_r(v2-v1);
%             end
%         end
% 
%         data.lags_perTarg = lags(2:end-1);
%         data.circ_r_perTarg{iMove} = [flip(circ_r_neglag{iMove}, 2) circ_r_poslag{iMove}(:, 2:end)];
%         data.circ_corr_perTarg{iMove} = [flip(circ_corr_neglag{iMove}, 2) circ_corr_poslag{iMove}(:, 2:end)];
% 
%         [max_circ_r, ind_max_circ_r] = max(data.circ_r_perTarg{iMove}, [], 2);
%         data.circ_r_OTL_perTarg{iMove} = data.lags_perTarg(ind_max_circ_r)';
%         data.circ_r_max_perTarg{iMove} = max_circ_r;
% 
%         [max_circ_corr, ind_max_circ_corr] = max(data.circ_corr_perTarg{iMove}, [], 2);
%         data.circ_corr_OTL_perTarg{iMove} = data.lags_perTarg(ind_max_circ_corr)';
%         data.circ_corr_max_perTarg{iMove} = max_circ_corr;
%     end
% 
% end
% 
% function plotDecodedDirection_perTarg(data)
% 
%     for iTrial = 1:10%data.nTrial
%         f=fig_fullscreen;
%         for iMove = 1:data.nMove
%             OTL = data.circ_r_OTL_perTarg{iMove}(iTrial); % optimal time lag in ms;
%             max_circ_r = data.circ_r_max_perTarg{iMove}(iTrial);
% 
%             subplot(3, data.nMove, iMove)
%             plot(data.state_t_perTarg, wrapTo360(data.neural_dir_perTarg{iMove}(:, iTrial)), 'k-');
%             xlim([data.state_t_perTarg(1) data.state_t_perTarg(end)])
%             ylim([0 360])
%             ylabel('Neural direction (°)')
%             fixTicks
% 
%             subplot(3, data.nMove, data.nMove+iMove)
%             plot(data.state_t_perTarg, wrapTo360(data.hand_dir_perTarg{iMove}(:, iTrial)), 'b-');
%             xlim([data.state_t_perTarg(1) data.state_t_perTarg(end)])
%             ylim([0 360])
%             ylabel('Hand direction (°)')
%             fixTicks
% 
%             subplot(3, data.nMove, 2*data.nMove+iMove)
%             plot(data.state_t_perTarg, wrapTo360(data.hand_dir_perTarg{iMove}(:, iTrial)), 'b-');
%             hold on
%             plot(data.state_t_perTarg+OTL, wrapTo360(data.neural_dir_perTarg{iMove}(:, iTrial)), 'k--');
%             xlim([data.state_t_perTarg(1) data.state_t_perTarg(end)])
%             ylim([0 360])
%             ylabel('Direction (°)')
%             xlabel(['Time from Targ ' num2str(iMove) ' onset (s)'])
%             % title(['Resultant = ' num2str(round(max_circ_r, 2)) ', lag = ' num2str(OTL) ' ms'])
%             fixTicks
% 
%         end
%         subtitle(['Trial ' num2str(iTrial)]);
%         fixTicks
%         annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle', 'none');
% 
%         tightfig;
%         % save the plots as one single pdf file
%         filename = ['correl_handVSneuralDirection'];
%         if data.savefig && iFactor==1
%             exportgraphics(gcf, [data.savepath filename '.pdf'])
%             set(gcf, 'renderer', 'Painters')
%             exportgraphics(gcf, [data.savepath 'vectorized/' filename '.pdf'])
%         elseif data.savefig && iTrial>1
%             exportgraphics(gcf, [data.savepath filename '.pdf'], 'Append', true)
%             set(gcf, 'renderer', 'Painters')
%             exportgraphics(gcf, [data.savepath 'vectorized/' filename '.pdf'], 'Append', true)
%         end
% 
%         close(f)
% 
%         disp(['Saved Trial #' num2str(iTrial)])
%     end
% 
% end