% Make a video showing the trial-averaged neural trajectories aligned to
% each target onset

% Clear workspace
ccc;

% Load session of interest
sessions = ...
    {...
    'j210702-land'
    % 'y180911-land'
    % 'y180410-codraw'
    % 'j210805-codraw'
    };

savefig = 0;

nSession = length(sessions);
for iSession = 1:nSession
    
    session = sessions{iSession};
    load(['../data/' session '/' session '_gpfa.mat'])

    % Setup everything for saving the figures
    data.savepath = ['../figs/' session '/neural/'];
    data.savefig = savefig;
    if ~exist(data.savepath, 'dir') && data.savefig
        mkdir(data.savepath)
        mkdir([data.savepath '/vectorized'])
    end 
    
    visible = 'off'; % if wants to plot and see every time frame
    
    alpha_val = 0.5; % value for transparency
    
    nFramePerSec = 10; % 12*20 ~200 ms per frame (sec)
    
    iFrame = 1; F = [];
    % For every constrained movements
    for iMove = 1:data.nMove
        for ii = 1:length(data.state_t_perTarg)
            tt = data.state_t_perTarg(ii);
            f = figure('Visible', visible);
        
            subplot(2, 2, 1) % raw behavior with target outlines
            % First plot the single trials
            % Fill circle when time in trial is after RT
            scatter(squeeze(data.state_hand_perTarg{iMove}(ii, 1, data.state_postRT{iMove}(ii, :)))-data.target_x(1), ...
                squeeze(data.state_hand_perTarg{iMove}(ii, 2, data.state_postRT{iMove}(ii, :)))-data.target_y(1), ...
                10, data.cmap(data.cond(data.state_postRT{iMove}(ii, :)), :), 'filled')%, 'MarkerFaceAlpha', alpha_val)
            hold on
            % Empty circle when time in trial is before RT
            scatter(squeeze(data.state_hand_perTarg{iMove}(ii, 1, ~data.state_postRT{iMove}(ii, :)))-data.target_x(1), ...
                squeeze(data.state_hand_perTarg{iMove}(ii, 2, ~data.state_postRT{iMove}(ii, :)))-data.target_y(1), ...
                10, data.cmap(data.cond(~data.state_postRT{iMove}(ii, :)), :))%, 'MarkerFaceAlpha', alpha_val)
            hold on
            % Then plot trial-averages together with the past trace
            for iCond = 1:data.nCond
                indCond = (data.cond == iCond);
                meanRT = nanmean(data.RT(indCond, iMove));
                % current trial-averaged state
                scatter(nanmean(data.state_hand_perTarg{iMove}(ii, 1, indCond), 3)-data.target_x(1), ...
                    nanmean(data.state_hand_perTarg{iMove}(ii, 2, indCond), 3)-data.target_y(1), ...
                    100, data.cmap(iCond, :), 'Marker', 'o', 'MarkerFaceColor', ...
                    data.cmap(iCond, :)*(tt>=meanRT) + ~(tt>=meanRT))
                hold on
                % past trial-averaged states as trace
                plot(nanmean(data.state_hand_perTarg{iMove}(1:ii, 1, indCond), 3)-data.target_x(1), ...
                    nanmean(data.state_hand_perTarg{iMove}(1:ii, 2, indCond), 3)-data.target_y(1), ...
                    '-', 'color', [data.cmap(iCond, :) alpha_val], 'LineWidth', 1.5)
                hold on
            end
            if tt == 0
                plotTarget(data, 'centered', 'filled')
            else
                plotTarget(data, 'centered')
            end
            hold on
            offset = 1.5;
            axis([min(data.target_x)-offset-data.target_x(1) max(data.target_x)+offset-data.target_x(1) ...
                min(data.target_y)-offset-data.target_y(1) max(data.target_y)+offset-data.target_y(1)])
            % axis('equal')
            xlabel('Hand x')
            ylabel('Hand y')
            title('Behavior')
            fixTicks;
            
    
            subplot(2, 2, 2) % raw neural with single-trial and trial avg
            % First plot the single trials
            scatter(squeeze(data.state_neural_perTarg{iMove}(ii, 1, :)), ...
                squeeze(data.state_neural_perTarg{iMove}(ii, 2, :)), ...
                10, data.cmap(data.cond, :), 'filled')
            hold on
            % Then plot trial-averages together with the past trace
            for iCond = 1:data.nCond
                indCond = (data.cond == iCond);
                % current trial-averaged state
                scatter(nanmean(data.state_neural_perTarg{iMove}(ii, 1, indCond), 3), ...
                    nanmean(data.state_neural_perTarg{iMove}(ii, 2, indCond), 3), ...
                    100, data.cmap(iCond, :), 'filled', 'MarkerFaceAlpha', alpha_val)
                hold on
                % past trial-averaged states as trace
                plot(nanmean(data.state_neural_perTarg{iMove}(1:ii, 1, indCond), 3), ...
                    nanmean(data.state_neural_perTarg{iMove}(1:ii, 2, indCond), 3), ...
                    '-', 'color', [data.cmap(iCond, :) alpha_val], 'LineWidth', 1.5)
                hold on
                % if tt>=data.neural_turn_t_avgCond_perTarg(iCond, iMove)
                %     ind_dir_change = find(data.state_t_perTarg == data.neural_turn_t_avgCond_perTarg(iCond, iMove), 1);
                %     scatter(nanmean(data.state_neural_perTarg{iMove}(ind_dir_change, 1, indCond), 3), ...
                %         nanmean(data.state_neural_perTarg{iMove}(ind_dir_change, 2, indCond), 3), ...
                %         30, 'k', 'MarkerFaceColor', data.cmap(iCond, :), 'LineWidth', 1)
                % end
                hold on
            end
            plot(-10:0.1:10, zeros(size(-10:0.1:10)), 'k-', 'linewidth', 0.5)
            hold on
            plot(zeros(size(-10:0.1:10)), -10:0.1:10, 'k-', 'linewidth', 0.5)
            if strcmp(data.monkey, 'y')
                axis([-2 2 -1 1])
            elseif strcmp(data.monkey, 'j')
                axis([-0.7 0.6 -0.6 0.7])
            end
            xlabel('PC 1')
            ylabel('PC 2')
            title('Neural')
            fixTicks
    
            center_subplot2x2_horizontal();
        
            annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle','none')
        
            annotation('textbox', [1,1,0,0], 'string', ['Slowed x' num2str(round(1000/(nFramePerSec*20)))], ...
                'FitBoxToText', 'on','HorizontalAlignment', 'right', 'LineStyle','none');
        
            subtitle(['Target ' num2str(iMove) ' : t = ' num2str(tt*1e3) ' ms']);
        
            F(iFrame) = getframe(gcf); % store frame for video
            iFrame = iFrame+1; % iterate across conditions
    
            close(f)
    
        end
    end
    
    if data.savefig
        % create the video writer with 1 fps
        writerObj = VideoWriter([data.savepath 'video_neuralTraj_prepSubspace_trialAvg.avi']);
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

end