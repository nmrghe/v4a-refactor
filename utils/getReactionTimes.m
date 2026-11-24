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
