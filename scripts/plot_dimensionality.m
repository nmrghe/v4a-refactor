% Plot the dimensionality of the data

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
    data.savepath = ['../figs/' session '/neural/dimensionality/'];
    data.savefig = savefig;
    if ~exist(data.savepath, 'dir') && data.savefig
        mkdir(data.savepath)
        mkdir([data.savepath '/vectorized'])
    end 
    
    % Plot participation ratio
    plotPaticipationRatio(data)
    
    % Plot variance explained by all top PCs
    nPCs_max = 10;
    plotVarExplained(data, nPCs_max)
    
    % Plot variance explained by top n PCs
    nPCs = 2;
    plotVarExplained_nPCs(data, nPCs)

end


%% Plotting functions

function plotVarExplained(data, nPCs_max)
    
    switch data.task 
        case 'land' 
            fig_fullscreen;
        case 'codraw'
            figure;
    end
    for iMove = 1:data.nMove
        subplot(2, data.nMove, iMove)
        alignment = 'alignedTarg';
        is_notnan = ~isnan(data.PR_lower.(alignment){iMove});
        plot(data.psth_perTarg_t.(alignment)(is_notnan), cumsum(mean(data.VarExplained.(alignment){iMove}(is_notnan, 1:nPCs_max, :), 3), 2), 'k-')
        hold on
        line([data.psth_perTarg_t.(alignment)(1) data.psth_perTarg_t.(alignment)(end)], [80 80], 'LineStyle', '--', 'Color', 'r')
        ylim([0 100])
        xlabel(['Time from ' alignment(8:end) ' onset (s)'])
        ylabel('Variance Explained (%)')
        title(['Target ' num2str(iMove)])
        fixTicks

        subplot(2, data.nMove, data.nMove+iMove)
        alignment = 'alignedMove';
        is_notnan = ~isnan(data.PR_lower.(alignment){iMove});
        plot(data.psth_perTarg_t.(alignment)(is_notnan), cumsum(mean(data.VarExplained.(alignment){iMove}(is_notnan, 1:nPCs_max, :), 3), 2), 'k-')
        hold on
        line([data.psth_perTarg_t.(alignment)(1) data.psth_perTarg_t.(alignment)(end)], [80 80], 'LineStyle', '--', 'Color', 'r')
        ylim([0 100])
        xlabel(['Time from ' alignment(8:end) ' onset (s)'])
        ylabel('Variance Explained (%)')
        fixTicks
    end
    
    subtitle(['Variance explained by top ' num2str(nPCs_max) ' PCs']);
    fixTicks;

    annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle', 'none');

    % save the plots as a pdf file
    filename = ['varexplained_perPC_top' num2str(nPCs_max) 'PCs'];
    if data.savefig
        exportgraphics(gcf, [data.savepath filename '.pdf'])
        set(gcf, 'renderer', 'Painters')
        exportgraphics(gcf, [data.savepath 'vectorized/' filename '.pdf'])
    end
end


function plotVarExplained_nPCs(data, nPCs)
    
    switch data.task 
        case 'land' 
            fig_fullscreen;
        case 'codraw'
            figure;
    end
    for iMove = 1:data.nMove
        subplot(2, data.nMove, iMove)
        alignment = 'alignedTarg';
        is_notnan = ~isnan(data.PR_lower.(alignment){iMove});
        c = cumsum(mean(data.VarExplained.(alignment){iMove}(is_notnan, 1:nPCs, :), 3), 2);
        c_lower = cumsum(data.VarExplained_lower.(alignment){iMove}(is_notnan, 1:nPCs), 2);
        c_upper = cumsum(data.VarExplained_upper.(alignment){iMove}(is_notnan, 1:nPCs), 2);
        plot(data.psth_perTarg_t.(alignment)(is_notnan), c(:, nPCs), 'k-')
        hold on
        ciplot(c_lower(:, nPCs), c_upper(:, nPCs), data.psth_perTarg_t.(alignment)(is_notnan), 'k')
        hold on
        line([data.psth_perTarg_t.(alignment)(1) data.psth_perTarg_t.(alignment)(end)], [80 80], 'LineStyle', '--', 'Color', 'r')
        ylim([0 100])
        xlabel(['Time from ' alignment(8:end) ' onset (s)'])
        ylabel('Variance Explained (%)')
        title(['Target ' num2str(iMove)])
        fixTicks

        subplot(2, data.nMove, data.nMove+iMove)
        alignment = 'alignedMove';
        is_notnan = ~isnan(data.PR_lower.(alignment){iMove});
        c = cumsum(mean(data.VarExplained.(alignment){iMove}(is_notnan, 1:nPCs, :), 3), 2);
        c_lower = cumsum(data.VarExplained_lower.(alignment){iMove}(is_notnan, 1:nPCs), 2);
        c_upper = cumsum(data.VarExplained_upper.(alignment){iMove}(is_notnan, 1:nPCs), 2);
        plot(data.psth_perTarg_t.(alignment)(is_notnan), c(:, 2), 'k-')
        hold on
        ciplot(c_lower(:, nPCs), c_upper(:, nPCs), data.psth_perTarg_t.(alignment)(is_notnan), 'k')
        hold on
        line([data.psth_perTarg_t.(alignment)(1) data.psth_perTarg_t.(alignment)(end)], [80 80], 'LineStyle', '--', 'Color', 'r')
        ylim([0 100])
        xlabel(['Time from ' alignment(8:end) ' onset (s)'])
        ylabel('Variance Explained (%)')
        fixTicks
    end
    
    subtitle(['Variance explained by top ' num2str(nPCs) ' PCs']);
    fixTicks;

    annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle', 'none');

    % save the plots as a pdf file
    filename = ['varexplained_cumulative_top' num2str(nPCs) 'PCs'];
    if data.savefig
        exportgraphics(gcf, [data.savepath filename '.pdf'])
        set(gcf, 'renderer', 'Painters')
        exportgraphics(gcf, [data.savepath 'vectorized/' filename '.pdf'])
    end
end

function plotPaticipationRatio(data)
    
    switch data.task 
        case 'land' 
            fig_fullscreen;
        case 'co-draw'
            figure;
    end
    for iMove = 1:data.nMove
        subplot(2, data.nMove, iMove)
        alignment = 'alignedTarg';
        is_notnan = ~isnan(data.PR_lower.(alignment){iMove});
        plot(data.psth_perTarg_t.(alignment)(is_notnan), mean(data.PR.(alignment){iMove}(is_notnan, :), 2), 'k-')
        hold on
        ciplot(data.PR_lower.(alignment){iMove}(is_notnan), data.PR_upper.(alignment){iMove}(is_notnan), data.psth_perTarg_t.(alignment)(is_notnan), 'k')
        hold on
        line([data.psth_perTarg_t.(alignment)(1) data.psth_perTarg_t.(alignment)(end)], [2 2], 'LineStyle', '--', 'Color', 'r')
        ylim([0 10])
        xlabel(['Time from ' alignment(8:end) ' onset (s)'])
        ylabel('Participation ratio')
        title(['Target ' num2str(iMove)])
        fixTicks

        subplot(2, data.nMove, data.nMove+iMove)
        alignment = 'alignedMove';
        is_notnan = ~isnan(data.PR_lower.(alignment){iMove});
        plot(data.psth_perTarg_t.(alignment)(is_notnan), mean(data.PR.(alignment){iMove}(is_notnan, :), 2), 'k-')
        hold on
        ciplot(data.PR_lower.(alignment){iMove}(is_notnan), data.PR_upper.(alignment){iMove}(is_notnan), data.psth_perTarg_t.(alignment)(is_notnan), 'k')
        hold on
        line([data.psth_perTarg_t.(alignment)(1) data.psth_perTarg_t.(alignment)(end)], [2 2], 'LineStyle', '--', 'Color', 'r')
        ylim([0 10])
        xlabel(['Time from ' alignment(8:end) ' onset (s)'])
        ylabel('Participation ratio')
        fixTicks
    end
    
    subtitle(['Dimensionality of neural dynamics']);
    fixTicks;

    annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle', 'none');

    % save the plots as a pdf file
    filename = ['participationRatio'];
    if data.savefig
        exportgraphics(gcf, [data.savepath filename '.pdf'])
        set(gcf, 'renderer', 'Painters')
        exportgraphics(gcf, [data.savepath 'vectorized/' filename '.pdf'])
    end
end