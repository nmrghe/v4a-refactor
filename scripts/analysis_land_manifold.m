% Test the goodness of fit of the neural manifold for the landing task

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

    % Load session of interest
    predictors = ...
        {...
        'target'
        'maxVel'
        'maxAccel'
        };
    
    nPredictor = length(predictors);
    for iPredictor = 1:nPredictor
        data.predictor = predictors{iPredictor};
    
        % Setup everything for saving the figures
        data.savepath = ['../figs/' session '/neural/manifold/' data.predictor '/'];
        data.savefig = savefig;
        if ~exist(data.savepath, 'dir') && data.savefig
            mkdir(data.savepath)
            mkdir([data.savepath '/vectorized'])
        end
        
        % temporary
        data = getManifold(data);
        
        % Plot the ICs with their predictions based only on center-out manifold
        manifold = data.manifold_centerout;
        filename = 'IC_perTarg_predictions_centerout';
        figtitle = 'Manifold fitted to center-out only';
        plotICperTarg(data, manifold, filename, figtitle)
        
        % Plot the ICs with their predictions based on manifold fitted to all
        manifold = data.manifold;
        filename = 'IC_perTarg_predictions';
        figtitle = 'Manifold fitted to ALL targets';
        plotICperTarg(data, manifold, filename, figtitle)
        
        % Plot the set of initial conditions along with the fitted manifold
        plotICmanifold(data)
        
        if strcmp(data.task, 'land')
            % Compute the fitting errors between predicted and actual ICs when using
            % the manifold based on 1) center-out, 2) all targets, 3) shuffled control
            error_perCond{iPredictor} = plotManifoldFittingError(data);
        end
    end
    
    if strcmp(data.task, 'land')
        data.error_perCond = error_perCond;
        % Setup everything for saving the figures
        data.savepath = ['../figs/' session '/neural/manifold/'];
        if ~exist(data.savepath, 'dir') && data.savefig
            mkdir(data.savepath)
            mkdir([data.savepath '/vectorized'])
        end
        plotErrorAcrossPredictors(data, predictors);
    end

end


%% Functions

function plotErrorAcrossPredictors(data, predictors)
    
    figure
    for iPredictor = 1:length(predictors)
        XX = reshape(data.error_perCond{iPredictor}(:, 2:3), [], 1);
        bar(iPredictor, mean(XX), 'FaceColor', 'k')
        hold on
        errorbar(iPredictor, mean(XX), 1.96*std(XX)/sqrt(size(XX, 1)), 'r.', 'LineWidth', 1.5);%, 'CapSize', 0);
    end
    xticks([1 2 3]);
    xticklabels({'target dir', 'hand dir @maxVel', 'hand dir @maxAccel'});
    xtickangle(15)
    hold on
    ylabel('Residual error (a.u.)')
    ylim([0 0.5])
    title('Manifold fitted based target vs hand directions')
    fixTicks

    % save the plots as a pdf file
    filename = 'manifold_fitting_handVStarget_dir';
    if data.savefig
        exportgraphics(gcf, [data.savepath filename '.pdf'])
        % set(gcf, 'renderer', 'Painters')
        % exportgraphics(gcf, [data.savepath 'vectorized/' filename '.pdf'])
    end
end

function error_perCond = plotManifoldFittingError(data)
% Compute the residual error after fitting the manifold by measuring the
% distance between predicted and actual IC for each condition (excluding
% the center-out part since it is used to compute the manifold)
     
    error = [];
    for iMove = 1:data.nMove % exclude center-out target ??
        for iCond = 1:data.nCond
            IC = squeeze(data.IC{iMove}(iCond, :, :))'; % nBoot x 2
            reach_dir = data.polygon_dir((iMove-1)*data.nCond+iCond);
            IC_predict_centerout = data.manifold_centerout(reach_dir+1, :); % 1x2
            IC_predict = data.manifold(reach_dir+1, :); % 1x2
            % generate shuffled data by shuffling the reach direction
            IC_shuffled = data.manifold(datasample(data.polygon_dir(data.nCond+1:end), size(IC, 1))+1, :); % nBoot x 2
            error_all = sqrt(sum((IC-IC_predict).^2, 2));
            error_centerout = sqrt(sum((IC-IC_predict_centerout).^2, 2));
            error_shuffled = sqrt(sum((IC-IC_shuffled).^2, 2));
            error = [error; mean(error_shuffled) mean(error_centerout) mean(error_all)];
            error_perCond(iCond, iMove) = mean(error_all);
        end
    end
   
    figure;
    bar(mean(error), 'FaceColor', 'k')
    xticks([1 2 3]);
    xticklabels({'shuffled', 'centerout only', 'all directions'});
    hold on
    errorbar(mean(error), 1.96*std(error)/sqrt(size(error, 1)), 'r.', 'LineWidth', 1.5);%, 'CapSize', 0);
    ylabel('Residual error (a.u.)')
    title('Manifold fitted on centerout vs all directions')
    fixTicks
    [~, pval.shuffledVScenterout] = ttest(error(:, 1), error(:, 2));
    [~, pval.shuffledVSall] = ttest(error(:, 1), error(:, 3));
    [~, pval.centeroutVSall] = ttest(error(:, 2), error(:, 3));

    annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle', 'none');

    % save the plots as a pdf file
    filename = 'manifold_fitting_comparison';
    if data.savefig
        exportgraphics(gcf, [data.savepath filename '.pdf'])
        set(gcf, 'renderer', 'Painters')
        exportgraphics(gcf, [data.savepath 'vectorized/' filename '.pdf'])
    end

    % Plot the results a bit differently showing chance level and best
    % possible level
    figure;
    chance_low = mean(error(:, 1))-1.96*std(error(:, 1))/sqrt(size(error, 1));
    chance_high = mean(error(:, 1))+1.96*std(error(:, 1))/sqrt(size(error, 1));
    best_low = mean(error(:, 3))-1.96*std(error(:, 3))/sqrt(size(error, 1));
    best_high = mean(error(:, 3))+1.96*std(error(:, 3))/sqrt(size(error, 1));
    x = 0:0.1:2;
    plot(x, chance_low*ones(size(x)), 'k--')
    hold on
    plot(x, chance_high*ones(size(x)), 'k--')
    hold on
    plot(x, best_low*ones(size(x)), 'k--')
    hold on
    plot(x, best_high*ones(size(x)), 'k--')
    hold on
    bar(mean(error(:, 2)), 'FaceColor', 'k', 'FaceAlpha', 0.3, 'BarWidth', 0.2)
    hold on
    errorbar(mean(error(:, 2)), 1.96*std(error(:, 2))/sqrt(size(error(:, 2), 1)), 'r.', 'LineWidth', 1.5)%, 'CapSize', 0);
    ylabel('Residual error (a.u.)')
    title('Manifold fitted on centerout vs all directions')
    xlim([0.5 1.5])
    set(gca,'xtick',[])
    set(gca,'xticklabel',[])
    fixTicks

    annotation('textbox', datc2figc([0.5 (chance_high+chance_low)/2 0 0]), 'string', 'null', 'FontSize', 14, 'VerticalAlignment','middle')
    annotation('textbox', datc2figc([0.5 (best_high+best_low)/2 0 0]), 'string', 'best', 'FontSize', 14, 'VerticalAlignment','middle')

    annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle', 'none');

    % save the plots as a pdf file
    filename = 'manifold_fitting_comparison2';
    if data.savefig
        exportgraphics(gcf, [data.savepath filename '.pdf'])
        set(gcf, 'renderer', 'Painters')
        exportgraphics(gcf, [data.savepath 'vectorized/' filename '.pdf'])
    end
    
end

function plotICperTarg(data, manifold, filename, figtitle)

    fig_fullscreen; 
    offset = 0.03;
    switch data.fname
        case 'j210702-land'
            ax_lim_behav = [-1.5 1.5 -1.5 1.5];
            ax_lim_neural = [-0.8 0.7 -0.7 0.8];
        case 'y180911-land'
            ax_lim_behav = [-1.5 1.5 -1.5 1.5];
            ax_lim_neural = [-1 1 -1 1];
        case 'y180410-codraw'
            ax_lim_behav = [-1.5 1.5 -1.5 1.5];
            ax_lim_neural = [-1.3 1 -0.5 0.5];
        case 'j210805-codraw'
            ax_lim_behav = [-1.5 1.5 -1.5 1.5];
            ax_lim_neural = [-0.5 0.6 -0.5 0.6];
    end

    for iMove = 1:data.nMove
        subplot(3, 4, iMove) % first row for hand space
        for iCond = 1:data.nCond
            scatter(data.polygon_behav((iMove-1)*data.nCond+iCond, 1)+(mod(iCond, 2)-1)*offset, ...
                    data.polygon_behav((iMove-1)*data.nCond+iCond, 2)+(mod(iCond, 2)-1)*offset, ...
                    100, data.cmap(iCond, :), 'filled');
            hold on
        end
        axis(ax_lim_behav)
        xlabel('Dim x')
        ylabel('Dim y')
        if iMove==1
            title(['Target #' num2str(iMove) ' - center-out'])
        else
            title(['Target #' num2str(iMove)])
        end
        fixTicks

        subplot(3, 4, 4+iMove) % second row for predicted IC in neural space
        for iCond = 1:data.nCond
            reach_dir = data.polygon_dir((iMove-1)*data.nCond+iCond);
            scatter(manifold(reach_dir+1, 1)+(mod(iCond, 2)-1)*offset, ...
                    manifold(reach_dir+1, 2)+(mod(iCond, 2)-1)*offset, ...
                    100, data.cmap(iCond, :), 'filled');
            hold on
        end
        axis(ax_lim_neural)
        xlabel('PC1')
        ylabel('PC2')
        fixTicks
        
        subplot(3, 4, 8+iMove) % third row for measured IC in neural space
        % % Uncomment if want to plot variance across trials
        % scatter(data.IC_per_trial{iMove}(:, 1), data.IC_per_trial{iMove}(:, 2), 10, data.cmap(data.cond, :), 'filled', 'MarkerFaceAlpha', 0.3)
        % hold on
        for iCond = 1:data.nCond
            scatter(squeeze(data.IC{iMove}(iCond, 1, :)), squeeze(data.IC{iMove}(iCond, 2, :)), 10, data.cmap(iCond, :), 'filled', 'MarkerFaceAlpha', 0.3)
            hold on
            scatter(nanmean(data.IC{iMove}(iCond, 1, :), 3), nanmean(data.IC{iMove}(iCond, 2, :), 3), 100, data.cmap(iCond, :), 'filled')
            hold on
        end
        axis(ax_lim_neural)
        xlabel('PC1')
        ylabel('PC2')
        fixTicks
    end
    
    subplot(3, 4, 4) % also plot all targets first row
    scatter(data.polygon_behav(:, 1), data.polygon_behav(:, 2), ...
            100, data.cmap2(data.polygon_dir+1, :), 'filled');
    axis(ax_lim_behav)
    xlabel('Dim x')
    ylabel('Dim y')
    title('ALL Targets')
    fixTicks

    subplot(3, 4, 8) % also plot all targets second row
    scatter(manifold(data.polygon_dir+1, 1), manifold(data.polygon_dir+1, 2), ...
            100, data.cmap2(data.polygon_dir+1, :), 'filled');
    axis(ax_lim_neural)
    xlabel('PC1')
    ylabel('PC2')
    fixTicks

    subplot(3, 4, 12) % also plot all targets third row
    % Uncomment if want to plot the variance across bootstraps as well
    for iMove = 1:data.nMove
        % % Uncomment if want to plot variance across trials
        % scatter(data.IC_per_trial{iMove}(:, 1), data.IC_per_trial{iMove}(:, 2), 10, data.cmap2(data.reach_dir(:, iMove)+1, :), 'filled', 'MarkerFaceAlpha', 0.3)
        % hold on;
        for iCond = 1:data.nCond
            reach_dir = data.polygon_dir((iMove-1)*data.nCond+iCond);%mean(data.reach_dir(data.cond==iCond, iMove)); 
            scatter(squeeze(data.IC{iMove}(iCond, 1, :)), squeeze(data.IC{iMove}(iCond, 2, :)), 10, data.cmap2(reach_dir+1, :), 'filled', 'MarkerFaceAlpha', 0.3)
            hold on
        end
    end
    scatter(data.polygon_neural(:, 1), data.polygon_neural(:, 2), ...
            100, data.cmap2(data.polygon_dir+1, :), 'filled');
    axis(ax_lim_neural)
    xlabel('PC1')
    ylabel('PC2')
    fixTicks

    subtitle(figtitle);
    fixTicks;

    annstr = sprintf('Behavioral space\n(Data)');%'Neural predictions'; % annotation text
    annpos = [0 0.75 0.1 0.1]; % annotation position in figure coordinates
    ha = annotation('textbox',annpos,'string',annstr, 'FontSize', 14, 'LineStyle', 'none');
    ha.HorizontalAlignment = 'center';

    annstr = sprintf('Neural space\n(Predictions)');%'Neural predictions'; % annotation text
    annpos = [0 0.445 0.1 0.1]; % annotation position in figure coordinates
    ha = annotation('textbox',annpos,'string',annstr, 'FontSize', 14, 'LineStyle', 'none');
    ha.HorizontalAlignment = 'center';

    annstr = sprintf('Neural space\n(Data)');%'Neural predictions'; % annotation text
    annpos = [0 0.145 0.1 0.1]; % annotation position in figure coordinates
    ha = annotation('textbox',annpos,'string',annstr, 'FontSize', 14, 'LineStyle', 'none');
    ha.HorizontalAlignment = 'center';

    annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle', 'none');

    % save the plots as a pdf file
    if data.savefig
        exportgraphics(gcf, [data.savepath filename '.pdf'])
        set(gcf, 'renderer', 'Painters')
        exportgraphics(gcf, [data.savepath 'vectorized/' filename '.pdf'])
    end

end

function plotICmanifold(data)
    figure; 
    for iMove = 1:data.nMove        
        for iCond = 1:data.nCond
            reach_dir = data.polygon_dir((iMove-1)*data.nCond+iCond);%mean(data.reach_dir(data.cond==iCond, iMove)); 
            scatter(data.IC_per_trial{iMove}(data.cond==iCond, 1), data.IC_per_trial{iMove}(data.cond==iCond, 2), 10, data.cmap2(reach_dir+1, :), 'filled', 'MarkerFaceAlpha', 0.3)
            hold on
            scatter(nanmean(data.IC{iMove}(iCond, 1, :), 3), nanmean(data.IC{iMove}(iCond, 2, :), 3), 100, data.cmap2(reach_dir+1, :), 'filled')
            hold on
        end
        scatter(data.manifold(:, 1), data.manifold(:, 2), 10, data.cmap2, "filled")
        % axis([-1.5 1.5 -0.6 0.6])
        colormap(data.cmap2); c = colorbar('Ticks',[0,0.25,0.5,0.75,1],...
        'TickLabels',{'0°','90°','180°','240°','360°'});
        c.FontSize = 10;
    end
    xlabel('PC1')
    ylabel('PC2')
    title('IC manifold')
    fixTicks

    annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle', 'none');

    % save the plots as a pdf file
    filename = 'IC_manifold';
    if data.savefig
        exportgraphics(gcf, [data.savepath filename '.pdf'])
        set(gcf, 'renderer', 'Painters')
        exportgraphics(gcf, [data.savepath 'vectorized/' filename '.pdf'])
    end 
end