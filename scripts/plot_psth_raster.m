%% PLOT_PSTH_RASTER - single-unit PSTHs/rasters and GPFA factors aligned
% to target or movement onset
%
% Loads data/<session>/<session>_gpfa.mat and plots the figures selected
% below, one pdf page per unit / factor, with one column per movement.
% Figures are saved in figs/<session>/neural/psth/ (if savefig).
%
% Available figures (set to true to produce them):
% - prepStates       : single-trial and condition-averaged prep states (the
%                      structure the prep subspace PCA is computed on)
% - psthRaster.(a)   : PSTH per condition (+ CI) and raster sorted by condition
% - factors.(a)      : GPFA factors per condition (+ CI)
% for a = alignedTarg (target onset) or alignedMove (movement onset)

ccc;
cfg = v4a_config();

%% Parameters
sessions = cfg.sessions; % default list, see utils/v4a_config.m
savefig = 1;
display = 'off';         % show the figures while plotting

plots.prepStates = false;
plots.psthRaster.alignedTarg = false;
plots.psthRaster.alignedMove = true;
plots.factors.alignedTarg = false;
plots.factors.alignedMove = true;

%% Plot every session
for iSession = 1:length(sessions)
    session = sessions{iSession};
    data = loadSession(session, 'gpfa');
    data = initFigureOutput(data, session, 'neural/psth', savefig);

    if plots.prepStates, plotPrepStates(data); end
    for alignment = {'alignedTarg', 'alignedMove'}
        if plots.psthRaster.(alignment{1}), plotRasterPSTH_perTarg(data, alignment{1}, display); end
    end
    for alignment = {'alignedTarg', 'alignedMove'}
        if plots.factors.(alignment{1}), plotFactors_perTarg(data, alignment{1}, display); end
    end
end

%% Local functions

function plotFactors_perTarg(data, alignment, display)
% One page per GPFA factor: condition-averaged factor (+ CI) for every movement
    for iRec = 1:data.nRec
        rec = data.recordings{iRec};
        for iFactor = 1:size(data.factors.(rec), 2)
            f = fig_fullscreen;
            f.Visible = display;
            ax = gobjects(data.nMove, 1);
            for iMove = 1:data.nMove
                ax(iMove) = subplot(2, data.nMove, iMove);
                plotCondMeansCI(data, data.factors_perTarg_t.(alignment), ...
                    data.factors_perTarg_bootstrap.(rec).(alignment){iMove}, iFactor)
                decorateTimePanel(ax(iMove), alignment, data.factors_perTarg_win.(alignment), 'Activity (a.u.)', iMove)
            end
            linkaxes(ax, 'y')
            finishPage(data, ['Factor ' num2str(iFactor)], ['factors_' rec '_' alignment], iFactor>1)
            close(f)
            disp(['Saved factor #' num2str(iFactor)])
        end
    end
    disp('Done.')
end

function plotRasterPSTH_perTarg(data, alignment, display)
% One page per unit: PSTH per condition (+ CI, top) and raster with the
% trials grouped by condition (bottom), for every movement
    for iRec = 1:data.nRec
        rec = data.recordings{iRec};
        for iClust = 1:length(data.id_clust.(rec))
            f = fig_fullscreen;
            f.Visible = display;
            ax = gobjects(data.nMove, 1);
            for iMove = 1:data.nMove
                ax(iMove) = subplot(2, data.nMove, iMove);
                plotCondMeansCI(data, data.psth_perTarg_t.(alignment), ...
                    data.psth_perTarg_bootstrap.(rec).(alignment){iMove}, iClust)
                decorateTimePanel(ax(iMove), alignment, data.psth_perTarg_win.(alignment), 'Firing rate (spk/s)', iMove)

                subplot(2, data.nMove, data.nMove+iMove)
                plotRasterByCond(data, rec, alignment, iMove, iClust)
            end
            linkaxes(ax, 'y')
            finishPage(data, ['Cluster ' num2str(data.id_clust.(rec)(iClust))], ['psth_raster_' rec '_' alignment], iClust>1)
            disp(['Saved neuron #' num2str(iClust)])
        end
    end
    disp('Done.')
end

function plotCondMeansCI(data, t, boot, iUnit)
% Mean (+ bootstrap CI) of unit/factor iUnit for every condition;
% boot{iCond} is [nTime x nUnit x nBootstrap]
    for iCond = 1:data.nCond
        X = squeeze(boot{iCond}(:, iUnit, :)); % time x bootstrap
        plotMeanCI(t, X, {'-', 'Color', data.cmap(iCond, :)}, data.cmap(iCond, :));
    end
end

function plotRasterByCond(data, rec, alignment, iMove, iClust)
% Raster of one unit with the trials grouped (and colored) by condition.
% Raster coordinates come in triplets per spike (y = [trial-1 trial NaN])
    win = data.psth_perTarg_win.(alignment);
    rasterX_all = data.rasterX_perTarg.(rec).(alignment){iMove}{iClust};
    rasterY_all = data.rasterY_perTarg.(rec).(alignment){iMove}{iClust};
    offset = 0;
    for iCond = 1:data.nCond
        indCond = find(data.cond == iCond);
        % trial number of every raster point
        indTrial = rasterY_all';
        indTrial(2:3:end) = indTrial(2:3:end)-1;
        id2keep = ismember(indTrial, indCond);
        rasterX = rasterX_all(id2keep);
        % renumber the trials of the condition 1..n
        Y = rasterY_all(id2keep);
        YY = Y; YY(2:3:end) = nan;
        rasterY = findgroups(YY);
        rasterY(2:3:end) = rasterY(1:3:end)+1;
        plot(rasterX, offset+rasterY, '.', 'markersize', 2, 'color', data.cmap(iCond, :)')
        hold on
        xlabel(['Time from ' alignment(8:end) ' onset (s)'])
        ylabel('Trial #')
        axis([win(1) win(2) 0 data.nTrial+1])
        fixTicks
        offset = offset+length(indCond);
    end
end

function decorateTimePanel(ax, alignment, win, yLabel, iMove)
% Labels and limits of a panel showing a time course around an event
    xlabel(['Time from ' alignment(8:end) ' onset (s)'])
    ylabel(yLabel)
    axis(ax, 'tickaligned');
    xlim([win(1) win(2)])
    title(['Target ' num2str(iMove)])
    fixTicks
end

function finishPage(data, pageTitle, filename, append)
% Title, session name, and save as a page of a multi-page pdf
    subtitle(pageTitle);
    fixTicks
    annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle', 'none');
    tightfig;
    saveFigure(gcf, data, filename, append)
end

function plotPrepStates(data)
% Single-trial (small) and condition-averaged (large) prep states in the
% prep subspace (top 2 PCs at movement onset)
    figure;
    scatter(data.proj2D_state_prep(:, 1), data.proj2D_state_prep(:, 2), 10, data.cmap(data.cond, :), 'filled')
    hold on
    scatter(data.proj2D_avg_state_prep(:, 1), data.proj2D_avg_state_prep(:, 2), 200, data.cmap(1:data.nCond, :), 'filled')
    hold off
    xlabel('PC1')
    ylabel('PC2')
    title(data.fname)
    fixTicks
    saveFigure(gcf, data, 'centerout_prepStates')
end
