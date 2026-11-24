%% ANALYSIS_EXPANSION_ROTATION - expansion and rotation of the neural
% states across conditions over time
%
% Loads data/<session>/<session>_gpfa.mat. At every time point around
% target / movement onset, the condition-averaged factors are projected on
% their top 2 PCs (computed at that time point, "local PCs"), and:
% - area     : area of the polygon formed by the conditions (expansion)
% - scaling / rotation : the procrustes transformation mapping the
%   polygon at time t onto the polygon 4 bins later (nNext)
% Both are computed for every bootstrap resample of the trials.
% Figures (saved in figs/<session>/neural/expansion/ if savefig):
% - neural_area_alignedMoveTarg : area aligned to target (top) and
%   movement (bottom) onset, normalized to its maximum
% - neural_rotation_scaling_alignedMoveTarg : scaling and rotation

ccc;
cfg = v4a_config();

%% Parameters
sessions = cfg.sessions; % default list, see utils/v4a_config.m
savefig = 1;
display = 'on';
iMove = 1;               % movement shown in the scaling/rotation figure
nNext = 4;               % # bins between the two compared time points
showRotationTarg = false; % also show the rotation aligned to target onset

%% Run every session
for iSession = 1:length(sessions)
    session = sessions{iSession};
    data = loadSession(session, 'gpfa');
    data = initFigureOutput(data, session, 'neural/expansion', savefig);

    % Area of the polygon formed by the conditions (expansion)
    data = computeNeuralArea(data, 'alignedTarg');
    data = computeNeuralArea(data, 'alignedMove');
    plotNeuralArea(data, display);

    % Scaling / rotation between time points t and t+nNext
    data = computeScalingRotation(data, 'alignedTarg', nNext);
    data = computeScalingRotation(data, 'alignedMove', nNext);
    plotScalingRotation(data, iMove, showRotationTarg);
end

disp('Done.')

%% Local functions

function [proj, coeff12] = projectOnLocalPCs(data, alignment, iMove, iTime)
% Project the bootstrapped condition averages at time bin iTime onto the
% top 2 PCs of the condition averages at that time.
% proj : [nCond x 2 x nBootstrap], coeff12 : [nFactor x 2]
    factors_at_tt = squeeze(data.factors_perTarg.m.(alignment){iMove}(iTime, :, :))'; % cond x factor
    mean_factors_at_tt = mean(factors_at_tt); % 1 x factor
    coeff = pca(factors_at_tt);               % factor x pc
    coeff12 = coeff(:, 1:2);
    proj = [];
    for iCond = 1:data.nCond
        M = squeeze(data.factors_perTarg_bootstrap.m.(alignment){iMove}{iCond}(iTime, :, :))'; % bootstrap x factor
        proj(:, :, iCond) = (M - mean_factors_at_tt)*coeff12; % bootstrap x 2 x cond
    end
    proj = permute(proj, [3 2 1]); % cond x 2 x bootstrap
end

function data = computeNeuralArea(data, alignment)
% ADDS area_neural_perTarg.(alignment){iMove} : [nTime x nBootstrap]
    for iMove = 1:data.nMove
        for iTime = 1:length(data.factors_perTarg_t.(alignment))
            proj = projectOnLocalPCs(data, alignment, iMove, iTime);
            data.area_neural_perTarg.(alignment){iMove}(iTime, :) = polyarea(proj(:, 1, :), proj(:, 2, :));
        end
    end
end

function data = computeScalingRotation(data, alignment, nNext)
% Procrustes transformation from the polygon at t (averaged across
% bootstraps) to the polygon at t+nNext (each bootstrap).
% ADDS, [nTime-nNext x nBootstrap] (translation: [nTime-nNext x 2 x nBootstrap]):
% neural_scaling.(alignment){iMove}, neural_rotation (rad), neural_translation
    for iMove = 1:data.nMove
        nTime = length(data.factors_perTarg_t.(alignment));
        proj = cell(1, nTime);
        for iTime = 1:nTime
            proj{iTime} = projectOnLocalPCs(data, alignment, iMove, iTime);
        end
        for iTime = 1:(nTime-nNext)
            proj_curr = nanmean(proj{iTime}, 3); % nCond x 2
            for iBoot = 1:data.nBootstrap
                proj_next = proj{iTime+nNext}(:, :, iBoot); % nCond x 2
                [~, ~, transform] = procrustes(proj_next, proj_curr);
                data.neural_scaling.(alignment){iMove}(iTime, iBoot) = transform.b;
                data.neural_translation.(alignment){iMove}(iTime, :, iBoot) = transform.c(1, :);
                data.neural_rotation.(alignment){iMove}(iTime, iBoot) = atan2(transform.T(2,1), transform.T(1,1));
            end
        end
    end
end

function plotNeuralArea(data, display)
% Normalized area (mean + CI across bootstraps) aligned to target onset
% (top row) and movement onset (bottom row), one column per movement
    if data.nMove > 1
        f = fig_fullscreen;
    else
        f = figure;
    end
    f.Visible = display;
    for iMove = 1:data.nMove
        subplot(2, data.nMove, iMove)
        t = data.factors_perTarg_t.alignedTarg;
        plotNormalizedArea(t, data.area_neural_perTarg.alignedTarg{iMove})
        p = plot(nanmedian(data.RT(:, iMove)), 0.05, 'kv', 'MarkerSize', 8, 'MarkerFaceColor', 'k');
        lgd = legend(p, 'median RT');
        lgd.FontSize = 10;
        xlim([t(1) t(end)])
        xlabel('Time from Targ onset (s)')
        ylabel('Neural area (a.u.)')
        title(['Target ' num2str(iMove)])
        fixTicks

        subplot(2, data.nMove, data.nMove+iMove)
        t = data.factors_perTarg_t.alignedMove;
        plotNormalizedArea(t, data.area_neural_perTarg.alignedMove{iMove})
        xlim([t(1) t(end)])
        xlabel('Time from Move onset (s)')
        ylabel('Neural area (a.u.)')
        fixTicks
    end
    annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle', 'none');
    saveFigure(gcf, data, 'neural_area_alignedMoveTarg')
end

function plotNormalizedArea(t, area_neural)
% Area normalized to the maximum of its mean, with a line at t = 0
    max_area = max(nanmean(area_neural, 2));
    plotMeanCI(t, area_neural, {'k-'}, 'k', @(x) x/max_area);
    xline(0, 'k--')
    hold on
end

function plotScalingRotation(data, iMove, showRotationTarg)
% Scaling aligned to target (top left) and movement (top right) onset,
% rotation aligned to movement onset (bottom right) and optionally to
% target onset (bottom left)
    figure;
    xlim_alignedMove = alignedMoveXlim(data);

    % Scaling, aligned to target onset
    ax_scaling(1) = subplot(2, 2, 1);
    [t, t_all] = transformTimes(data, data.neural_scaling.alignedTarg{iMove}, 'alignedTarg');
    plotScaling(t, data.neural_scaling.alignedTarg{iMove})
    p = plot(nanmedian(data.RT(:, 1)), 1.2, 'kv', 'MarkerSize', 8, 'MarkerFaceColor', 'k');
    axis(ax_scaling(1), 'tickaligned');
    lgd = legend(p, 'median RT');
    lgd.FontSize = 10;
    xlim([t_all(1)+0.1 t(end)])
    xlim([-0.05 0.6])
    xlabel(['Time from Targ onset (s)'])
    ylabel('Scaling (\lambda)')
    title(['Aligned to Target'])
    fixTicks

    % Rotation, aligned to target onset (optional)
    if showRotationTarg
        ax_rotation(1) = subplot(2, 2, 3);
        [t, t_all] = transformTimes(data, data.neural_rotation.alignedTarg{iMove}, 'alignedTarg');
        plotRotation(t, data.neural_rotation.alignedTarg{iMove})
        axis(ax_rotation(1), 'tickaligned');
        xlim([t_all(1)+0.1 t(end)])
        xlabel(['Time from Targ onset (s)'])
        ylabel('Rotation (deg)')
        ylim([0.7 1.01])
        xlim([-0.05 0.6])
        title(['Aligned to Target'])
        fixTicks
    end

    % Rotation, aligned to movement onset
    ax_rotation(2) = subplot(2, 2, 4);
    [t, t_all] = transformTimes(data, data.neural_rotation.alignedMove{iMove}, 'alignedMove');
    plotRotation(t, data.neural_rotation.alignedMove{iMove})
    axis(ax_rotation(2), 'tickaligned');
    xlim([t_all(1)+0.1 t(end)])
    xlabel(['Time from Move onset (s)'])
    ylabel('Rotation (cos(\theta))')
    xlim(xlim_alignedMove)
    ylim([0.65 1.05])
    fixTicks

    % Scaling, aligned to movement onset
    ax_scaling(2) = subplot(2, 2, 2);
    [t, t_all] = transformTimes(data, data.neural_scaling.alignedMove{iMove}, 'alignedMove');
    plotScaling(t, data.neural_scaling.alignedMove{iMove})
    axis(ax_scaling(2), 'tickaligned');
    xlim([t_all(1)+0.1 t(end)])
    xlim(xlim_alignedMove)
    xlabel(['Time from Move onset (s)'])
    ylabel('Scaling (\lambda)')
    title(['Aligned to Movement'])
    fixTicks

    linkaxes(ax_rotation, 'y');
    linkaxes(ax_scaling, 'y');
    annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle', 'none');
    saveFigure(gcf, data, 'neural_rotation_scaling_alignedMoveTarg')
end

function [t, t_all] = transformTimes(data, X, alignment)
% Time of each row of a scaling/rotation matrix (the last nNext bins have none)
    t_all = data.factors_perTarg_t.(alignment);
    t = t_all(1:size(X, 1));
end

function plotScaling(t, scaling)
% Scaling factor (mean + CI), 1 = no expansion
    plotMeanCI(t, scaling, {'k-'}, 'k');
    plot(t, ones(size(t)), 'r--')
    hold on
    xline(0, 'k--')
    hold on
end

function plotRotation(t, rotation)
% |cos| of the rotation angle (circular mean + CI), 1 = no rotation
    plotMeanCI(t, rotation, {'k-'}, 'k', @(x) abs(cos(x)), @(X) circ_mean(X, [], 2));
    plot(t, zeros(size(t)), 'r--')
    hold on
    yline(1, 'r--')
    hold on
    xline(0, 'k--')
end

function xl = alignedMoveXlim(data)
% x-limits of the panels aligned to movement onset (depends on the monkey)
    switch data.monkey
        case 'y'
            xl = [-0.28 0.35];
        case 'j'
            xl = [-0.14 0.35];
    end
end
