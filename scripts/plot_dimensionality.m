%% PLOT_DIMENSIONALITY - dimensionality of the population activity over time
%
% Loads data/<session>/<session>_gpfa.mat and plots, aligned to target
% onset (top row) and movement onset (bottom row), one column per movement:
% - participationRatio : participation ratio of the condition-averaged PSTHs
%                        (see getParticipationRatio), with bootstrap CI
% - varexplained_perPC_topNPCs : cumulative variance explained by the top PCs
% - varexplained_cumulative_topNPCs : variance explained by the top nPCs PCs, with CI
% Figures are saved in figs/<session>/neural/dimensionality/ (if savefig).

ccc;
cfg = v4a_config();

%% Parameters
sessions = cfg.sessions; % default list, see utils/v4a_config.m
savefig = 1;
nPCs_max = 10; % # PCs shown in the cumulative variance explained
nPCs = 2;      % # PCs for the variance explained with CI

%% Plot every session
for iSession = 1:length(sessions)
    session = sessions{iSession};
    data = loadSession(session, 'gpfa');
    data = initFigureOutput(data, session, 'neural/dimensionality', savefig);

    plotParticipationRatio(data)
    plotVarExplained(data, nPCs_max)
    plotVarExplained_nPCs(data, nPCs)
end

%% Local functions

function plotParticipationRatio(data)
% Participation ratio over time (mean and CI across bootstraps)
    openFigure(data);
    alignments = {'alignedTarg', 'alignedMove'};
    for iMove = 1:data.nMove
        for iAlign = 1:2
            alignment = alignments{iAlign};
            subplot(2, data.nMove, (iAlign-1)*data.nMove + iMove)
            [t, ok] = validTimes(data, alignment, iMove);
            plot(t, mean(data.PR.(alignment){iMove}(ok, :), 2), 'k-')
            hold on
            ciplot(data.PR_lower.(alignment){iMove}(ok), data.PR_upper.(alignment){iMove}(ok), t, 'k')
            hold on
            decoratePanel(data, alignment, iMove, 2, [0 10], 'Participation ratio')
        end
    end
    finishFigure(data, 'Dimensionality of neural dynamics', 'participationRatio')
end

function plotVarExplained(data, nPCs_max)
% Cumulative variance explained by each of the top nPCs_max PCs (mean across bootstraps)
    openFigure(data);
    alignments = {'alignedTarg', 'alignedMove'};
    for iMove = 1:data.nMove
        for iAlign = 1:2
            alignment = alignments{iAlign};
            subplot(2, data.nMove, (iAlign-1)*data.nMove + iMove)
            [t, ok] = validTimes(data, alignment, iMove);
            plot(t, cumsum(mean(data.VarExplained.(alignment){iMove}(ok, 1:nPCs_max, :), 3), 2), 'k-')
            hold on
            decoratePanel(data, alignment, iMove, 80, [0 100], 'Variance Explained (%)')
        end
    end
    finishFigure(data, ['Variance explained by top ' num2str(nPCs_max) ' PCs'], ...
        ['varexplained_perPC_top' num2str(nPCs_max) 'PCs'])
end

function plotVarExplained_nPCs(data, nPCs)
% Variance explained by the top nPCs PCs together (mean and CI across bootstraps)
    openFigure(data);
    alignments = {'alignedTarg', 'alignedMove'};
    for iMove = 1:data.nMove
        for iAlign = 1:2
            alignment = alignments{iAlign};
            subplot(2, data.nMove, (iAlign-1)*data.nMove + iMove)
            [t, ok] = validTimes(data, alignment, iMove);
            c = cumsum(mean(data.VarExplained.(alignment){iMove}(ok, 1:nPCs, :), 3), 2);
            c_lower = cumsum(data.VarExplained_lower.(alignment){iMove}(ok, 1:nPCs), 2);
            c_upper = cumsum(data.VarExplained_upper.(alignment){iMove}(ok, 1:nPCs), 2);
            plot(t, c(:, nPCs), 'k-')
            hold on
            ciplot(c_lower(:, nPCs), c_upper(:, nPCs), t, 'k')
            hold on
            decoratePanel(data, alignment, iMove, 80, [0 100], 'Variance Explained (%)')
        end
    end
    finishFigure(data, ['Variance explained by top ' num2str(nPCs) ' PCs'], ...
        ['varexplained_cumulative_top' num2str(nPCs) 'PCs'])
end

function openFigure(data)
% Full-screen figure for the landing task (3 movements), regular otherwise
    if strcmp(data.task, 'land')
        fig_fullscreen;
    else
        figure;
    end
end

function [t, ok] = validTimes(data, alignment, iMove)
% Time bins where the PR could be computed (excludes the window edges)
    ok = ~isnan(data.PR_lower.(alignment){iMove});
    t = data.psth_perTarg_t.(alignment)(ok);
end

function decoratePanel(data, alignment, iMove, yRef, yLim, yLabel)
% Reference line at yRef, labels, and a title on the top row only
    t = data.psth_perTarg_t.(alignment);
    line([t(1) t(end)], [yRef yRef], 'LineStyle', '--', 'Color', 'r')
    ylim(yLim)
    xlabel(['Time from ' alignment(8:end) ' onset (s)'])
    ylabel(yLabel)
    if strcmp(alignment, 'alignedTarg')
        title(['Target ' num2str(iMove)])
    end
    fixTicks
end

function finishFigure(data, figTitle, filename)
% Figure title, session name, and save
    subtitle(figTitle);
    fixTicks;
    annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle', 'none');
    saveFigure(gcf, data, filename)
end
