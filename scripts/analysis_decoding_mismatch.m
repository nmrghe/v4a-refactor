% Plot the goodness of match between the actual and decoded (shifted) hand
% direction along the hand trajectory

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
    data.savepath = ['../figs/' session '/neural/decoding/'];
    data.savefig = savefig;
    if ~exist(data.savepath, 'dir') && data.savefig
        mkdir(data.savepath)
        mkdir([data.savepath '/vectorized'])
    end 

    % Compute the instantaneous mismatch (in degrees) between the actual
    % hand direction and the decoded (shifted) neural direction
    data = compute_decoding_mismatch(data);

    % % Plot the mismatch overlaid with the hand trajectory per trial
    % showFig = 'off';
    % plotHandTraj2D_perTrial_withDecodingMismatch(data, showFig);

    % Plot the average mismatch compared to null
    figure; 
    histogram(nanmedian(data.decoding_mismatch, 2), 0:5:180, 'FaceColor','k')
    hold on
    histogram(nanmedian(data.decoding_mismatch_null, 2), 0:5:180, 'FaceColor','w', 'FaceAlpha', 0.3)
    hold on
    xline(90, 'k--', 'linewidth', 1, 'HandleVisibility', 'off')
    hold on
    xline(nanmedian(data.decoding_mismatch, 'all'), 'r-', 'linewidth', 1, 'HandleVisibility', 'off')
    xlabel('Decoding error (deg)')
    ylabel('Trials')
    legend('Data', 'Null')
    title('Median decoding error within each trial')
    xlim([0 180])
    fixTicks

    annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle', 'none');

    % save the plots as a pdf file
    filename = 'distrib_decoding_error';
    exportgraphics(gcf, [data.savepath filename '.pdf'])
    set(gcf, 'renderer', 'Painters')
    exportgraphics(gcf, [data.savepath 'vectorized/' filename '.pdf'])

end

disp('Done.')

%%% FUNCTIONS

function data = compute_decoding_mismatch(data)
    
    for iTrial = 1:data.nTrial
        
        % Quickly compute the instant. mismatch between actual and
        % decoded hand direction (after shifting neural dir by OTL)
        neural_dir = (data.neural_dir(:, iTrial));
        ind_time2keep = findIndex(data.behav_t', data.neural_t');
        hand_dir = (data.hand_dir(iTrial, ind_time2keep)');
        OTL = data.correl.circ_rnrm.OTL(iTrial);
        if OTL<0 || OTL>0.5 % if fit was not good, take mean OTL instead
            if data.monkey=='y'
                OTL = mean(data.correl.circ_rnrm.OTL(data.correl.circ_rnrm.OTL>0));
                OTL = data.neural_t(findIndex(OTL, data.neural_t));
            elseif data.monkey=='j'
                OTL=0;
            end
        end
        neural_dir_shifted(1:round(OTL/data.neural_wbin)) = nan;
        neural_dir_shifted(round(OTL/data.neural_wbin)+1:length(neural_dir)) = neural_dir(1:end-round(OTL/data.neural_wbin));
        data.decoding_mismatch(iTrial, :) = floor(abs(wrapTo180(neural_dir_shifted'-hand_dir)))'; % between 0 and 179

        % For the null, simply shift by 1 trial
        if iTrial<data.nTrial
            hand_dir = (data.hand_dir(iTrial+1, ind_time2keep)');
            OTL = data.correl.circ_rnrm.OTL(iTrial+1);
        else
            hand_dir = (data.hand_dir(1, ind_time2keep)');
            OTL = data.correl.circ_rnrm.OTL(1);
        end

        if OTL<0 || OTL>0.5 % if fit was not good, take mean OTL instead
            if data.monkey=='y'
                OTL = mean(data.correl.circ_rnrm.OTL(data.correl.circ_rnrm.OTL>0));
                OTL = data.neural_t(findIndex(OTL, data.neural_t));
            elseif data.monkey=='j'
                OTL=0;
            end
        end
        neural_dir_shifted(1:round(OTL/data.neural_wbin)) = nan;
        neural_dir_shifted(round(OTL/data.neural_wbin)+1:length(neural_dir)) = neural_dir(1:end-round(OTL/data.neural_wbin));
        data.decoding_mismatch_null(iTrial, :) = floor(abs(wrapTo180(neural_dir_shifted'-hand_dir)))'; % between 0 and 179
    end

end

function plotHandTraj2D_perTrial_withDecodingMismatch(data, showFig)
    
    nTrialPerPlot = 5^2;
    cmap = flip(brewermap(180, 'RdYlGn'));
    for iPlot = 1:ceil(data.nTrial/nTrialPerPlot)
        f = fig_fullscreen;
        f.Visible = showFig;
        for iTrial = ((iPlot-1)*nTrialPerPlot + 1) : iPlot*nTrialPerPlot
            if iTrial > data.nTrial
                break
            end

            subplot(sqrt(nTrialPerPlot), sqrt(nTrialPerPlot), mod(iTrial-1, nTrialPerPlot)+1)
            ind_central_targoff = findIndex(data.targoff_t(iTrial, 1), data.neural_t);
            ind_lastperiph_targreached = findIndex(data.targreached_t(iTrial, data.nReach+1), data.neural_t);

            decoding_mismatch = data.decoding_mismatch(iTrial, ind_central_targoff:ind_lastperiph_targreached);
            hand_x = hand_x(ind_central_targoff:ind_lastperiph_targreached);
            hand_y = hand_y(ind_central_targoff:ind_lastperiph_targreached);
            
            id_notnan = ~isnan(decoding_mismatch);
            id_nan = isnan(decoding_mismatch);
            
            scatter(hand_x(id_notnan)-data.target_x(1), ...
                    hand_y(id_notnan)-data.target_y(1), ...
                    10, cmap(decoding_mismatch(id_notnan)+1, :), 'filled')
            hold on
            scatter(hand_x(id_nan)-data.target_x(1), ...
                    hand_y(id_nan)-data.target_y(1), ...
                    10, 'k', 'filled')
            % plot(data.hand_x(iTrial, ind_central_targoff:ind_lastperiph_targreached)'-data.target_x(1), ...
            % data.hand_y(iTrial, ind_central_targoff:ind_lastperiph_targreached)'-data.target_y(1), ...
            % 'color', [data.cmap(data.cond(iTrial), :) 1], 'linewidth', 1.5)
            % hold on
            % plot(data.hand_x(iTrial, ind_central_targoff)-data.target_x(1), ...
            %     data.hand_y(iTrial, ind_central_targoff)-data.target_y(1), ...
            %     'k.', 'markersize', 12)
            hold on
            plotTarget(data, 'centered');
            hold off
            axis([min(data.target_x-data.target_x(1))-2*data.target_rlogic(1) ...
                max(data.target_x-data.target_x(1))+2*data.target_rlogic(1) ...
                min(data.target_y-data.target_y(1))-2*data.target_rlogic(1) ...
                max(data.target_y-data.target_y(1))+2*data.target_rlogic(1)])
            axis('equal');
            set(gca,'XTick',[]);
            set(gca,'YTick',[]);
            title(['Trial ' num2str(iTrial) ' - ' sprintf('%d', data.target_pos(data.target_seq(iTrial, :)))]);
        end
        subtitle(data.fname);
        fixTicks
        tightfig;
        
        % save the plots as one single pdf file
        filename = 'hand_dir_decoding_mismatch';
        if data.savefig && iPlot==1
            exportgraphics(gcf, [data.savepath filename '.pdf'])
            set(gcf, 'renderer', 'Painters')
            exportgraphics(gcf, [data.savepath 'vectorized/' filename '.pdf'])
        elseif data.savefig && iPlot>1
            exportgraphics(gcf, [data.savepath filename '.pdf'], 'Append', true)
            set(gcf, 'renderer', 'Painters')
            exportgraphics(gcf, [data.savepath 'vectorized/' filename '.pdf'], 'Append', true)
        end

        disp(['Saved trials #' num2str(((iPlot-1)*nTrialPerPlot + 1)) '-' num2str((iPlot*nTrialPerPlot))])
    end
    
end