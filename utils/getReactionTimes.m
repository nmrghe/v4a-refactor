function data = getReactionTimes(data)
% This function computes the reactions times around target onset
% For each point-to-point reaching movement 


    % Version 4 - try to do use trough instead of changepts for min vel
    for iTrial = 1:data.nTrial

        buffer_preGo = 0.1;%0.1; % in sec
        buffer_postReached = 0; % in sec
        for iMove = 1:data.nMove % for each movement
            % Use next target ON as the ref Go signal for computing RT
            t_targon = data.targon_t(iTrial, iMove+1);
            t_start = t_targon-buffer_preGo;
            t_targreached = data.targreached_t(iTrial, iMove+1);
            t_stop = t_targreached+buffer_postReached;
            ind_t_start = findIndex(t_start, data.behav_t);
            ind_t_stop = findIndex(t_stop, data.behav_t);
            % Find the time of max velocity, and max accel preceding it
            [~, ind_vel_max] = max(data.hand_vel(iTrial, ind_t_start:ind_t_stop));
            [~, ind_accel_max] = max(data.hand_accel(iTrial, ind_t_start:(ind_t_start+ind_vel_max-1)));

            % % Search for the last acceleration zero-crossing prior to the
            % % detected time of max accel
            % if ~isempty(ind_accel_max) && ind_accel_max>2
            %     accel_trace = data.hand_accel(iTrial, ind_t_start:(ind_t_start+ind_accel_max-1));
            %     ind_zerocross = find((accel_trace(2:end).*accel_trace(1:end-1))<0, 1, 'last');
            %     if ~isempty(ind_zerocross)
            %         data.RT(iTrial, iMove) = data.behav_t(ind_t_start+ind_zerocross-1) - t_targon;
            %         data.move_t(iTrial, iMove) = data.behav_t(ind_t_start+ind_zerocross-1);
            %         data.maxVel_t(iTrial, iMove) = data.behav_t(ind_t_start+ind_vel_max-1);
            %         data.maxAccel_t(iTrial, iMove) = data.behav_t(ind_t_start+ind_accel_max-1);
            %     else
            %         data.RT(iTrial, iMove) = nan;
            %         data.maxVel_t(iTrial, iMove) = nan;
            %         data.move_t(iTrial, iMove) = nan;
            %         data.maxAccel_t(iTrial, iMove) = nan;
            %     end
            % else
            %     data.RT(iTrial, iMove) = nan;
            %     data.maxVel_t(iTrial, iMove) = nan;
            %     data.move_t(iTrial, iMove) = nan;
            %     data.maxAccel_t(iTrial, iMove) = nan;
            % end
            % 
            % if isnan(data.RT(iTrial, iMove))
                option=2; % before max_accel
                if option==1 % look before max_vel
                    % Search the last velocity trough preceding each major velocitiy peak, but with a 
                    % minimum duration between trough and peak (150 ms)
                    if ind_vel_max>2
                        [~, ind_troughs] = findpeaks(-data.hand_vel(iTrial, ind_t_start+(0:ind_vel_max)));
                        thresh = 160; % ms
                        ind_prec_peak = find(ind_vel_max-ind_troughs > thresh, 1, 'last');
                        if ~isempty(ind_prec_peak)
                            ind_trough_prec_peak = ind_troughs(ind_prec_peak);
                            data.RT(iTrial, iMove) = data.behav_t(ind_t_start+ind_trough_prec_peak-1) - t_targon;
                            data.move_t(iTrial, iMove) = data.behav_t(ind_t_start+ind_trough_prec_peak-1);
                            data.maxVel_t(iTrial, iMove) = data.behav_t(ind_t_start+ind_vel_max-1);
                            data.maxAccel_t(iTrial, iMove) = data.behav_t(ind_t_start+ind_accel_max-1);
                        else
                            data.RT(iTrial, iMove) = nan;
                            data.maxVel_t(iTrial, iMove) = nan;
                            data.move_t(iTrial, iMove) = nan;
                            data.maxAccel_t(iTrial, iMove) = nan;
                        end
                    else
                        data.RT(iTrial, iMove) = nan;
                        data.maxVel_t(iTrial, iMove) = nan;
                        data.move_t(iTrial, iMove) = nan;
                        data.maxAccel_t(iTrial, iMove) = nan;
                    end
                elseif option==2 % look before max_accel
                    % Search the last velocity trough preceding each major acceleration peak, but with a 
                    % minimum duration between vel trough and accel peak (0 ms)
                    if ind_accel_max>2
                        [~, ind_troughs] = findpeaks(-data.hand_vel(iTrial, ind_t_start+(0:ind_accel_max)));
                        thresh = 0; % ms
                        ind_prec_peak = find(ind_accel_max-ind_troughs > thresh, 1, 'last');
                        if ~isempty(ind_prec_peak)
                            ind_trough_prec_peak = ind_troughs(ind_prec_peak);
                            data.RT(iTrial, iMove) = data.behav_t(ind_t_start+ind_trough_prec_peak-1) - t_targon;
                            data.move_t(iTrial, iMove) = data.behav_t(ind_t_start+ind_trough_prec_peak-1);
                            data.maxVel_t(iTrial, iMove) = data.behav_t(ind_t_start+ind_vel_max-1);
                            data.maxAccel_t(iTrial, iMove) = data.behav_t(ind_t_start+ind_accel_max-1);
                        else
                            data.RT(iTrial, iMove) = nan;
                            data.maxVel_t(iTrial, iMove) = nan;
                            data.move_t(iTrial, iMove) = nan;
                            data.maxAccel_t(iTrial, iMove) = nan;
                        end
                    else
                        data.RT(iTrial, iMove) = nan;
                        data.maxVel_t(iTrial, iMove) = nan;
                        data.move_t(iTrial, iMove) = nan;
                        data.maxAccel_t(iTrial, iMove) = nan;
                    end
                end

            % end
        end
    end
    
    % Plot the results
    % DATA not aligned
    figure;
    for iMove = 1:data.nMove
        subplot(data.nMove, 1, iMove)
        for iTrial = 1:data.nTrial
            plot(data.behav_t-data.targoff_t(iTrial, iMove), data.hand_vel(iTrial, :), '-', 'color', [0 0 0 0.1], 'linewidth', 0.1)
            hold on
        end
        xlabel(['Time from Targ' num2str(iMove) 'off'])
        ylabel('Velocity (cm/s)')
        fixTicks;
    end
    subtitle([data.fname ' - Aligned on target offset']);
    fixTicks
    
    % Plot the results
    % DATA aligned
    figure;
    for iMove = 1:data.nMove
        subplot(data.nMove, 1, iMove)
        for iTrial = 1:data.nTrial
            [~, ind_RT] = min(abs(data.behav_t-(data.targoff_t(iTrial, iMove)+data.RT(iTrial, iMove))));
            plot(data.behav_t-data.behav_t(ind_RT), data.hand_vel(iTrial, :), '-', 'color', [0 0 0 0.1], 'linewidth', 0.1)
            hold on
        end
        xlabel(['Time from Move' num2str(iMove) 'on'])
        ylabel('Velocity (cm/s)')
        fixTicks;
    end
    subtitle([data.fname ' - Aligned on movement onset']);
    fixTicks;
    
    fig_fullscreen('landscape');
    nPlot = 49;
    for iTrial = 1:nPlot
        subplot(sqrt(nPlot), sqrt(nPlot), iTrial)
        hold on;
        plot(data.behav_t, data.hand_vel(iTrial, :), 'k-')
        hold on
        for iMove = 1:data.nMove
            [~, ind_RT] = min(abs(data.behav_t-(data.targoff_t(iTrial, iMove)+data.RT(iTrial, iMove))));
            plot(data.behav_t(ind_RT), data.hand_vel(iTrial, ind_RT), 'ko', 'Markersize', 5)
            hold on;
            [~, ind_maxVel] = min(abs(data.behav_t-(data.maxVel_t(iTrial, iMove))));
            plot(data.behav_t(ind_maxVel), data.hand_vel(iTrial, ind_maxVel), 'k.', 'Markersize', 10)
            hold on;
            [~, ind_maxAccel] = min(abs(data.behav_t-(data.maxAccel_t(iTrial, iMove))));
            plot(data.behav_t(ind_maxAccel), data.hand_vel(iTrial, ind_maxAccel), 'kx', 'Markersize', 5)
            hold on;
        end
        for iMove = 1:data.nReach
            [~, ind_targreach] = min(abs(data.behav_t-data.targoff_t(iTrial, iMove)));
            plot(data.behav_t(ind_targreach)*ones(size(0:max(data.hand_vel(iTrial, :)))), 0:max(data.hand_vel(iTrial, :)), 'k-')
            hold on;
        end
        axis([-0.2 +inf 0 inf])
    end
    subtitle(data.fname);
    fixTicks;
    
    figure; 
    for iMove = 1:data.nMove
        histogram(data.RT(:, iMove)*1e3, -100:40:800); 
        hold on; 
        leg{iMove} = ['Targ' num2str(iMove)];
    end
    legend('RT', 'maxAccel')
    hold off;
    legend(leg);
    xlim([-100 800])
    xlabel('RT (ms)')
    fixTicks;
    title(data.fname);
    fixTicks;

end

% % Version 5 - replicates the old version but not great
%     for iMove = 1:data.nMove % for each movement
%
%         buffer_preGo = 0.1;%0.1; % in sec
%         buffer_postReached = 0; % in sec
%         for iTrial = 1:data.nTrial
%             % Use next target ON as the ref Go signal for computing RT
%             t_targon = data.targon_t(iTrial, iMove+1);
%             t_start = t_targon-buffer_preGo;
%             t_targreached = data.targreached_t(iTrial, iMove+1);
%             t_stop = t_targreached+buffer_postReached;
%             ind_t_start = findIndex(t_start, data.behav_t);
%             ind_t_stop = findIndex(t_stop, data.behav_t);
%             % Find the time of max velocity, and max accel preceding it
%             [~, ind_vel_max] = max(data.hand_vel(iTrial, ind_t_start:ind_t_stop));
%             [~, ind_accel_max] = max(data.hand_accel(iTrial, ind_t_start + (0:(ind_vel_max-1))));
%             data.maxVel_t(iTrial, iMove) = data.behav_t(ind_t_start+ind_vel_max-1);
%             data.maxAccel_t(iTrial, iMove) = data.behav_t(ind_t_start+ind_accel_max-1);
%         end
%
%         % then align data to max accel
%         buffer_preAccel = 0.4; % in sec
%         buffer_postAccel = 0.12; % in sec
%         time_vec = -buffer_preAccel:data.behav_wbin:buffer_postAccel;
%         vel_per_trial = nan(data.nTrial, length(time_vec));
%         for iTrial = 1:data.nTrial
%             t_start = data.maxAccel_t(iTrial, iMove)-buffer_preAccel;
%             t_stop = data.maxAccel_t(iTrial, iMove)+buffer_postAccel;
%             if t_start>=data.behav_t(1)
%                 ind_t_start = findIndex(t_start, data.behav_t);
%                 ind_t_stop = findIndex(t_stop, data.behav_t);
%                 vel_per_trial(iTrial, :) = data.hand_vel(iTrial, ind_t_start:ind_t_stop);
%             end
%         end
%
%         % figure
%         % for iCond = 1:data.nCond
%         %     ind_changept(iCond) = findchangepts(nanmean(vel_per_trial(data.cond==iCond,:)), 'MaxNumChanges', 1, 'Statistic', 'linear');
%         %     plot(time_vec, nanmean(vel_per_trial(data.cond==iCond,:)), 'Color', data.cmap(iCond, :));
%         %     hold on
%         %     plot(time_vec(ind_changept(iCond)) , nanmean(vel_per_trial(data.cond==iCond,ind_changept(iCond) )), 'o', 'color', data.cmap(iCond, :));
%         %     hold on
%         % end
%         %
%         % for iTrial = 1:data.nTrial
%         %     data.RT(iTrial, iMove) = data.maxAccel_t(iTrial, iMove) + time_vec(ind_changept(data.cond(iTrial)));
%         % end
%
%     end

% % Version 1 - works but only for landing task
% % CHECK maxVel_t should be aligned to targ1offset
% data.nMove = 3;
% for iTrial = 1:data.nTrial
%     for iReach = 1:data.nReach
%         t_targoff_curr = data.targoff_t(iTrial, iReach);
%         t_targoff_next = data.targoff_t(iTrial, iReach+1);
%         ind_t_targoff_next = findIndex(t_targoff_next, data.behav_t);
%         % Look for the major peaks in velocity
%         [~, ind_max, ~, prom_max] = findpeaks(data.hand_vel(iTrial, :));
%         [~, ind_max_sorted] = sort(prom_max, 'descend');
%         if length(ind_max)>=data.nReach
%             ind_max_top_prom = ind_max(ind_max_sorted(1:data.nReach));
%             ind_max_top_prom = sort(ind_max_top_prom); % by Target order
%             % Look for all troughs in velocity
%             [~, ind_min] = findpeaks(-data.hand_vel(iTrial, :));
%
%             % Search the trough preceding each major peak, but with a minimum
%             % time between trough and peak (~150 ms)
%             thresh = 150; % ms
%             ind_peak = ind_max_top_prom(iReach);
%             ind_prec_peak = find(ind_peak-ind_min > thresh, 1, 'last');
%             if ~isempty(ind_prec_peak)
%                 ind_min_prec_peak = ind_min(ind_prec_peak);
%                 data.RT(iTrial, iReach) = data.behav_t(ind_min_prec_peak)-t_targoff_curr;
%                 data.maxVel_t(iTrial, iReach) = data.behav_t(ind_peak);
%                 data.move_times(iTrial, iReach) = data.targoff_times(iTrial, iReach)+data.RT(iTrial, iReach);
%                 data.move_t(iTrial, iReach) = data.targoff_t(iTrial, iReach)+data.RT(iTrial, iReach);
%             else
%                 data.RT(iTrial, iReach) = nan;
%                 data.maxVel(iTrial, iReach) = nan;
%                 data.move_times(iTrial, iReach) = nan;
%                 data.move_t(iTrial, iReach) = nan;
%             end
%         else
%             Warning(['Found less than ' num2str(data.nReach) ' peaks in velocity for trial ' num2str(iTrial)])
%         end
%     end
% end

% % Version 2 - works well for land, not so well for codraw
% % CHECK maxVel_t should be aligned to targ1offset
% for iTrial = 1:data.nTrial
%
%     % Depending on the task, use full trial or only center-out part
%     switch data.task
%         case 'land'
%             vel_profile = data.hand_vel(iTrial, :);
%             data.nMove = data.nReach;
%         case 'codraw'
%             % Truncate velocity profile to only include center-out
%             t_targoff = data.targoff_t(iTrial, 2); % first periph targ reached
%             ind_t_targoff = findIndex(t_targoff, data.behav_t);
%             vel_profile = data.hand_vel(iTrial, 1:ind_t_targoff);
%             data.nMove = 1; % only 1 center-out movement
%     end
%
%     % Look for the major peaks in velocity corresponding to the moves
%     % [~, ind_peaks, ~, prom_peaks] = findpeaks(vel_profile, SortStr="descend", NPeaks=data.nMove);
%     [~, ind_peaks, ~, prom_peaks] = findpeaks(vel_profile);
%     [~, ind_prom_peaks_sorted] = sort(prom_peaks, 'descend');
%     ind_peaks_sorted = ind_peaks(ind_prom_peaks_sorted);
%     ind_ordered_peaks = sort(ind_peaks_sorted(1:data.nMove), 'ascend');
%     % Look for all the troughs in velocity
%     [~, ind_troughs] = findpeaks(-vel_profile);
%
%     for iMove = 1:data.nMove % for each movement
%         % Use next target on as the Go signal
%         t_targon_next = data.targon_t(iTrial, iMove+1);
%         ind_t_targon_next = findIndex(t_targon_next, data.behav_t);
%
%         % Search the last trough preceding each major peak, but with a
%         % minimum duration between trough and peak (150 ms)
%         if length(ind_ordered_peaks)>=iMove
%             ind_peak = ind_ordered_peaks(iMove);
%             thresh = 150; % ms
%             ind_prec_peak = find(ind_peak-ind_troughs > thresh, 1, 'last');
%             if ~isempty(ind_prec_peak)
%                 ind_trough_prec_peak = ind_troughs(ind_prec_peak);
%                 data.RT(iTrial, iMove) = data.behav_t(ind_trough_prec_peak)-t_targon_next;
%                 data.maxVel_t(iTrial, iMove) = data.behav_t(ind_peak);
%                 data.move_times(iTrial, iMove) = data.targon_times(iTrial, iMove+1)+data.RT(iTrial, iMove);
%                 data.move_t(iTrial, iMove) = data.targon_t(iTrial, iMove+1)+data.RT(iTrial, iMove);
%             else
%                 data.RT(iTrial, iMove) = nan;
%                 data.maxVel_t(iTrial, iMove) = nan;
%                 data.move_times(iTrial, iMove) = nan;
%                 data.move_t(iTrial, iMove) = nan;
%             end
%         else
%             Warning(['Found less than ' num2str(data.nMove) ' peaks in velocity for trial ' num2str(iTrial)])
%         end
%     end
% end

% % Version 3 - works well for codraw, not so well for land
% % CHECK maxVel_t should be aligned to targ1offset
% for iTrial = 1:data.nTrial
%
%     % Depending on the task, use full trial or only center-out part
%     switch data.task
%         case 'land'
%             % vel_profile = data.hand_vel(iTrial, :);
%             data.nMove = data.nReach;
%         case 'codraw'
%             % % Truncate velocity profile to only include center-out
%             % t_targoff = data.targoff_t(iTrial, 2); % first periph targ reached
%             % ind_t_targoff = findIndex(t_targoff, data.behav_t);
%             % vel_profile = data.hand_vel(iTrial, 1:ind_t_targoff);
%             data.nMove = 1; % only 1 center-out movement
%     end
%
%     buffer_preGo = 0.1; % in sec
%     buffer_postReached = 0; % in sec
%     for iMove = 1:data.nMove % for each movement
%         % Use next target ON as the ref Go signal for computing RT
%         t_targoff = data.targoff_t(iTrial, iMove);
%         t_targon = data.targon_t(iTrial, iMove+1);
%         t_start = t_targon-buffer_preGo;
%         t_targreached = data.targreached_t(iTrial, iMove+1);
%         t_stop = t_targreached+buffer_postReached;
%         ind_t_start = findIndex(t_start, data.behav_t);
%         ind_t_stop = findIndex(t_stop, data.behav_t);
%         [~, ind_vel_max] = max(data.hand_vel(iTrial, ind_t_start:ind_t_stop));
%         [~, ind_accel_max] = max(data.hand_accel(iTrial, ind_t_start:(ind_t_start+ind_vel_max-1)));
%
%         ind_RT = findchangepts(data.hand_vel(iTrial, ind_t_start:(ind_t_start+ind_accel_max-1)), 'MaxNumChanges', 2, 'Statistic', 'linear');
%         if length(ind_RT)>0
%             data.RT(iTrial, iMove) = data.behav_t(ind_t_start+ind_RT(end)-1) - t_targon;
%             data.maxVel_t(iTrial, iMove) = data.behav_t(ind_t_start+ind_vel_max-1) - t_targoff;
%             data.move_times(iTrial, iMove) = data.targoff_times(iTrial, iMove+1) + data.RT(iTrial, iMove);
%             data.move_t(iTrial, iMove) = data.targoff_t(iTrial, iMove+1)+data.RT(iTrial, iMove);
%         end
%         % data.RT(iTrial, iMove) = data.behav_t(ind_t_start+ind_accel_max-1) - t_targon;
%         % data.maxVel_t(iTrial, iMove) = data.behav_t(ind_t_start+ind_vel_max-1);
%         % data.move_times(iTrial, iMove) = data.targoff_times(iTrial, iMove+1) + data.RT(iTrial, iMove);
%         % data.move_t(iTrial, iMove) = data.targoff_t(iTrial, iMove+1)+data.RT(iTrial, iMove);
%         % if isempty(RT)
%         %     data.RT(iTrial, iMove) = nan;
%         %     data.maxVel_t(iTrial, iMove) = nan;
%         %     data.move_times(iTrial, iMove) = nan;
%         %     data.move_t(iTrial, iMove) = nan;
%         % end
%
%         % % Search the last trough preceding each major peak, but with a
%         % % minimum duration between trough and peak (150 ms)
%         % [~, ind_troughs] = findpeaks(-data.hand_vel(iTrial, ind_t_start+(0:ind_vel_max)));
%         % thresh = 40; % ms
%         % ind_prec_peak = find(ind_vel_max-ind_troughs > thresh, 1, 'last');
%         % if ~isempty(ind_prec_peak)
%         %         ind_trough_prec_peak = ind_troughs(ind_prec_peak);
%         %         data.RT(iTrial, iMove) = data.behav_t(ind_t_start+ind_trough_prec_peak-1) - t_targon;
%         %         data.maxVel_t(iTrial, iMove) = data.behav_t(ind_t_start+ind_vel_max-1);
%         %         data.move_times(iTrial, iMove) = data.targoff_times(iTrial, iMove+1)+data.RT(iTrial, iMove);
%         %         data.move_t(iTrial, iMove) = data.targoff_t(iTrial, iMove+1)+data.RT(iTrial, iMove);
%         %     else
%         %         data.RT(iTrial, iMove) = nan;
%         %         data.maxVel_t(iTrial, iMove) = nan;
%         %         data.move_times(iTrial, iMove) = nan;
%         %         data.move_t(iTrial, iMove) = nan;
%         % end
%
%     end
% end
