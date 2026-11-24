%% ANALYSIS_DECODING_MISMATCH - match between the actual hand direction and
% the decoded (neural) direction along the hand path
%
% Loads data/<session>/<session>_gpfa.mat. On every trial, the neural
% direction is shifted by the trial's optimal time lag (OTL, circ_rnrm
% measure of getOTL) and compared with the hand direction at every neural
% bin. The null distribution compares it with the hand direction of the
% next trial (and its OTL). Figures (figs/<session>/neural/decoding/):
% - distrib_decoding_error : distribution of the median error of every
%   trial, data vs null
% - hand_dir_decoding_mismatch (optional) : hand paths colored by the error

ccc;
cfg = v4a_config();

%% Parameters
sessions = cfg.sessions; % default list, see utils/v4a_config.m
savefig = 1;
maxOTL = 0.5;            % s, OTLs outside [0 maxOTL] are considered bad fits
plots.handTrajMismatch = false;  showFig = 'off';

%% Run every session
for iSession = 1:length(sessions)
    session = sessions{iSession};
    data = loadSession(session, 'gpfa');
    data = initFigureOutput(data, session, 'neural/decoding', savefig);

    data = compute_decoding_mismatch(data, maxOTL);

    if plots.handTrajMismatch
        plotHandTraj2D_perTrial_withDecodingMismatch(data, showFig);
    end
    plotMismatchDistribution(data)
end

disp('Done.')

%% Local functions

function data = compute_decoding_mismatch(data, maxOTL)
% ADDS decoding_mismatch and decoding_mismatch_null [nTrial x nTimeNeural]:
% |hand direction - shifted neural direction| in deg (0-179), NaN where
% the shifted neural direction is not defined
    ind_hand_t = findIndex(data.behav_t', data.neural_t'); % behavior sample of every neural bin
    for iTrial = 1:data.nTrial
        neural_dir = data.neural_dir(:, iTrial);

        % Data: hand direction of the same trial
        hand_dir = data.hand_dir(iTrial, ind_hand_t)';
        OTL = robustOTL(data, data.correl.circ_rnrm.OTL(iTrial), maxOTL);
        data.decoding_mismatch(iTrial, :) = directionMismatch(neural_dir, hand_dir, OTL, data.neural_wbin);

        % Null: hand direction (and OTL) of the next trial
        iNext = mod(iTrial, data.nTrial) + 1;
        hand_dir = data.hand_dir(iNext, ind_hand_t)';
        OTL = robustOTL(data, data.correl.circ_rnrm.OTL(iNext), maxOTL);
        data.decoding_mismatch_null(iTrial, :) = directionMismatch(neural_dir, hand_dir, OTL, data.neural_wbin);
    end
end

function OTL = robustOTL(data, OTL, maxOTL)
% Replace an OTL outside [0 maxOTL] (bad fit): by the mean positive OTL
% of the session (rounded to a neural bin) for monkey y, by 0 for monkey j
    if OTL < 0 || OTL > maxOTL
        if data.monkey == 'y'
            OTL = mean(data.correl.circ_rnrm.OTL(data.correl.circ_rnrm.OTL > 0));
            OTL = data.neural_t(findIndex(OTL, data.neural_t));
        elseif data.monkey == 'j'
            OTL = 0;
        end
    end
end

function mismatch = directionMismatch(neural_dir, hand_dir, OTL, wbin)
% Delay the neural direction by OTL and compare it with the hand direction
    nShift = round(OTL/wbin);
    neural_dir_shifted = nan(1, length(neural_dir));
    neural_dir_shifted(nShift+1:end) = neural_dir(1:end-nShift);
    mismatch = floor(abs(wrapTo180(neural_dir_shifted' - hand_dir)))'; % between 0 and 179
end

function plotMismatchDistribution(data)
% Median decoding error of every trial: data vs null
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
    saveFigure(gcf, data, 'distrib_decoding_error')
end

function plotHandTraj2D_perTrial_withDecodingMismatch(data, showFig)
% Hand path of every trial (5 x 5 trials per page) colored by the decoding
% error (black: no decoded direction)
    
    nTrialPerPlot = 5^2;
    cmap = flip(brewermap(180, 'RdYlGn'));
    ind_hand_t = findIndex(data.behav_t', data.neural_t'); % behavior sample of every neural bin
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
            hand_x = data.hand_x(iTrial, ind_hand_t(ind_central_targoff:ind_lastperiph_targreached));
            hand_y = data.hand_y(iTrial, ind_hand_t(ind_central_targoff:ind_lastperiph_targreached));
            
            id_notnan = ~isnan(decoding_mismatch);
            id_nan = isnan(decoding_mismatch);
            
            scatter(hand_x(id_notnan)-data.target_x(1), ...
                    hand_y(id_notnan)-data.target_y(1), ...
                    10, cmap(decoding_mismatch(id_notnan)+1, :), 'filled')
            hold on
            scatter(hand_x(id_nan)-data.target_x(1), ...
                    hand_y(id_nan)-data.target_y(1), ...
                    10, 'k', 'filled')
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
        
        filename = 'hand_dir_decoding_mismatch';
        saveFigure(gcf, data, filename, iPlot>1)

        disp(['Saved trials #' num2str(((iPlot-1)*nTrialPerPlot + 1)) '-' num2str((iPlot*nTrialPerPlot))])
    end
    
end