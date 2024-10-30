% Plot the rasters, psths and factors aligned to target and move onsets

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
    data.savepath = ['../figs/' session '/neural/psth/'];
    data.savefig = savefig;
    if ~exist(data.savepath, 'dir') && data.savefig
        mkdir(data.savepath)
        mkdir([data.savepath '/vectorized'])
    end 
    
    % % Plot the organization of prep states at move onset 
    % % by definition, this is the structure we do PCA on
    % plotPrepStates(data)
    
    % % Plot raster and psth aligned to target onsets
    % alignment = 'alignedTarg'; display = 'off';
    % plotRasterPSTH_perTarg(data, alignment, display);
    
    % Plot raster and psth aligned to movement onsets
    alignment = 'alignedMove'; display = 'off';
    plotRasterPSTH_perTarg(data, alignment, display);
     
    % % Plot factors aligned to target onsets
    % alignment = 'alignedTarg'; display = 'off';
    % plotFactors_perTarg(data, alignment, display);
    
    % Plot factors aligned to movement onsets
    alignment = 'alignedMove'; display = 'off';
    plotFactors_perTarg(data, alignment, display);

end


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
% 
% function plotRasterPSTH_perTarg(data, alignment, display)
% 
%     for iRec = 1:data.nRec
%         rec = data.recordings(iRec);
% 
%         for iClust = 1:length(data.id_clust.(rec{:}))
%             f = fig_fullscreen;
%             f.Visible = display;
%             ax = gobjects(data.nMove,1);
%             for iMove = 1:data.nMove
%                 ax(iMove) = subplot(2, data.nMove, iMove);%subplot(2, 3, 1+iMove)%
%                 for iCond = 1:data.nCond
%                     plot(data.psth_perTarg_t.(alignment), nanmean(data.psth_perTarg_bootstrap.(rec{:}).(alignment){iMove}{iCond}(:, iClust, :), 3), ...
%                         '-', 'Color', data.cmap(iCond, :))
%                     hold on
%                     ciplot(data.psth_perTarg_lowCI.(rec{:}).(alignment){iMove}(:, iClust, iCond), ...
%                         data.psth_perTarg_highCI.(rec{:}).(alignment){iMove}(:, iClust, iCond), ...
%                         data.psth_perTarg_t.(alignment), ...
%                         data.cmap(iCond, :))
%                     hold on
% 
%                 end
%                 xlabel(['Time from ' alignment(8:end) ' onset (s)'])
%                 ylabel('Firing rate (spk/s)')
%                 axis(ax(iMove), 'tickaligned');
%                 xlim([data.psth_perTarg_win.(alignment)(1) data.psth_perTarg_win.(alignment)(2)])
%                 title(['Target ' num2str(iMove)])
%                 fixTicks
% 
%                 subplot(2, data.nMove, data.nMove+iMove)%subplot(2, 3, 1+3+iMove)%
%                 plot(data.rasterX_perTarg.(rec{:}).(alignment){iMove}{iClust}, ...
%                     data.rasterY_perTarg.(rec{:}).(alignment){iMove}{iClust}, 'k.', 'markersize', 2)
%                 xlabel(['Time from ' alignment(8:end) ' onset (s)'])
%                 ylabel('Trial #')
%                 axis([data.psth_perTarg_win.(alignment)(1) data.psth_perTarg_win.(alignment)(2) ...
%                         0 data.nTrial+1])
%                 fixTicks
%             end
%             linkaxes(ax, 'y')
% 
%             subtitle(['Cluster ' num2str(data.id_clust.(rec{:})(iClust))]);
%             fixTicks
%             annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle', 'none');
% 
%             tightfig;
%             % save figure as
%             % save the plots as one single pdf file
%             filename = ['psth_raster_' rec{:} '_' alignment];
%             if data.savefig && iClust==1
%                 exportgraphics(gcf, [data.savepath filename '.pdf'])
%                 set(gcf, 'renderer', 'Painters')
%                 exportgraphics(gcf, [data.savepath 'vectorized/' filename '.pdf'])
%             elseif data.savefig && iClust>1
%                 exportgraphics(gcf, [data.savepath filename '.pdf'], 'Append', true)
%                 set(gcf, 'renderer', 'Painters')
%                 exportgraphics(gcf, [data.savepath 'vectorized/' filename '.pdf'], 'Append', true)
%             end
% 
%             close(f)
% 
%             disp(['Saved neuron #' num2str(iClust)])
% 
%         end
% 
%     end
% 
%     disp('Done.')
% 
% end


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
                offset=0;
                for iCond = 1:data.nCond
                    % Here need to subselect the trials
                    indCond = find(data.cond==iCond);
                    rasterY = data.rasterY_perTarg.(rec{:}).(alignment){iMove}{iClust};
                    indTrial = rasterY';
                    indTrial(2:3:end) = indTrial(2:3:end)-1; % now contains only trial numbers
                    id2keep = ismember(indTrial, indCond);
                    rasterX = data.rasterX_perTarg.(rec{:}).(alignment){iMove}{iClust}(id2keep);
                    Y = rasterY(id2keep);
                    YY = Y; YY(2:3:end) = nan;
                    rasterY = findgroups(YY);
                    rasterY(2:3:end) = rasterY(1:3:end)+1;
                    plot(rasterX, offset+rasterY, '.', 'markersize', 2, 'color', data.cmap(iCond, :)')
                    hold on
                    xlabel(['Time from ' alignment(8:end) ' onset (s)'])
                    ylabel('Trial #')
                    axis([data.psth_perTarg_win.(alignment)(1) data.psth_perTarg_win.(alignment)(2) ...
                        0 data.nTrial+1])
                    fixTicks
                    offset = offset+length(indCond);
                end
                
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

            % close(f)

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
