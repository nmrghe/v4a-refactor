% Make a video showing the single-trial neural trajectories aligned to
% each trial onset

% Clear workspace
ccc;

% Load session of interest
sessions = ...
    {...
    % 'j210702-land'
    % 'y180911-land'
    'y180410-codraw'
    % 'j210805-codraw'
    };

savefig = 1;

% Plotting parameters
show_decoded_dir = 1;
show_decoded_state = 0;
show_neural_turns = 1;
show_hand_turns = 1;
show_eye = 0;
show_saccades = 0;

nSession = length(sessions);
for iSession = 1:nSession

    session = sessions{iSession};
    load(['../data/' session '/' session '_gpfa.mat'])

    % Temporary
    data = getNeuralTurns(data);
    
    % Setup everything for saving the figures
    data.savepath = ['../figs/' session '/neural/']; 
    data.savefig = savefig;
    if ~exist(data.savepath, 'dir') && data.savefig
        mkdir(data.savepath)
        mkdir([data.savepath '/vectorized'])
    end 
    visible = 'off'; % if wants to plot and see every time frame
    
    alpha_val = 0.5; % value for transparency
    
    nFramePerSec = 10; % 12*20 ~250 ms per frame (sec)
    
    nTrialPerBlock = 5; % 10
    blocks = 0:nTrialPerBlock:data.nTrial;
    if blocks(end)<data.nTrial
        blocks = [blocks data.nTrial];
    end
    nBlock = length(blocks);
    
    for iBlock = 1:1%nBlock-1
        trials = (blocks(iBlock)+1):blocks(iBlock+1);

        iFrame = 1;
        for iTrial = trials

            disp(['Processing ' session ' : trial #' num2str(iTrial)])
        
            % round last targoff time to the next time 20-ms bin 
            t_max = data.neural_t(find(data.neural_t>data.targreached_t(iTrial, end), 1));
            tt_all = -0.1:data.neural_wbin:t_max;
         
            targ_times = data.targoff_t(iTrial, :);
            move_times = data.move_t(iTrial, :);
        
            t_saccades = data.saccade(iTrial).time;  % time of all saccades
            
            if  ~isempty(t_saccades)
                % for each saccade, determine before which target it occurred
                iTarg_saccades = [];
                for iSacc = 1:length(t_saccades)
                    t_saccade = t_saccades(iSacc);
                    % round saccade times to match the next time 20-ms bin 
                    t_saccade = data.neural_t(find(data.neural_t>t_saccade, 1));
                    iTarg_saccade = find(t_saccade<targ_times, 1);
                    if ~isempty(iTarg_saccade)
                        iTarg_saccades(iSacc, 1) = iTarg_saccade;
                    end
                    t_saccades(iSacc) = t_saccade; % replace the time of saccade
                end
            end
            for ii = 1:length(tt_all)
        
                tt = tt_all(ii);
                ind_behav_t = findIndex(tt, data.behav_t);
                ind_neural_t = findIndex(tt, data.neural_t);
        
                iTarg = find(tt<targ_times, 1); % find the current Targ
                if isempty(iTarg)
                    iTarg = data.nMove+1;
                end
                t_prev_targ = nan;
                if iTarg>1
                    t_prev_targ = targ_times(iTarg-1);
                    ind_behav_t_prev_targ = findIndex(t_prev_targ, data.behav_t);
                    ind_neural_t_prev_targ = findIndex(t_prev_targ, data.neural_t);
                end
        
                f = figure;%fig_fullscreen;
                f.Visible = visible;
        
                hFig(1) = subplot(2, 2, 1); % raw hand and eye with target outlines
        
                % current hand state
                if (iTarg>1 && data.nMove>1 && tt>=move_times(iTarg-1)) || (iTarg>1 && tt>=move_times(1)) % after move onset %% 
                    scatter(data.hand_x(iTrial, ind_behav_t)-data.target_x(1), ...
                        data.hand_y(iTrial, ind_behav_t)-data.target_y(1), ...
                        60, data.cmap(data.cond(iTrial), :), 'Marker', 'o', 'MarkerFaceColor', ...
                        data.cmap(data.cond(iTrial), :), 'LineWidth', 1)
                    hold on
                else % before move onset
                    scatter(data.hand_x(iTrial, ind_behav_t)-data.target_x(1), ...
                        data.hand_y(iTrial, ind_behav_t)-data.target_y(1), ...
                        60, data.cmap(data.cond(iTrial), :), 'Marker', 'o', 'MarkerFaceColor', ...
                        'w', 'LineWidth', 1)
                    hold on
                end
        
                % past hand states as trace
                if iTarg>1 && ind_behav_t>=ind_behav_t_prev_targ
                    plot(data.hand_x(iTrial, ind_behav_t_prev_targ:20:ind_behav_t)-data.target_x(1), ...
                        data.hand_y(iTrial, ind_behav_t_prev_targ:20:ind_behav_t)-data.target_y(1), ...
                        '-', 'color', [data.cmap(data.cond(iTrial), :) alpha_val], 'LineWidth', 1.5)
                    hold on
    
                    if show_hand_turns==1
                        turn_times = data.neural_t(data.hand_turnId_singleTrial(iTrial, :)); % hand turns are in neural_t frame
                        % turn_mags = data.hand_turnMag_singleTrial(iTrial, data.hand_turnId_singleTrial(iTrial, :))';
                        % if min(turn_mags)<max(turn_mags)
                        %     turn_mags = (turn_mags-min(turn_mags))/max((turn_mags-min(turn_mags)));
                        % end
                        for iTurn = 1:length(turn_times)
                            turn_time = turn_times(iTurn);
                            % turn_mag = turn_mags(iTurn);
                            if tt>=turn_time && turn_time >= targ_times(iTarg-1)
                                ind_t_turn = findIndex(turn_time, data.behav_t);
                                plot(data.hand_x(iTrial, ind_t_turn)-data.target_x(1), ...
                                    data.hand_y(iTrial, ind_t_turn)-data.target_y(1), 'k.', 'MarkerSize', 10)%3+10*turn_mag)
                                hold on
                            end
                        end
                    end
                end
        
                if show_eye==1
                    % current eye state
                    scatter(data.eye_x(iTrial, ind_behav_t)-data.target_x(1), ...
                        data.eye_y(iTrial, ind_behav_t)-data.target_y(1), ...
                        60, 'k', 'Marker', '+')
                    hold on
                end
        
                if show_saccades==1
                    % potential saccades
                    ind_targ = find(iTarg_saccades == iTarg); % all saccades in current target
                    if ~isempty(ind_targ)
                        for ind = ind_targ'
                            if tt>=t_saccades(ind)
                                ind_saccade_t = findIndex(t_saccades(ind), data.behav_t);
                                scatter(data.eye_x(iTrial, ind_saccade_t)-data.target_x(1), ...
                                    data.eye_y(iTrial, ind_saccade_t)-data.target_y(1), 60, 'k', 'Marker', 'x')
                                hold on
                            end
                        end
                    end
                end
        
                % target layout
                % display targets only if targon <= tt < targoff
                targon_times = data.targon_t(iTrial, :);
                % slightly modify the targon times so that they are the same for
                % all targets in the co-draw tasks
                if strcmp(data.task, 'codraw')
                    targon_times(3:end) = min(targon_times(3:end));
                end
                targoff_times = data.targoff_t(iTrial, :);
                for iTime = 1:length(targon_times)
                    targon_times(iTime) = data.neural_t(find(data.neural_t>targon_times(iTime), 1));
                    targoff_times(iTime) = data.neural_t(find(data.neural_t>targoff_times(iTime), 1));
                end
                list_targon = data.target_seq(iTrial, find((tt>=targon_times).*(tt<targoff_times)));
                plotTarget(data, 'centered', 'filled', list_targon);
                hold on
                offset = 1.5;
                axis([min(data.target_x)-offset-data.target_x(1) max(data.target_x)+offset-data.target_x(1) ...
                    min(data.target_y)-offset-data.target_y(1) max(data.target_y)+offset-data.target_y(1)])
                % axis('equal')
                xlabel('Hand x')
                ylabel('Hand y')
                title('Behavior')
                set(gca, 'TickDir', 'out');
                set(gca, 'box', 'off')
                % fixTicks;
        
                hFig(2) = subplot(2, 2, 2); % neural trajectory + manifold
                % cmap = brewermap(360, 'Spectral');
                % current neural state
                scatter(data.proj2D_singletrial_state(ind_neural_t, 1, iTrial), ...
                    data.proj2D_singletrial_state(ind_neural_t, 2, iTrial), ...
                    60, data.cmap(data.cond(iTrial), :), 'Marker', 'o', 'MarkerFaceColor', ...
                        data.cmap(data.cond(iTrial), :))
                hold on
                % past neural states as trace
                if iTarg>1 && ind_neural_t>ind_neural_t_prev_targ
                    plot(data.proj2D_singletrial_state((ind_neural_t_prev_targ+1):ind_neural_t, 1, iTrial), ...
                        data.proj2D_singletrial_state((ind_neural_t_prev_targ+1):ind_neural_t, 2, iTrial), ...
                        '-', 'color', [data.cmap(data.cond(iTrial), :) alpha_val], 'LineWidth', 1.5)
                    hold on
                    % t_dir_change = t_prev_targ + data.neural_turn_t_perTarg(iTrial, iTarg-1); % aligned to 1st targ onset
                    % if tt>=t_dir_change
                    %     [~, ind_t_dir_change] = min(abs(data.neural_t-t_dir_change));
                    %     scatter(data.proj2D_singletrial_state(ind_t_dir_change, 1, iTrial), ...
                    %         data.proj2D_singletrial_state(ind_t_dir_change, 2, iTrial), ...
                    %         50, 'k', 'MarkerFaceColor', cmap(data.targ_ang(data.cond(iTrial), iTarg-1)+1, :), 'LineWidth', 1)
                    % end
                    
                    if show_neural_turns==1
                        turn_times = data.neural_t(data.neural_turnId_singleTrial(iTrial, :));
                        % turn_mags = data.neural_turnMag_singleTrial(iTrial, data.neural_turnId_singleTrial(iTrial, :))';
                        % if min(turn_mags)<max(turn_mags)
                        %     turn_mags = (turn_mags-min(turn_mags))/max((turn_mags-min(turn_mags)));
                        % end
                        for iTurn = 1:length(turn_times)
                            turn_time = turn_times(iTurn);
                            % turn_mag = turn_mags(iTurn);
                            if tt>=turn_time && turn_time >= targ_times(iTarg-1)
                                [~, ind_t_turn] = min(abs(data.neural_t-turn_time));
                                plot(data.proj2D_singletrial_state(ind_t_turn, 1, iTrial), ...
                                    data.proj2D_singletrial_state(ind_t_turn, 2, iTrial), 'k.', 'MarkerSize', 10)%3+10*turn_mag)
                                hold on
                            end
                        end
                    end
                end
                hold on
        
                if show_saccades
                    % tag state corresponding to saccades
                    ind_targ = find(iTarg_saccades == iTarg); % all saccades in current target
                    if ~isempty(ind_targ)
                        for ind = ind_targ'
                            if tt>=t_saccades(ind)
                                ind_saccade_t = findIndex(t_saccades(ind), data.neural_t);
                                scatter(data.proj2D_singletrial_state(ind_saccade_t, 1, iTrial), ...
                                    data.proj2D_singletrial_state(ind_saccade_t, 2, iTrial), 30, 'k', 'Marker', 'x')
                                hold on
                            end
                        end
                    end
                end
        
                % Manifold of IC
                scatter(data.manifold(:, 1), data.manifold(:, 2), 10, data.cmap2, 'filled')
                
                hold on
                if show_decoded_state
                    ind_manifold = dsearchn(data.manifold, data.proj2D_singletrial_state(ind_neural_t, :, iTrial));
                    scatter(data.manifold(ind_manifold, 1), data.manifold(ind_manifold, 2), 10, data.cmap2(ind_manifold, :), 'filled', 'MarkerEdgeColor','k', 'LineWidth',1.5)
                    hold on
                end
                % for jj = 1:length(data.IC)
                %     scatter(nanmean(data.IC{jj}(:, 1, :), 3), ...
                %         nanmean(data.IC{jj}(:, 2, :), 3), ...
                %         30, data.cmap2(data.targ_ang(:, jj)+1, :), 'filled')
                %     hold on
                %     scatter(nanmean(data.IC{jj}(:, 1, :), 3), ...
                %         nanmean(data.IC{jj}(:, 2, :), 3), ...
                %         30, 'k', 'LineWidth', 0.5)
                %     hold on
                % end
        
                plot(-10:0.1:10, zeros(size(-10:0.1:10)), 'k-', 'linewidth', 0.5)
                hold on
                plot(zeros(size(-10:0.1:10)), -10:0.1:10, 'k-', 'linewidth', 0.5)
                if strcmp(data.monkey, 'y')
                    axis([-2 2 -1 1])
                elseif strcmp(data.monkey, 'j')
                    axis([-0.6 0.6 -0.7 0.7])
                end
                xlabel('PC 1')
                ylabel('PC 2')
                title('Neural')
                set(gca, 'TickDir', 'out');
                set(gca, 'box', 'off')
                % fixTicks;
        
                a = annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle','none');
                a.FontSize = 8;
        
                a = annotation('textbox', [0.92,1,0,0], 'string', ['Trial ' num2str(iTrial)], ...
                    'FitBoxToText', 'on', 'HorizontalAlignment', 'left', 'LineStyle','none');
                a.FontSize = 10;
                
                a = annotation('textbox', [0,0.04,0,0], 'string', ['Slowed x' num2str(round(1000/(nFramePerSec*20)))], ...
                    'FitBoxToText', 'on', 'HorizontalAlignment', 'left', 'LineStyle','none');
                a.FontSize = 8;
        
                if iTarg > 1
                    tt_rounded = interp1(-0.1:0.02:10,-0.1:0.02:10, tt-targ_times(iTarg-1), 'previous');
                    if (tt_rounded>=0)
                        time_sgn = '+';
                    else
                        time_sgn = '–';
                    end
                    time_str = sprintf('%0.2f', abs(tt_rounded)); 
                    a = annotation('textbox', [0.5,1,0,0], 'string', ['Target ' num2str(iTarg-1) ' ' time_sgn ' ' time_str ' s'], ...
                        'FitBoxToText', 'on', 'HorizontalAlignment', 'center', 'LineStyle','none');
                else
                    if (tt>=0)
                        time_sgn = '+';
                    else
                        time_sgn = '–';
                    end
                    time_str = sprintf('%0.2f', abs(tt));
                    a = annotation('textbox', [0.5,1,0,0], 'string', ['Target ' num2str(iTarg) ' ' time_sgn ' ' time_str ' s'], ...
                        'FitBoxToText', 'on', 'HorizontalAlignment', 'center', 'LineStyle','none');
                end
                a.FontSize = 10; a.FontWeight = 'bold';
        
                % a = annotation('textbox', [0.5,0.95,0,0], 'string', ['Time in trial : t = ' num2str(tt*1e3) ' ms'], ...
                %         'FitBoxToText', 'on', 'HorizontalAlignment', 'center', 'LineStyle','none');
                % a.FontSize = 8;
        
                % % Add colorbar
                % subplot(2, 2, 2); colormap(data.cmap2); c = colorbar('Ticks',[0,0.25,0.5,0.75,1],...
                % 'TickLabels',{'0°','90°','180°','240°','360°'});
                % c.FontSize = 10;
        
                % center_subplot2x2_horizontal();
        
                if show_decoded_dir
                    % project the current neural state onto manifold
                    axes('Position',[.8 .85 .1 .1]); % plot in inset
                    % ind_manifold = dsearchn(data.manifold, data.proj2D_singletrial_state(ind_neural_t, :, iTrial));
                    ind_manifold = dsearchn(data.manifold, data.proj2D_singletrial_state(ind_neural_t, :, iTrial));
                    poly_manifold = polyshape(data.manifold);
                    warning('off','last');
                    % scale size of pointing arrow with distance to centroid
                    centroid_manifold = mean(poly_manifold.Vertices);
                    [~, radius] = dsearchn(data.manifold, centroid_manifold);
                    dist2center = sqrt(sum((data.proj2D_singletrial_state(ind_neural_t, :, iTrial)-centroid_manifold).^2, 2));
                    r = dist2center/radius;
                    scatter(cos(deg2rad(0:359)), sin(deg2rad(0:359)), 5, data.cmap2)
                    hold on
                    axis([-1.4 1.4 -1.1 1.1])
                    % axis('equal')
                    quiver(0, 0, r*cos(deg2rad(ind_manifold-1)), r*sin(deg2rad(ind_manifold-1)), 'k', 'LineWidth', 1.5); 
                    axis off; 
                end
        
                % Add the hand and decoded directions
                subplot(2, 2, 3);
                plot(data.behav_t(1:findIndex(t_max, data.behav_t)), wrapTo360(data.hand_dir(iTrial, 1:findIndex(t_max, data.behav_t))), 'k-')
                hold on
                plot(data.neural_t(1:findIndex(t_max, data.neural_t)), wrapTo360(data.neural_dir(1:findIndex(t_max, data.neural_t), iTrial)), 'k:')
                hold on
                xline(tt, 'k-', 'linewidth', 4, 'alpha', 0.2)
                hold on
                lgd = legend('Actual', 'Decoded');
                fontsize(lgd,6,'points')
                set(lgd,'position',[0.42 0.47 0.1 0.05])
                angles = 0:90:360;
                % for iAngle=1:length(angles)
                %     yline(angles(iAngle), 'k--')
                %     hold on
                % end
                xlabel('Time since trial start (s)')
                ylabel('Hand direction (deg)')
                axis([data.behav_t(1) t_max 0 360])
                set(gca, 'TickDir', 'out');
                set(gca, 'box', 'off')
                yticks(angles)
         
        
                % Add the raster plots 
                % focus on top modulated neurons by looking at PC weights
                nClust2keep = 50;
                pc1 = data.coeff2D_prep(:, 1);
                [~, ind_fac_pc1] = max(abs(pc1));
                pc2 = data.coeff2D_prep(:, 2);
                [~, ind_fac_pc2] = max(abs(pc2));
                % return the 20 clust indices with highest loadings on PC1
                [~, ind_clust_pc1] = maxk(abs(data.gpfa_loadings.m(:, ind_fac_pc1)), nClust2keep);
                % return the 20 clust indices with highest loadings on PC1
                [~, ind_clust_pc2] = maxk(abs(data.gpfa_loadings.m(:, ind_fac_pc2)), nClust2keep);
                ind_clust = union(ind_clust_pc1, ind_clust_pc2);
                clust2keep = data.gpfa_clust.m(ind_clust(1:nClust2keep)); % keep only 30 neurons to display
        
                tt_in_session = tt+data.targoff_times(iTrial, 1);
                win = [-0.5 0.5];
                % keep spikes only in the window
                ind2keep = intersect(find(data.spike_times.m>(tt_in_session+win(1))), find(data.spike_times.m<(tt_in_session+win(2))));
                spike_times = data.spike_times.m(ind2keep);
                spike_clust = data.spike_clust.m(ind2keep);
        
                % keep only spikes from top modulated neurons
                [id2keep, ind_clust2keep] = ismember(spike_clust, clust2keep);
                
                subplot(2, 2, 4); 
                plot(spike_times(id2keep)-tt_in_session, ind_clust2keep(id2keep), 'k.', 'MarkerSize', 1)
                hold on 
                xline(0, 'k-', 'linewidth', 4, 'alpha', 0.2)
                ylim([0 nClust2keep])
                xlim(win)
                if (tt>=0)
                    time_sgn = '+';
                else
                    time_sgn = '-';
                end
                time_str = sprintf('%0.2f', abs(tt));
                h = gca;
                set(h, 'TickDir', 'out');
                set(h, 'box', 'off')
                h=gca;
                set(h,'xcolor','none')
                h.XAxis.Label.Color=[0 0 0];
                h.XAxis.Label.Visible='on';
                xlabel(['Time since trial start : t = ' time_sgn time_str ' s'])
                ylabel('Top modulated neurons')
                
                % fixTicks;
        
                % for pp = 1:2
                %     set(hFig(pp),'Position',[pos{pp}(1), pos{pp}(2)-0.01, pos{pp}(3:end)])
                % end
        
                % tightfig;

                set(gcf,'color','w');
                set(gcf, 'renderer', 'Painters')
        
                F(iFrame) = getframe(gcf); % store frame for video
                iFrame = iFrame+1; % iterate across conditions
        
                close(f);
        
            end
        end
        
        if data.savefig
            % create the video writer with 1 fps
            writerObj = VideoWriter([data.savepath 'video_neuralTraj_prepSubspace_withRaster_trial_' num2str(trials(1)) 'to' num2str(trials(end))], 'MPEG-4');
            writerObj.FrameRate = nFramePerSec;
            % set the seconds per image
            % open the video writer
            open(writerObj);
            % write the frames to the video
            for i=1:length(F)
                % convert the image to a frame
                frame = F(i) ;
                writeVideo(writerObj, frame);
            end
            % close the writer object
            close(writerObj);
        end

        disp(['Saved video for ' session ' : trial ' num2str(trials(1)) ' to ' num2str(trials(end))])

        clearvars F
        
    end

end
    
disp('Done.')