% Make a video showing the trial-averaged neural trajectories aligned to
% each target onset - but now project onto 2D PC space explaining variance
% across condition AT EVERY TIME POINT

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
vid_extension = 'Motion JPEG AVI'; %'MPEG-4'; %  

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
    
    nFramePerSec = 10; % 10 = slowed x5; 5 = slowed x10
    
    iFrame = 1;
    
    % First compute the PCs and project data at every time point
    % For every constrained movements
    for iMove = 1:data.nMove
        proj_PCs{iMove} = [];
        proj_PCs_perTrial{iMove} = [];
        for ii = 1:length(data.state_perTarg_t.alignedTarg)
            tt = data.state_perTarg_t.alignedTarg(ii);

            ind_tt = findIndex(tt, data.neural_t); % should be = ii

            
            X = squeeze(data.factors_perTarg.m.alignedTarg{iMove}(ind_tt, :, :))';
            X_mean = mean(X);
            coeff = pca(X-X_mean);
            PC1_curr = coeff(:, 1);
            PC2_curr = coeff(:, 2);

            % check that PC directions have not been flipped from previous plot
            if ii>1
                if PC1_curr'*PC1_prev < -0.2 % if obtuse angle, flip PC1
                    disp(['Dot product = ' num2str(PC1_curr'*PC1_prev) ', Flipped PC1 for t = ' num2str(tt*1000) ' ms'])
                    PC1_curr = -PC1_curr;
                end
                if PC2_curr'*PC2_prev < -0.2 % if obtuse angle, flip PC2
                    disp(['Dot product = ' num2str(PC2_curr'*PC2_prev) ', Flipped PC2 for t = ' num2str(tt*1000) ' ms'])
                    PC2_curr = -PC2_curr;
                end
            end
            PC1_prev = PC1_curr;
            PC2_prev = PC2_curr;

            proj_PCs{iMove}(ii, 1, :) = (X-X_mean)*PC1_curr;
            proj_PCs{iMove}(ii, 2, :) = (X-X_mean)*PC2_curr;

            proj_PCs_perTrial{iMove}(ii, 1, :) = (squeeze(data.factors_perTarg_perTrial.m.alignedTarg{iMove}(ind_tt, :, :))'-X_mean)*PC1_curr;
            proj_PCs_perTrial{iMove}(ii, 2, :) = (squeeze(data.factors_perTarg_perTrial.m.alignedTarg{iMove}(ind_tt, :, :))'-X_mean)*PC2_curr;

        end
    end


    % For every constrained movements
    for iMove = 1:data.nMove
        for ii = 1:length(data.state_perTarg_t.alignedTarg)
            tt = data.state_perTarg_t.alignedTarg(ii);

            ind_tt = findIndex(tt, data.neural_t); % should be = ii

            f = figure('Visible', visible);
        
            subplot(2, 2, 1) % raw behavior with target outlines
            scatter(data.hand_x_perTarg.alignedTarg{iMove}(:, ii)-data.target_x(1), ...
                data.hand_y_perTarg.alignedTarg{iMove}(:, ii)-data.target_y(1), ...
                10, data.cmap(data.cond, :), 'filled', 'MarkerFaceAlpha', alpha_val)
            hold on
            % Then plot trial-averages together with the past trace
            for iCond = 1:data.nCond
                indCond = (data.cond == iCond);
                meanRT = nanmean(data.RT(indCond, iMove));
                % current trial-averaged state
                scatter(nanmean(data.hand_x_perTarg.alignedTarg{iMove}(indCond, ii))-data.target_x(1), ...
                    nanmean(data.hand_y_perTarg.alignedTarg{iMove}(indCond, ii))-data.target_y(1), ...
                    100, data.cmap(iCond, :), 'Marker', 'o', 'MarkerFaceColor', ...
                    data.cmap(iCond, :)*(tt>=meanRT) + ~(tt>=meanRT))
                hold on
                % past trial-averaged states as trace
                plot(nanmean(data.hand_x_perTarg.alignedTarg{iMove}(indCond, 1:ii))-data.target_x(1), ...
                    nanmean(data.hand_y_perTarg.alignedTarg{iMove}(indCond, 1:ii))-data.target_y(1), ...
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
            % current single-trials             
            scatter(squeeze(proj_PCs_perTrial{iMove}(ii, 1, :)), ...
                squeeze(proj_PCs_perTrial{iMove}(ii, 2, :)), ...
                10, data.cmap(data.cond, :), 'filled', 'MarkerFaceAlpha', alpha_val)
            hold on
            % Then plot trial-averages together with the past trace
            for iCond = 1:data.nCond
                % current trial-averaged state                
                scatter(proj_PCs{iMove}(ii, 1, iCond), ...
                    proj_PCs{iMove}(ii, 2, iCond), ...
                    100, data.cmap(iCond, :), 'filled')
                hold on
                % past trial-averaged states as trace
                plot(proj_PCs{iMove}(1:ii, 1, iCond), ...
                    proj_PCs{iMove}(1:ii, 2, iCond), ...
                    '-', 'color', [data.cmap(iCond, :) alpha_val], 'LineWidth', 1.5)
                hold on
            end
            plot(-10:0.1:10, zeros(size(-10:0.1:10)), 'k-', 'linewidth', 0.5)
            hold on
            plot(zeros(size(-10:0.1:10)), -10:0.1:10, 'k-', 'linewidth', 0.5)
            if strcmp(data.monkey, 'y')
                axis([-1.7 1.7 -0.7 0.7])
            elseif strcmp(data.monkey, 'j')
                axis([-0.7 0.7 -0.7 0.7])
            end
            xlabel('PC 1')
            ylabel('PC 2')
            title('Neural')
            fixTicks


            subplot(2, 2, 3) % raw behavior with target outlines
            scatter(data.hand_x_perTarg.alignedTarg{iMove}(:, ii)-data.target_x(1), ...
                data.hand_y_perTarg.alignedTarg{iMove}(:, ii)-data.target_y(1), ...
                10, data.cmap(data.cond, :), 'filled', 'MarkerFaceAlpha', alpha_val)
            hold on
            % Then plot trial-averages together with the past trace
            for iCond = 1:data.nCond
                indCond = (data.cond == iCond);
                meanRT = nanmean(data.RT(indCond, iMove));
                % current trial-averaged state
                scatter(nanmean(data.hand_x_perTarg.alignedTarg{iMove}(indCond, ii))-data.target_x(1), ...
                    nanmean(data.hand_y_perTarg.alignedTarg{iMove}(indCond, ii))-data.target_y(1), ...
                    100, data.cmap(iCond, :), 'Marker', 'o', 'MarkerFaceColor', ...
                    data.cmap(iCond, :)*(tt>=meanRT) + ~(tt>=meanRT))
                hold on
                % past trial-averaged states as trace
                plot(nanmean(data.hand_x_perTarg.alignedTarg{iMove}(indCond, 1:ii))-data.target_x(1), ...
                    nanmean(data.hand_y_perTarg.alignedTarg{iMove}(indCond, 1:ii))-data.target_y(1), ...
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


            subplot(2, 2, 4) % raw neural with single-trial and trial avg
            % % Uncomment if want to plot single trials
            % First plot the single trials
            scatter(squeeze(data.proj2D_singletrial_perTarg.alignedTarg{iMove}(ii, 1, :)), ...
                squeeze(data.proj2D_singletrial_perTarg.alignedTarg{iMove}(ii, 2, :)), ...
                10, data.cmap(data.cond, :), 'filled', 'MarkerFaceAlpha', alpha_val)
            hold on
            % Then plot trial-averages together with the past trace
            for iCond = 1:data.nCond
                indCond = (data.cond == iCond);
                % current trial-averaged state
                scatter(nanmean(data.proj2D_singletrial_perTarg.alignedTarg{iMove}(ii, 1, indCond), 3), ...
                    nanmean(data.proj2D_singletrial_perTarg.alignedTarg{iMove}(ii, 2, indCond), 3), ...
                    100, data.cmap(iCond, :), 'filled')
                hold on
                % past trial-averaged states as trace
                plot(nanmean(data.proj2D_singletrial_perTarg.alignedTarg{iMove}(1:ii, 1, indCond), 3), ...
                    nanmean(data.proj2D_singletrial_perTarg.alignedTarg{iMove}(1:ii, 2, indCond), 3), ...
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
                axis([-1.7 1.7 -0.7 0.7])
            elseif strcmp(data.monkey, 'j')
                axis([-0.7 0.7 -0.7 0.7])
            end
            xlabel('PC 1')
            ylabel('PC 2')
            title('Neural')
            fixTicks


            annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle','none')
        
            annotation('textbox', [1,1,0,0], 'string', ['Slowed x' num2str(round(1000/(nFramePerSec*20)))], ...
                'FitBoxToText', 'on','HorizontalAlignment', 'right', 'LineStyle','none');
        
            subtitle(['Target ' num2str(iMove) ' : t = ' num2str(tt*1e3) ' ms']);

            set(gcf,'color','w');
            set(gcf, 'renderer', 'Painters')
            F(iFrame) = getframe(gcf); % store frame for video
            iFrame = iFrame+1; % iterate across conditions
    
            close(f)
    
        end
    end
    
    if data.savefig
        % create the video writer with 1 fps
        writerObj = VideoWriter([data.savepath 'video_neuralTraj_localSubspace_trialAvg'], vid_extension);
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

    clearvars F

end

disp('Done.')