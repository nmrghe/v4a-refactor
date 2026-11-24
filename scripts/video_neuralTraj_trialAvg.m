%% VIDEO_NEURALTRAJ_TRIALAVG - video of the condition-averaged behavior
% and neural trajectories aligned to the onset of every target
%
% Loads data/<session>/<session>_gpfa.mat. One frame per neural bin from
% -200 to +800 ms around the onset of every target (movements one after
% the other). Small dots: single trials, large dots + lines: condition
% averages (hand dots filled after the mean RT). Panels depend on subspace:
% - 'prep'  : hand | PC1-PC2 | PC1-PC3 | PC2-PC3 of the prep subspace
%             -> video_neuralTraj_prepSubspace_trialAvg_3D
% - 'local' : hand | PC1-PC2 of "local" PCs recomputed at every time point
%             (across conditions) | hand | PC1-PC2 of the prep subspace
%             -> video_neuralTraj_localSubspace_trialAvg
% Videos are saved in figs/<session>/neural/ (if savefig).

ccc;
cfg = v4a_config();

%% Parameters
sessions = cfg.sessions;   % default list, see utils/v4a_config.m
savefig = 1;
subspace = 'prep';         % 'prep' or 'local'
vid_extension = 'MPEG-4';  % or 'Motion JPEG AVI'
nFramePerSec = 10;         % 10 = slowed x5; 5 = slowed x10
alpha_val = 0.5;           % transparency of single trials and paths
visible = 'off';           % show every frame while rendering

%% Render every session
for iSession = 1:length(sessions)
    session = sessions{iSession};
    data = loadSession(session, 'gpfa');
    data = initFigureOutput(data, session, 'neural', savefig);
    t = data.state_perTarg_t.alignedTarg;

    iFrame = 1;
    for iMove = 1:data.nMove
        % Trajectories shown in the neural panels: {single trials, condition averages}
        prep2D = data.proj2D_singletrial_perTarg.alignedTarg{iMove};  % time x 2 x trial
        prepPCs = data.projPCs_singletrial_perTarg.alignedTarg{iMove}; % time x PC x trial
        prep2D_cond = conditionAverage(data, prep2D);
        prepPCs_cond = conditionAverage(data, prepPCs);
        if strcmp(subspace, 'local')
            [local_cond, local_trials] = localPCProjections(data, iMove);
        end

        for ii = 1:length(t)
            tt = t(ii);
            f = figure('Visible', visible);

            subplot(2, 2, 1)
            plotHandPanel(data, iMove, ii, tt, alpha_val)
            switch subspace
                case 'prep'
                    subplot(2, 2, 2)
                    plotStatePanel(data, prep2D, prep2D_cond, [1 2], ii, alpha_val, ...
                        struct('y', [-1.7 1.7 -0.7 0.7], 'j', [-0.7 0.7 -0.7 0.7]))
                    subplot(2, 2, 3)
                    plotStatePanel(data, prepPCs, prepPCs_cond, [1 3], ii, alpha_val, ...
                        struct('y', [-1.7 1.7 -1 1], 'j', [-0.7 0.7 -0.6 0.6]))
                    subplot(2, 2, 4)
                    plotStatePanel(data, prepPCs, prepPCs_cond, [2 3], ii, alpha_val, ...
                        struct('y', [-0.7 0.7 -1 1], 'j', [-0.7 0.7 -0.6 0.6]))
                case 'local'
                    subplot(2, 2, 2)
                    plotStatePanel(data, local_trials, local_cond, [1 2], ii, alpha_val, ...
                        struct('y', [-1.7 1.7 -0.7 0.7], 'j', [-0.7 0.7 -0.7 0.7]))
                    subplot(2, 2, 3)
                    plotHandPanel(data, iMove, ii, tt, alpha_val)
                    subplot(2, 2, 4)
                    plotStatePanel(data, prep2D, prep2D_cond, [1 2], ii, alpha_val, ...
                        struct('y', [-1.7 1.7 -0.7 0.7], 'j', [-0.7 0.7 -0.7 0.7]))
            end

            annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle','none')
            annotation('textbox', [1,1,0,0], 'string', ['Slowed x' num2str(round(1000/(nFramePerSec*20)))], ...
                'FitBoxToText', 'on','HorizontalAlignment', 'right', 'LineStyle','none');
            subtitle(['Target ' num2str(iMove) ' : t = ' num2str(tt*1e3) ' ms']);
            set(gcf, 'color', 'w');
            set(gcf, 'renderer', 'Painters')
            F(iFrame) = getframe(gcf); % store the frame
            iFrame = iFrame+1;
            close(f)
        end
    end

    if data.savefig
        switch subspace
            case 'prep',  name = 'video_neuralTraj_prepSubspace_trialAvg_3D';
            case 'local', name = 'video_neuralTraj_localSubspace_trialAvg';
        end
        writerObj = VideoWriter([data.savepath name], vid_extension);
        writerObj.FrameRate = nFramePerSec;
        open(writerObj);
        for i = 1:length(F)
            frame = F(i);
            writeVideo(writerObj, frame);
        end
        close(writerObj);
    end
    clearvars F
end

disp('Done.')

%% Local functions

function X_cond = conditionAverage(data, X)
% Average of X [time x dim x trial] over the trials of every condition
% -> [time x dim x nCond]
    for iCond = 1:data.nCond
        X_cond(:, :, iCond) = nanmean(X(:, :, data.cond == iCond), 3);
    end
end

function [proj_cond, proj_trials] = localPCProjections(data, iMove)
% At every time point, PCA of the condition-averaged factors (across
% conditions), and projection of the condition averages and of the single
% trials on the top 2 PCs. PC signs are flipped when they reverse between
% consecutive time points (dot product < -0.2).
% proj_cond : [time x 2 x nCond], proj_trials : [time x 2 x nTrial]
    proj_cond = [];
    proj_trials = [];
    for ii = 1:length(data.state_perTarg_t.alignedTarg)
        tt = data.state_perTarg_t.alignedTarg(ii);
        ind_tt = findIndex(tt, data.neural_t); % should be = ii
        X = squeeze(data.factors_perTarg.m.alignedTarg{iMove}(ind_tt, :, :))'; % cond x factor
        X_mean = mean(X);
        coeff = pca(X-X_mean);
        PC1_curr = coeff(:, 1);
        PC2_curr = coeff(:, 2);
        if ii > 1
            if PC1_curr'*PC1_prev < -0.2
                disp(['Dot product = ' num2str(PC1_curr'*PC1_prev) ', Flipped PC1 for t = ' num2str(tt*1000) ' ms'])
                PC1_curr = -PC1_curr;
            end
            if PC2_curr'*PC2_prev < -0.2
                disp(['Dot product = ' num2str(PC2_curr'*PC2_prev) ', Flipped PC2 for t = ' num2str(tt*1000) ' ms'])
                PC2_curr = -PC2_curr;
            end
        end
        PC1_prev = PC1_curr;
        PC2_prev = PC2_curr;

        proj_cond(ii, 1, :) = (X-X_mean)*PC1_curr;
        proj_cond(ii, 2, :) = (X-X_mean)*PC2_curr;
        X_trials = squeeze(data.factors_perTarg_perTrial.m.alignedTarg{iMove}(ind_tt, :, :))'; % trial x factor
        proj_trials(ii, 1, :) = (X_trials-X_mean)*PC1_curr;
        proj_trials(ii, 2, :) = (X_trials-X_mean)*PC2_curr;
    end
end

function plotHandPanel(data, iMove, ii, tt, alpha_val)
% Hand position of every trial at time ii, condition averages (filled
% after the mean RT of the condition) and their paths; targets filled at t = 0
    hx = data.hand_x_perTarg.alignedTarg{iMove} - data.target_x(1); % trial x time
    hy = data.hand_y_perTarg.alignedTarg{iMove} - data.target_y(1);
    scatter(hx(:, ii), hy(:, ii), 10, data.cmap(data.cond, :), 'filled', 'MarkerFaceAlpha', alpha_val)
    hold on
    for iCond = 1:data.nCond
        indCond = (data.cond == iCond);
        meanRT = nanmean(data.RT(indCond, iMove));
        scatter(nanmean(data.hand_x_perTarg.alignedTarg{iMove}(indCond, ii))-data.target_x(1), ...
            nanmean(data.hand_y_perTarg.alignedTarg{iMove}(indCond, ii))-data.target_y(1), ...
            100, data.cmap(iCond, :), 'Marker', 'o', 'MarkerFaceColor', ...
            data.cmap(iCond, :)*(tt>=meanRT) + ~(tt>=meanRT))
        hold on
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
    xlabel('Hand x')
    ylabel('Hand y')
    title('Behavior')
    fixTicks;
end

function plotStatePanel(data, X_trials, X_cond, dims, ii, alpha_val, axisLim)
% Neural states at time ii in the plane of dimensions dims: single trials
% (small), condition averages (large) and their paths up to ii.
% axisLim.(monkey) gives the axis limits of the panel
    d1 = dims(1); d2 = dims(2);
    scatter(squeeze(X_trials(ii, d1, :)), squeeze(X_trials(ii, d2, :)), ...
        10, data.cmap(data.cond, :), 'filled', 'MarkerFaceAlpha', alpha_val)
    hold on
    for iCond = 1:data.nCond
        scatter(X_cond(ii, d1, iCond), X_cond(ii, d2, iCond), 100, data.cmap(iCond, :), 'filled')
        hold on
        plot(X_cond(1:ii, d1, iCond), X_cond(1:ii, d2, iCond), ...
            '-', 'color', [data.cmap(iCond, :) alpha_val], 'LineWidth', 1.5)
        hold on
    end
    plot(-10:0.1:10, zeros(size(-10:0.1:10)), 'k-', 'linewidth', 0.5) % axes through 0
    hold on
    plot(zeros(size(-10:0.1:10)), -10:0.1:10, 'k-', 'linewidth', 0.5)
    if isfield(axisLim, data.monkey)
        axis(axisLim.(data.monkey))
    end
    xlabel(['PC ' num2str(d1)])
    ylabel(['PC ' num2str(d2)])
    title('Neural')
    fixTicks
end
