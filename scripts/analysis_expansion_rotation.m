% Quantify the neural expansion/rotation of the factors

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
    data.savepath = ['../figs/' session '/neural/expansion/'];
    data.savefig = savefig;
    if ~exist(data.savepath, 'dir') && data.savefig
        mkdir(data.savepath)
        mkdir([data.savepath '/vectorized'])
    end

    % Compute the polygon area made by the 2D neural states across conditions
    % aligned to target and movement onset
    data = computeNeuralArea(data, 'alignedTarg');
    data = computeNeuralArea(data, 'alignedMove');

    % Plot the area as a function of time aligned to all targets
    display = 'on';
    plotNeuralArea(data, display);

    % Compute the amount of scaling/rotation between consecutive time points of
    % the neural trajectory
    data = computeScalingRotation(data, 'alignedTarg');
    data = computeScalingRotation(data, 'alignedMove');

    % Plot the scaling and rotation as a function of time
    iMove = 1;
    plotScalingRotation(data, iMove);

end

disp('Done.')

%% FUNCTIONS

function plotNeuralArea(data, display)
    if data.nMove>1
        f = fig_fullscreen;
    else
        f = figure;
    end
    f.Visible = display;
    for iMove = 1:data.nMove
        subplot(2, data.nMove, iMove)
        area_neural = data.area_neural_perTarg.alignedTarg{iMove};
        max_area_neural = max(nanmean(area_neural, 2));
        plot(data.factors_perTarg_t.alignedTarg, nanmean(area_neural, 2)/max_area_neural, 'k-')
        hold on
        area_neural_sorted = sort(area_neural, 2);
        ciplot(area_neural_sorted(:, 2)/max_area_neural, area_neural_sorted(:, end-1)/max_area_neural, data.factors_perTarg_t.alignedTarg, 'k')
        hold on
        xline(0, 'k--')
        hold on
        p = plot(nanmedian(data.RT(:, iMove)), 0.05, 'kv', 'MarkerSize', 8, 'MarkerFaceColor', 'k');
        lgd = legend(p, 'median RT');
        lgd.FontSize = 10;
        xlim([data.factors_perTarg_t.alignedTarg(1) data.factors_perTarg_t.alignedTarg(end)])
        xlabel('Time from Targ onset (s)')
        ylabel('Neural area (a.u.)')
        title(['Target ' num2str(iMove)])
        fixTicks

        subplot(2, data.nMove, data.nMove+iMove)
        area_neural = data.area_neural_perTarg.alignedMove{iMove};
        max_area_neural = max(nanmean(area_neural, 2));
        plot(data.factors_perTarg_t.alignedMove, nanmean(area_neural, 2)/max_area_neural, 'k-')
        hold on
        area_neural_sorted = sort(area_neural, 2);
        ciplot(area_neural_sorted(:, 2)/max_area_neural, area_neural_sorted(:, end-1)/max_area_neural, data.factors_perTarg_t.alignedMove, 'k')
        hold on
        xline(0, 'k--')
        xlim([data.factors_perTarg_t.alignedMove(1) data.factors_perTarg_t.alignedMove(end)])
        xlabel('Time from Move onset (s)')
        ylabel('Neural area (a.u.)')
        fixTicks
    end
    
    annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle', 'none');

    % tightfig;

    % save the plots as a pdf file
    filename = 'neural_area_alignedMoveTarg';
    if data.savefig
        exportgraphics(gcf, [data.savepath filename '.pdf'])
        set(gcf, 'renderer', 'Painters')
        exportgraphics(gcf, [data.savepath 'vectorized/' filename '.pdf'])
    end
end 

function data = computeNeuralArea(data, alignment)
    
    for iMove = 1:data.nMove
        vec_t = data.factors_perTarg_t.(alignment);
        for iTime = 1:length(vec_t) % for every time point 
            tt = vec_t(iTime);
            % get the factors associated with all conditions and apply pca
            % across conditions
            factors_at_tt = squeeze(data.factors_perTarg.m.(alignment){iMove}(iTime, :, :))'; % cond x factor
            mean_factors_at_tt = mean(factors_at_tt); % 1 x factor
            coeff = pca(factors_at_tt); % factor x pc
            % and now project every bootstrapped factors onto top 2 PCs
            proj_factors_at_tt = [];
            for iCond = 1:data.nCond
                M = squeeze(data.factors_perTarg_bootstrap.m.(alignment){iMove}{iCond}(iTime, :, :))'; % bootstrap x factor
                proj_factors_at_tt(:, :, iCond) = (M-mean_factors_at_tt)*coeff(:, 1:2); % project onto 2D space (bootstrap x 2 x factor)
            end
            proj_factors_at_tt = permute(proj_factors_at_tt, [3 2 1]);
            data.area_neural_perTarg.(alignment){iMove}(iTime, :) = polyarea(proj_factors_at_tt(:, 1, :), proj_factors_at_tt(:, 2, :));
        end
    end

end

function data = computeScalingRotation(data, alignment)
    
    for iMove = 1:data.nMove
        vec_t = data.factors_perTarg_t.(alignment);
        for iTime = 1:length(vec_t) % for every time point 
            tt = vec_t(iTime);
            % get the factors associated with all conditions and apply pca
            % across conditions
            factors_at_tt = squeeze(data.factors_perTarg.m.(alignment){iMove}(iTime, :, :))'; % cond x factor
            mean_factors_at_tt = mean(factors_at_tt); % 1 x factor
            coeff = pca(factors_at_tt); % factor x pc
            % and now project every bootstrapped factors onto top 2 PCs
            pc12(:, :, iTime) = coeff(:, 1:2); % factor x 2 x time
            proj_factors_at_tt = [];
            for iCond = 1:data.nCond
                M = squeeze(data.factors_perTarg_bootstrap.m.(alignment){iMove}{iCond}(iTime, :, :))'; % bootstrap x factor
                proj_factors_at_tt(:, :, iCond) = (M-mean_factors_at_tt)*coeff(:, 1:2); % project onto 2D space (bootstrap x 2 x cond)
            end
            proj_factors_at_tt = permute(proj_factors_at_tt, [3 2 1]); % cond x 2 x bootstrap
            proj_factors{iTime} = proj_factors_at_tt;
        end

        % now compare between two consecutive time points to see if there
        % is scaling or rotation or both. Make sure to flip coordinates in
        % case the PCs have been flipped between two time bins
        nNext = 4;
        for iTime = 1:(length(vec_t)-nNext) % for every time point 
            pc1_curr = pc12(:, 1, iTime); % factor x 1
            pc1_next = pc12(:, 1, iTime+nNext); % factor x 1
            pc2_curr = pc12(:, 2, iTime); % factor x 1
            pc2_next = pc12(:, 2, iTime+nNext); % factor x 1
            sign_pc1 = 1; sign_pc2 = 1;
            % if pc1_curr'*pc1_next < -0.2 % if obtuse angle, flip PC1
            %     sign_pc1 = -sign_pc1;
            %     disp(['Flipped PC1 at time t = ' num2str(data.factors_perTarg_t.(alignment)(iTime))])
            % end
            % if pc2_curr'*pc2_next < -0.2 % if obtuse angle, flip PC2
            %     sign_pc2 = -sign_pc2;
            %     disp(['Flipped PC2 at time t = ' num2str(data.factors_perTarg_t.(alignment)(iTime))])
            % end
            proj_factors_curr_t = nanmean(proj_factors{iTime}, 3); % nCond x 2
            for iBoot = 1:data.nBootstrap
                proj_factors_next_t(:, 1) = sign_pc1*proj_factors{iTime+nNext}(:, 1, iBoot); % nCond x 1
                proj_factors_next_t(:, 2) = sign_pc2*proj_factors{iTime+nNext}(:, 2, iBoot); % nCond x 1
                [~, ~, transform] = procrustes(proj_factors_next_t, proj_factors_curr_t);
                data.neural_scaling.(alignment){iMove}(iTime, iBoot) = transform.b;
                data.neural_translation.(alignment){iMove}(iTime, :, iBoot) = transform.c(1, :);
                data.neural_rotation.(alignment){iMove}(iTime, iBoot) = atan2(transform.T(2,1), transform.T(1,1));
            end
        end
    end

end

% function data = computeScalingRotation(data, alignment)
% % Compute the PC space explaining cross-cond variance at time t and then
% % project data at the time t and t+1 to check rotation/scaling
%     nNext = 1;
%     for iMove = 1:data.nMove
%         vec_t = data.factors_perTarg_t.(alignment);
%         for iTime = 1:length(vec_t)-nNext % for every time point 
%             % get the factors associated with all conditions and apply pca
%             % across conditions
%             factors_at_tt = squeeze(data.factors_perTarg.m.(alignment){iMove}(iTime, :, :))'; % cond x factor
%             factors_at_next_tt = squeeze(data.factors_perTarg.m.(alignment){iMove}(iTime+nNext, :, :))'; % cond x factor
%             mean_factors_at_tt = mean(factors_at_tt); % 1 x factor
%             coeff = pca(factors_at_tt); % factor x pc
%             % and now project every bootstrapped factors onto top 2 PCs            
%             for iCond = 1:data.nCond
%                 M = squeeze(data.factors_perTarg_bootstrap.m.(alignment){iMove}{iCond}(iTime, :, :))'; % bootstrap x factor
%                 proj_factors_at_tt(:, :, iCond) = (M-mean_factors_at_tt)*coeff(:, 1:2); % project onto 2D space (bootstrap x 2 x cond)
%                 N = squeeze(data.factors_perTarg_bootstrap.m.(alignment){iMove}{iCond}(iTime+nNext, :, :))'; % bootstrap x factor
%                 proj_factors_at_next_tt(:, :, iCond) = (N-mean_factors_at_tt)*coeff(:, 1:2); % project onto 2D space (bootstrap x 2 x cond)
%             end
%             proj_factors_at_tt = permute(proj_factors_at_tt, [3 2 1]); % cond x 2 x bootstrap
%             proj_factors_at_next_tt = permute(proj_factors_at_next_tt, [3 2 1]); % cond x 2 x bootstrap
%             for iBoot = 1:data.nBootstrap
%                 proj_factors_curr_t = proj_factors_at_tt(:, :, iBoot); % nCond x 2
%                 proj_factors_next_t = proj_factors_at_next_tt(:, :, iBoot); % nCond x 2
%                 [~, ~, transform] = procrustes(proj_factors_next_t, proj_factors_curr_t);
%                 data.neural_scaling.(alignment){iMove}(iTime, iBoot) = transform.b;
%                 data.neural_translation.(alignment){iMove}(iTime, :, iBoot) = transform.c(1, :);
%                 data.neural_rotation.(alignment){iMove}(iTime, iBoot) = atan2(transform.T(2,1), transform.T(1,1));
%             end
%         end
%     end
% 
% end

function plotScalingRotation(data, iMove)

    figure;%_fullscreen;
    
    % ax_rotation(1) = subplot(2, 2, 1);
    % rotation_neural = data.neural_rotation.alignedTarg{iMove};
    % plot(data.factors_perTarg_t.alignedTarg(1:size(rotation_neural, 1)), abs(cos(circ_mean(rotation_neural, [], 2))), 'k-')
    % hold on
    % rotation_neural_sorted = sort(rotation_neural, 2);
    % ciplot(abs(cos(rotation_neural_sorted(:, 2))), abs(cos(rotation_neural_sorted(:, end-1))), data.factors_perTarg_t.alignedTarg(1:size(rotation_neural, 1)), 'k')
    % hold on
    % plot(data.factors_perTarg_t.alignedTarg(1:size(rotation_neural, 1)), zeros(size(data.factors_perTarg_t.alignedTarg(1:size(rotation_neural, 1)))), 'r--')
    % hold on
    % yline(1, 'r--')
    % axis(ax_rotation(1), 'tickaligned');
    % xlim([data.factors_perTarg_t.alignedTarg(1)+0.1 data.factors_perTarg_t.alignedTarg(size(rotation_neural, 1))])
    % xlabel(['Time from Targ onset (s)'])
    % ylabel('Rotation (deg)')
    % ylim([0.7 1.01])
    % xlim([-0.05 0.6])
    % title(['Aligned to Target'])
    % fixTicks

    ax_scaling(1) = subplot(2, 2, 1);
    scaling_neural = data.neural_scaling.alignedTarg{iMove};
    plot(data.factors_perTarg_t.alignedTarg(1:size(scaling_neural, 1)), nanmean(scaling_neural, 2), 'k-')
    hold on
    scaling_neural_sorted = sort(scaling_neural, 2);
    ciplot(scaling_neural_sorted(:, 2), scaling_neural_sorted(:, end-1), data.factors_perTarg_t.alignedTarg(1:size(scaling_neural, 1)), 'k')
    hold on
    plot(data.factors_perTarg_t.alignedTarg(1:size(scaling_neural, 1)), ones(size(data.factors_perTarg_t.alignedTarg(1:size(scaling_neural, 1)))), 'r--')
    hold on
    xline(0, 'k--')
    hold on
    p = plot(nanmedian(data.RT(:, 1)), 1.2, 'kv', 'MarkerSize', 8, 'MarkerFaceColor', 'k');
    axis(ax_scaling(1), 'tickaligned');
    lgd = legend(p, 'median RT');
    lgd.FontSize = 10;

    xlim([data.factors_perTarg_t.alignedTarg(1)+0.1 data.factors_perTarg_t.alignedTarg(size(scaling_neural, 1))])
    xlim([-0.05 0.6])
    xlabel(['Time from Targ onset (s)'])
    ylabel('Scaling (\lambda)')
    title(['Aligned to Target'])
    fixTicks

    ax_rotation(2) = subplot(2, 2, 4);
    rotation_neural = data.neural_rotation.alignedMove{iMove};
    plot(data.factors_perTarg_t.alignedMove(1:size(rotation_neural, 1)), abs(cos(circ_mean(rotation_neural, [], 2))), 'k-')
    hold on
    rotation_neural_sorted = sort(rotation_neural, 2);
    ciplot(abs(cos(rotation_neural_sorted(:, 2))), abs(cos(rotation_neural_sorted(:, end-1))), data.factors_perTarg_t.alignedMove(1:size(rotation_neural, 1)), 'k')
    hold on
    plot(data.factors_perTarg_t.alignedMove(1:size(rotation_neural, 1)), zeros(size(data.factors_perTarg_t.alignedMove(1:size(rotation_neural, 1)))), 'r--')
    hold on
    yline(1, 'r--')
    hold on
    xline(0, 'k--')
    axis(ax_rotation(2), 'tickaligned');
    xlim([data.factors_perTarg_t.alignedMove(1)+0.1 data.factors_perTarg_t.alignedMove(size(rotation_neural, 1))])
    xlabel(['Time from Move onset (s)'])
    ylabel('Rotation (cos(\theta))')
    xlim_alignedMove = set_axislim(data);
    xlim(xlim_alignedMove)
    ylim([0.65 1.05])
    fixTicks

    ax_scaling(2) = subplot(2, 2, 2);
    scaling_neural = data.neural_scaling.alignedMove{iMove};
    plot(data.factors_perTarg_t.alignedMove(1:size(scaling_neural, 1)), nanmean(scaling_neural, 2), 'k-')
    hold on
    scaling_neural_sorted = sort(scaling_neural, 2);
    ciplot(scaling_neural_sorted(:, 2), scaling_neural_sorted(:, end-1), data.factors_perTarg_t.alignedMove(1:size(scaling_neural, 1)), 'k')
    hold on
    plot(data.factors_perTarg_t.alignedMove(1:size(scaling_neural, 1)), ones(size(data.factors_perTarg_t.alignedMove(1:size(scaling_neural, 1)))), 'r--')
    hold on
    xline(0, 'k--')
    axis(ax_scaling(2), 'tickaligned');
    xlim([data.factors_perTarg_t.alignedMove(1)+0.1 data.factors_perTarg_t.alignedMove(size(scaling_neural, 1))])
    xlim_alignedMove = set_axislim(data);
    xlim(xlim_alignedMove)
    xlabel(['Time from Move onset (s)'])
    ylabel('Scaling (\lambda)')
    title(['Aligned to Movement'])
    fixTicks
    
    linkaxes(ax_rotation, 'y');
    linkaxes(ax_scaling, 'y');

    annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle', 'none');

    % tightfig;

    % save the plots as a pdf file
    filename = 'neural_rotation_scaling_alignedMoveTarg';
    if data.savefig
        exportgraphics(gcf, [data.savepath filename '.pdf'])
        set(gcf, 'renderer', 'Painters')
        exportgraphics(gcf, [data.savepath 'vectorized/' filename '.pdf'])
    end

end

function xlim_alignedMove = set_axislim(data)
    switch data.task
        case 'codraw'
            switch data.monkey
                case 'y'
                    xlim_alignedMove = [-0.28 0.35];
                case 'j'
                    xlim_alignedMove = [-0.14 0.35];
            end
        case 'land'
            switch data.monkey
                case 'y'
                    xlim_alignedMove = [-0.28 0.35];
                case 'j'
                    xlim_alignedMove = [-0.14 0.35];
            end
    end
    
end

% function plotScalingRotation(data, alignment)
% 
%     fig_fullscreen;
%     for iMove = 1:data.nMove
%         subplot(3, data.nMove, iMove)
%         rotation_neural = data.neural_rotation.(alignment){iMove};
%         plot(data.factors_perTarg_t.(alignment)(1:size(rotation_neural, 1)), rad2deg(circ_mean(rotation_neural, [], 2)), 'k-')
%         hold on
%         rotation_neural_sorted = sort(rotation_neural, 2);
%         ciplot(rad2deg(rotation_neural_sorted(:, 2)), rad2deg(rotation_neural_sorted(:, end-1)), data.factors_perTarg_t.(alignment)(1:size(rotation_neural, 1)), 'k')
%         hold on
%         plot(data.factors_perTarg_t.(alignment)(1:size(rotation_neural, 1)), zeros(size(data.factors_perTarg_t.(alignment)(1:size(rotation_neural, 1)))), 'r--')
%         xlim([data.factors_perTarg_t.(alignment)(1) data.factors_perTarg_t.(alignment)(size(rotation_neural, 1))])
%         xlabel(['Time from ' alignment(8:end) ' onset (s)'])
%         ylabel('Neural rotation (a.u.)')
%         ylim([-20 60])
%         title(['Target ' num2str(iMove)])
%         fixTicks
% 
%         subplot(3, data.nMove, data.nMove+iMove)
%         scaling_neural = data.neural_scaling.(alignment){iMove};
%         plot(data.factors_perTarg_t.(alignment)(1:size(rotation_neural, 1)), nanmean(scaling_neural, 2), 'k-')
%         hold on
%         scaling_neural_sorted = sort(scaling_neural, 2);
%         ciplot(scaling_neural_sorted(:, 2), scaling_neural_sorted(:, end-1), data.factors_perTarg_t.(alignment)(1:size(rotation_neural, 1)), 'k')
%         hold on
%         plot(data.factors_perTarg_t.(alignment)(1:size(rotation_neural, 1)), ones(size(data.factors_perTarg_t.(alignment)(1:size(rotation_neural, 1)))), 'r--')
%         xlim([data.factors_perTarg_t.(alignment)(1) data.factors_perTarg_t.(alignment)(size(rotation_neural, 1))])
%         xlabel(['Time from ' alignment(8:end) ' onset (s)'])
%         ylabel('Neural scaling (a.u.)')
%         title(['Target ' num2str(iMove)])
%         fixTicks
% 
%         subplot(3, data.nMove, 2*data.nMove+iMove)
%         translation_neural = squeeze(mean(data.neural_translation.(alignment){iMove}, 2));
%         plot(data.factors_perTarg_t.(alignment)(1:size(rotation_neural, 1)), nanmean(translation_neural, 2), 'k-')
%         hold on
%         translation_neural_sorted = sort(translation_neural, 2);
%         ciplot(translation_neural_sorted(:, 2), translation_neural_sorted(:, end-1), data.factors_perTarg_t.(alignment)(1:size(rotation_neural, 1)), 'k')
%         hold on
%         plot(data.factors_perTarg_t.(alignment)(1:size(rotation_neural, 1)), zeros(size(data.factors_perTarg_t.(alignment)(1:size(rotation_neural, 1)))), 'r--')
%         xlim([data.factors_perTarg_t.(alignment)(1) data.factors_perTarg_t.(alignment)(size(rotation_neural, 1))])
%         xlabel(['Time from ' alignment(8:end) ' onset (s)'])
%         ylabel('Neural translation (a.u.)')
%         title(['Target ' num2str(iMove)])
%         fixTicks
%     end
% 
% end