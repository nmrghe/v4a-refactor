% Plot the neural trajectories in the prep subspace

% Clear workspace
ccc;

% Load session of interest
% session = 'j210702-land';
% session = 'y180911-land';
% session = 'y180410-codraw';
session = 'j210805-codraw';

load(['../data/' session '/' session '_gpfa.mat'])

% Setup everything for saving the figures
data.savepath = ['../figs/' session '/neural/psth/'];
data.savefig = 1;
if ~exist(data.savepath, 'dir') && data.savefig
    mkdir(data.savepath)
    mkdir([data.savepath '/vectorized'])
end 

% % Plot the organization of prep states at move onset 
% % by definition, this is the structure we do PCA on
% plotPrepStates(data)

% Plot raster and psth aligned to target onsets
alignment = 'alignedTarg'; display = 'off';
plotRasterPSTH_perTarg(data, alignment, display);

% Plot raster and psth aligned to movement onsets
alignment = 'alignedMove'; display = 'off';
plotRasterPSTH_perTarg(data, alignment, display);

% Plot factors aligned to target onsets
alignment = 'alignedTarg'; display = 'off';
plotFactors_perTarg(data, alignment, display);

% Plot factors aligned to movement onsets
alignment = 'alignedMove'; display = 'off';
plotFactors_perTarg(data, alignment, display);

%% Plotting functions

function plotFactors_perTarg(data, alignment, display)

    for iRec = 1:data.nRec
        rec = data.recordings(iRec);

        for iFactor = 1:size(data.factors.(rec{:}), 2)
            f = fig_fullscreen;
            f.Visible = display;
            ax = gobjects(data.nMove,1);
            for iMove = 1:data.nMove
                ax(iMove) = subplot(2, data.nMove, iMove);%subplot(2, 3, 1+iMove)%
                for iCond = 1:data.nCond
                    plot(data.factors_perTarg_t.(alignment), nanmean(data.factors_perTarg_bootstrap.(rec{:}).(alignment){iMove}{iCond}(:, iFactor, :), 3), ...
                        '-', 'Color', data.cmap(iCond, :))
                    hold on
                    ciplot(data.factors_perTarg_lowCI.(rec{:}).(alignment){iMove}(:, iFactor, iCond), ...
                        data.factors_perTarg_highCI.(rec{:}).(alignment){iMove}(:, iFactor, iCond), ...
                        data.factors_perTarg_t.(alignment), ...
                        data.cmap(iCond, :))
                    hold on

                end
                xlabel(['Time from ' alignment(8:end) ' onset (s)'])
                ylabel('Activity (a.u.)')
                axis(ax(iMove), 'tickaligned');
                xlim([data.factors_perTarg_win.(alignment)(1) data.factors_perTarg_win.(alignment)(2)])
                title(['Target ' num2str(iMove)])
                fixTicks

            end
            linkaxes(ax, 'y')

            subtitle(['Factor ' num2str(iFactor)]);
            fixTicks
            annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle', 'none');

            tightfig;
            % save figure as
            % save the plots as one single pdf file
            filename = [ 'factors_' rec{:} '_' alignment];
            if data.savefig && iFactor==1
                exportgraphics(gcf, [data.savepath filename '.pdf'])
                set(gcf, 'renderer', 'Painters')
                exportgraphics(gcf, [data.savepath 'vectorized/' filename '.pdf'])
            elseif data.savefig && iFactor>1
                exportgraphics(gcf, [data.savepath filename '.pdf'], 'Append', true)
                set(gcf, 'renderer', 'Painters')
                exportgraphics(gcf, [data.savepath 'vectorized/' filename '.pdf'], 'Append', true)
            end

            close(f)

            disp(['Saved factor #' num2str(iFactor)])

        end

    end

    disp('Done.')

end

function plotRasterPSTH_perTarg(data, alignment, display)

    for iRec = 1:data.nRec
        rec = data.recordings(iRec);

        for iClust = 1:length(data.id_clust.(rec{:}))
            f = fig_fullscreen;
            f.Visible = display;
            ax = gobjects(data.nMove,1);
            for iMove = 1:data.nMove
                ax(iMove) = subplot(2, data.nMove, iMove);%subplot(2, 3, 1+iMove)%
                for iCond = 1:data.nCond
                    plot(data.psth_perTarg_t.(alignment), nanmean(data.psth_perTarg_bootstrap.(rec{:}).(alignment){iMove}{iCond}(:, iClust, :), 3), ...
                        '-', 'Color', data.cmap(iCond, :))
                    hold on
                    ciplot(data.psth_perTarg_lowCI.(rec{:}).(alignment){iMove}(:, iClust, iCond), ...
                        data.psth_perTarg_highCI.(rec{:}).(alignment){iMove}(:, iClust, iCond), ...
                        data.psth_perTarg_t.(alignment), ...
                        data.cmap(iCond, :))
                    hold on

                end
                xlabel(['Time from ' alignment(8:end) ' onset (s)'])
                ylabel('Firing rate (spk/s)')
                axis(ax(iMove), 'tickaligned');
                xlim([data.psth_perTarg_win.(alignment)(1) data.psth_perTarg_win.(alignment)(2)])
                title(['Target ' num2str(iMove)])
                fixTicks

                subplot(2, data.nMove, data.nMove+iMove)%subplot(2, 3, 1+3+iMove)%
                plot(data.rasterX_perTarg.(rec{:}).(alignment){iMove}{iClust}, ...
                    data.rasterY_perTarg.(rec{:}).(alignment){iMove}{iClust}, 'k.', 'markersize', 2)
                xlabel(['Time from ' alignment(8:end) ' onset (s)'])
                ylabel('Trial #')
                axis([data.psth_perTarg_win.(alignment)(1) data.psth_perTarg_win.(alignment)(2) ...
                        0 data.nTrial+1])
                fixTicks
            end
            linkaxes(ax, 'y')

            subtitle(['Cluster ' num2str(data.id_clust.(rec{:})(iClust))]);
            fixTicks
            annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle', 'none');

            tightfig;
            % save figure as
            % save the plots as one single pdf file
            filename = ['psth_raster_' rec{:} '_' alignment];
            if data.savefig && iClust==1
                exportgraphics(gcf, [data.savepath filename '.pdf'])
                set(gcf, 'renderer', 'Painters')
                exportgraphics(gcf, [data.savepath 'vectorized/' filename '.pdf'])
            elseif data.savefig && iClust>1
                exportgraphics(gcf, [data.savepath filename '.pdf'], 'Append', true)
                set(gcf, 'renderer', 'Painters')
                exportgraphics(gcf, [data.savepath 'vectorized/' filename '.pdf'], 'Append', true)
            end

            close(f)

            disp(['Saved neuron #' num2str(iClust)])

        end

    end

    disp('Done.')

end

function plotPrepStates(data)
    
    figure; 
    scatter(data.proj2D_state_prep(:, 1), data.proj2D_state_prep(:, 2), 10, data.cmap(data.cond, :), 'filled')
    hold on
    scatter(data.proj2D_avg_state_prep(:, 1), data.proj2D_avg_state_prep(:, 2), 200, data.cmap(1:data.nCond, :), 'filled')
    hold off
    % axis([-1.5 1.5 -0.6 0.6])
    xlabel('PC1')
    ylabel('PC2')
    title(data.fname)
    fixTicks

    % save the plots as a pdf file
    filename = 'centerout_prepStates';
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
            ax_lim_neural = [-1 1 -1 1];
        case 'j210805-codraw'
            ax_lim_behav = [-1.5 1.5 -1.5 1.5];
            ax_lim_neural = [-0.5 0.6 -0.5 0.6];
    end

    for iMove = 1:data.nMove
        subplot(3, 3, iMove) % first row for hand space
        for iCond = 1:data.nCond
            scatter(data.polygon_behav((iMove-1)*data.nCond+iCond, 1)+(mod(iCond, 2)-1)*offset, ...
                    data.polygon_behav((iMove-1)*data.nCond+iCond, 2)+(mod(iCond, 2)-1)*offset, ...
                    100, data.cmap(iCond, :), 'filled');
            hold on
        end
        axis(ax_lim_behav)
        xlabel('Dim x')
        ylabel('Dim y')
        title(['Target #' num2str(iMove)])
        fixTicks

        subplot(3, 3, 3+iMove) % second row for predicted IC in neural space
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
        
        subplot(3, 3, 6+iMove) % third row for measured IC in neural space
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

    annotation('textbox', [0,0,1,1], 'string', data.fname)

    % save the plots as a pdf file
    if data.savefig
        exportgraphics(gcf, [data.savepath filename '.pdf'])
        set(gcf, 'renderer', 'Painters')
        exportgraphics(gcf, [data.savepath 'vectorized/' filename '.pdf'])
    end

end

% function plotICperTarg(data)
% 
%     figure; 
%     offset = 0.05;
%     for iMove = 1:data.nMove
%         subplot(3, 3, iMove) % first row for hand space
%         for iCond = 1:data.nCond
%             scatter(data.polygon_behav((iMove-1)*data.nCond+iCond, 1)+(mod(iCond, 2)-1)*offset, ...
%                     data.polygon_behav((iMove-1)*data.nCond+iCond, 2)+(mod(iCond, 2)-1)*offset, ...
%                     100, data.cmap(iCond, :), 'filled');
%             hold on
%         end
%         axis([-1.5 1.5 -1.5 1.5])
% 
%         subplot(3, 3, 3+iMove) % second row for predicted IC in neural space
%         transf = data.polygon_transform_behav2neural;
%         polygon_behav_transformed = data.polygon_behav*transf.T;
% 
%         for iCond = 1:data.nCond
%             scatter(polygon_behav_transformed((iMove-1)*data.nCond+iCond, 1)+(mod(iCond, 2)-1)*offset, ...
%                     polygon_behav_transformed((iMove-1)*data.nCond+iCond, 2)+(mod(iCond, 2)-1)*offset, ...
%                     100, data.cmap(iCond, :), 'filled');
%             hold on
%         end
%         axis([-1.5 1.5 -1.5 1.5])
% 
%         subplot(3, 3, 6+iMove) % third row for measured IC in neural space
%         scatter(data.IC_per_trial{iMove}(:, 1), data.IC_per_trial{iMove}(:, 2), 10, data.cmap(data.cond, :), 'filled', 'MarkerFaceAlpha', 0.3)
%         hold on
%         for iCond = 1:data.nCond
%             scatter(nanmean(data.IC{iMove}(iCond, 1, :), 3), nanmean(data.IC{iMove}(iCond, 2, :), 3), 100, data.cmap(iCond, :), 'filled')
%             hold on
%         end
%         axis([-1 1 -1 1])
% 
%     end
% 
%     % save the plots as a pdf file
%     filename = 'IC_perTarget';
%     if data.savefig
%         exportgraphics(gcf, [data.savepath filename '.pdf'])
%         set(gcf, 'renderer', 'Painters')
%         exportgraphics(gcf, [data.savepath 'vectorized/' filename '.pdf'])
%     end
% 
% end

function plotICmanifold(data)
    figure; 
    for iMove = 1:data.nMove
        reach_dir = data.reach_dir(:, iMove); 
        scatter(data.IC_per_trial{iMove}(:, 1), data.IC_per_trial{iMove}(:, 2), 10, data.cmap2(reach_dir+1, :), 'filled', 'MarkerFaceAlpha', 0.3)
        hold on
        for iCond = 1:data.nCond
            reach_dir = mean(data.reach_dir(data.cond==iCond, iMove)); 
            scatter(nanmean(data.IC{iMove}(iCond, 1, :), 3), nanmean(data.IC{iMove}(iCond, 2, :), 3), 100, data.cmap2(reach_dir+1, :), 'filled')
            hold on
        end
        scatter(data.manifold(:, 1), data.manifold(:, 2), 10, data.cmap2, "filled")
        % axis([-1.5 1.5 -0.6 0.6])
        colormap(data.cmap2); c = colorbar('Ticks',[0,0.25,0.5,0.75,1],...
        'TickLabels',{'0°','90°','180°','240°','360°'});
        c.FontSize = 10;
    end

    % save the plots as a pdf file
    filename = 'IC_manifold';
    if data.savefig
        exportgraphics(gcf, [data.savepath filename '.pdf'])
        set(gcf, 'renderer', 'Painters')
        exportgraphics(gcf, [data.savepath 'vectorized/' filename '.pdf'])
    end 
end