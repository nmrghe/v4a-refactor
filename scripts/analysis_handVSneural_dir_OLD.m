% Correlate the decoded neural angle along the manifold with the actual
% hand direction on every trial

% TO DO:
% change the OTL computation to take the time of minimum circ_mean as well
% and compare to all the others. There is probably a trade-off to find
% between take the time of min circ_mean and of max resultant to make sure
% the data is not simply highly variable around zero...


% Clear workspace
ccc;

% Load session of interest
% session = 'j210805-codraw'; 
% session = 'y180410-codraw';
% session = 'j210702-land';
session = 'y180911-land';

load(['../data/' session '/' session '_gpfa.mat'])

% Setup everything for saving the figures
data.savepath = ['../figs/' session '/neural/decoding/'];
data.savefig = 1;
if ~exist(data.savepath, 'dir') && data.savefig
    mkdir(data.savepath)
    mkdir([data.savepath '/vectorized'])
end 

% First correlate hand and neural direction at multiple lags
lag_max = 1; % in seconds
% exclude_centerout = 0;
data = computeCorrelHandVSNeural_allTrial(data, lag_max);

% % Plot the correlation for all trials
% thresh = 0;
% % NEED to be careful with resultant since it can be biased if there is a
% % constant offset between neural and hand direction...
% plotCircResultant_HandVSNeural_allTrial(data, thresh);
% 
% thresh = 0;
% plotCircCorr_HandVSNeural_allTrial(data, thresh);

figure; plot(data.circ_rmean_OTL, rad2deg(data.circ_rmean_min), 'k.');

figure;
imagesc(data.lags, 1:data.nTrial, abs(rad2deg(data.circ_rmean)))
colorbar
hold on
[min_circ_rmean, ind_min_circ_rmean] = min(abs(data.circ_rmean), [], 2);
plot(data.lags(ind_min_circ_rmean), 1:data.nTrial, 'k.')
xlabel('Lag in s (>0 if neural precedes behavior)')
ylabel('Trial')
fixTicks

figure;
histogram(data.lags(ind_min_circ_rmean), data.lags(1):0.04:data.lags(end), 'FaceColor', 'k')
xline(0, 'Color', 'k', 'LineStyle', '--', 'LineWidth', 1.5);
hold on
% xline(median(data.lags(ind_max_distr(max_distr>thresh))), 'Color', 'r', 'LineStyle', '-', 'LineWidth', 1.5);
xlim([data.lags(1) data.lags(end)])
% xticks(-nShift:100:nShift);
% xticklabels
xlabel('Lag in s (>0 if neural precedes behavior)')
ylabel('# of trials')
fixTicks

figure;
plot(data.lags, abs(rad2deg(data.circ_rmean))')

% % 
% lag_max = 0.4; % in seconds
% data = computeCorrelHandVSNeural_perTarg(data, lag_max);
% 
% thresh = 0;
% plotCorrelHandVSNeural_perTarg(data, thresh)

% % Plot the resultant as a function of lags for all trials 
% figure;
% for iTrial = 1:data.nTrial
%     plot(data.lags, data.circ_r(iTrial, :))
%     hold on;
% end
 
% % Plot the aligned neural and hand direction for all trials
% % DOES NOT WORK if exclude_centerout=1
% showFig = 'off';
% plotDecodedDirection_singleTrial(data, showFig);

% plotDecodedDirection_perTarg(data);


%% Functions

function plotCircResultant_HandVSNeural_allTrial(data, thresh)
    
    trials = 1:data.nTrial;
    
    figure;
    imagesc(data.lags, trials, data.circ_r)
    hold on
    plot(data.circ_r_OTL(data.circ_r_max>thresh), trials(data.circ_r_max>thresh), 'k.')
    xlabel('Lag in s (>0 if neural precedes behavior)')
    ylabel('Trial')
    % title('Resultant')
    fixTicks
    
    figure;
    histogram(data.circ_r_OTL(data.circ_r_max>thresh), data.lags(1):0.04:data.lags(end), 'FaceColor', 'k')
    hold on
    xline(0, 'Color', 'k', 'LineStyle', '--', 'LineWidth', 1.5);
    hold on
    % xline(median(data.lags(ind_max_distr(max_distr>thresh))), 'Color', 'r', 'LineStyle', '-', 'LineWidth', 1.5);
    xlim([data.lags(1) data.lags(end)])
    % xticks(-nShift:100:nShift);
    % xticklabels
    xlabel('Lag in s (>0 if neural precedes behavior)')
    ylabel('# of trials')
    title('Resultant')
    fixTicks
    
end


function plotCircCorr_HandVSNeural_allTrial(data, thresh)
    
    trials = 1:data.nTrial;
    
    figure;
    imagesc(data.lags, trials, data.circ_corr)
    hold on
    plot(data.circ_corr_OTL(data.circ_corr_max>thresh), trials(data.circ_corr_max>thresh), 'k.')
    xlabel('Lag in s (>0 if neural precedes behavior)')
    ylabel('Trial')
    % title('Resultant')
    fixTicks
    
    figure;
    histogram(data.circ_corr_OTL(data.circ_corr_max>thresh), data.lags(1):0.04:data.lags(end), 'FaceColor', 'k')
    hold on
    xline(0, 'Color', 'k', 'LineStyle', '--', 'LineWidth', 1.5);
    hold on
    % xline(median(data.lags(ind_max_distr(max_distr>thresh))), 'Color', 'r', 'LineStyle', '-', 'LineWidth', 1.5);
    xlim([data.lags(1) data.lags(end)])
    % xticks(-nShift:100:nShift);
    % xticklabels
    xlabel('Lag in s (>0 if neural precedes behavior)')
    ylabel('# of trials')
    title('Correlation')
    fixTicks
    
end

function data = computeCorrelHandVSNeural_allTrial(data, lag_max)

    lags = -lag_max:data.neural_wbin:lag_max; % in seconds
    
    % Only use data following target 1 onset + 40 ms where they start to be
    % meaningul direcitonal information in the neural data
    for iTrial = 1:data.nTrial
        t_start = data.targon_t(iTrial, 2)+0.04;
        t_stop = data.targreached_t(iTrial, data.nReach+1);
        ind_t_start_behav = findIndex(t_start, data.behav_t);
        ind_t_stop_behav = findIndex(t_stop, data.behav_t);
        ind_t_start_neural = findIndex(t_start, data.neural_t);
        ind_t_stop_neural = findIndex(t_stop, data.neural_t);

        hand_dir = deg2rad(data.hand_dir(iTrial, ind_t_start_behav:ind_t_stop_behav));
        behav_t = data.behav_t(ind_t_start_behav:ind_t_stop_behav);
        neural_dir = deg2rad(data.neural_dir(ind_t_start_neural:ind_t_stop_neural, iTrial));
        neural_t = data.neural_t(ind_t_start_neural:ind_t_stop_neural);
        hand_dir_interp = interp1(behav_t, hand_dir, neural_t , 'spline');
    
        for iShift = 1:(lag_max/data.neural_wbin)
            % Here we correl future hand_dir with current neural_dir
            v1 = hand_dir_interp(iShift:end);
            v2 = neural_dir(1:length(v1));
            rho = circ_corrcc(v1, v2);
            circ_corr_poslag(iTrial, iShift) = rho;
            circ_r_poslag(iTrial, iShift) = circ_r(v1-v2); % this will be max when v1 and v2 are aligned
            circ_rmean_poslag(iTrial, iShift) = circ_mean(v1-v2);
            
            % Here we correl future neural_dir with current hand_dir
            v1 = neural_dir(iShift:end);
            v2 = hand_dir_interp(1:length(v1));
            rho = circ_corrcc(v1, v2);
            circ_corr_neglag(iTrial, iShift) = rho;
            circ_r_neglag(iTrial, iShift) = circ_r(v2-v1);
            circ_rmean_neglag(iTrial, iShift) = circ_mean(v2-v1);
        end

    end
    
    data.lags = lags(2:end-1);
    data.circ_rnorm = [flip(circ_r_neglag, 2) circ_r_poslag(:, 2:end)]; % resultant norm
    data.circ_rmean = [flip(circ_rmean_neglag, 2) circ_rmean_poslag(:, 2:end)]; % resultant avg direction
    data.circ_corr = [flip(circ_corr_neglag, 2) circ_corr_poslag(:, 2:end)]; % xcorr

    % Here find all minima for the mean, and take the one that is >0
    ind_zero = findIndex(-0.1, data.lags);
    ismin = islocalmin(abs(data.circ_rmean), 2);
    for iTrial = 1:data.nTrial
        ind_min_rmean = find(ismin(iTrial, :));
        ind_min_rmean = ind_min_rmean(ind_min_rmean>ind_zero); 
        [min_circ_rmean3, ind_min_circ_rmean3] = min(abs(data.circ_rmean(iTrial, ind_min_rmean)));
        if ~isempty(ind_min_rmean)
            data.circ_rmean_OTL(iTrial, 1) = data.lags(ind_min_rmean(ind_min_circ_rmean3));
            data.circ_rmean_min(iTrial, 1) = min_circ_rmean3;
        else
            data.circ_rmean_OTL(iTrial, 1) = nan;
            data.circ_rmean_min(iTrial, 1) = nan;
        end
    end

end

% % OLD Version
% function data = computeCorrelHandVSNeural_allTrial(data, lag_max, exclude_centerout)
% 
%     lags = -lag_max:data.neural_wbin:lag_max; % in seconds
% 
%     % may want to cut also the part where the hand is not moving
%     for iTrial = 1:data.nTrial
%         id2keep = ~isnan(data.hand_dir(iTrial, :)); % remove nans
%         hand_dir = deg2rad(data.hand_dir(iTrial, id2keep));
%         behav_t = data.behav_t(id2keep);
%         if exclude_centerout == 1 % if want to exclude center-out
%             % find when first target was reached and keep data onward
%             t_targreached = data.targreached_t(iTrial, 2);
%             ind_t_targreached = findIndex(t_targreached, behav_t);
%             hand_dir = hand_dir(ind_t_targreached:end);
%             behav_t = behav_t(ind_t_targreached:end);
%         end
%         ind_neural_start = findIndex(behav_t(1), data.neural_t);
%         ind_neural_end = findIndex(behav_t(end), data.neural_t);
%         neural_dir = deg2rad(data.neural_dir(ind_neural_start:ind_neural_end, iTrial));
%         neural_t = data.neural_t(ind_neural_start:ind_neural_end);
%         hand_dir_interp = interp1(behav_t, hand_dir, neural_t , 'spline');
% 
%         for iShift = 1:(lag_max/data.neural_wbin)
%             % Here we correl future hand_dir with current neural_dir
%             v1 = hand_dir_interp(iShift:end);
%             v2 = neural_dir(1:length(v1));
%             rho = circ_corrcc(v1, v2);
%             circ_corr_poslag(iTrial, iShift) = rho;
%             circ_r_poslag(iTrial, iShift) = circ_r(v1-v2); % this will be max when v1 and v2 are aligned
%             circ_rmean_poslag(iTrial, iShift) = circ_mean(v1-v2);
% 
%             % Here we correl future neural_dir with current hand_dir
%             v1 = neural_dir(iShift:end);
%             v2 = hand_dir_interp(1:length(v1));
%             rho = circ_corrcc(v1, v2);
%             circ_corr_neglag(iTrial, iShift) = rho;
%             circ_r_neglag(iTrial, iShift) = circ_r(v2-v1);
%             circ_rmean_neglag(iTrial, iShift) = circ_mean(v2-v1);
%         end
% 
%     end
% 
%     data.lags = lags(2:end-1);
%     data.circ_r = [flip(circ_r_neglag, 2) circ_r_poslag(:, 2:end)];
%     data.circ_rmean = [flip(circ_rmean_neglag, 2) circ_rmean_poslag(:, 2:end)];
%     data.circ_corr = [flip(circ_corr_neglag, 2) circ_corr_poslag(:, 2:end)];
% 
%     [max_circ_r, ind_max_circ_r] = max(data.circ_r, [], 2);
%     data.circ_r_OTL = data.lags(ind_max_circ_r)';
%     data.circ_r_max = max_circ_r;
%     data.circ_rmean_max = getElemByColumn(data.circ_rmean, ind_max_circ_r)';
%     [min_circ_rmean, ind_min_circ_rmean] = min(abs(data.circ_rmean), [], 2);
%     data.circ_rmean_OTL = data.lags(ind_min_circ_rmean)';
%     data.circ_rmean_min = min_circ_rmean;
% 
%     [max_circ_corr, ind_max_circ_corr] = max(data.circ_corr, [], 2);
%     data.circ_corr_OTL = data.lags(ind_max_circ_corr)';
%     data.circ_corr_max = max_circ_corr;
% 
%     % Here find all minima for the mean, and take the one that is >0
%     ind_zero = findIndex(0, data.lags);
%     ismin = islocalmin(abs(data.circ_rmean), 2);
%     for iTrial = 1:data.nTrial
%         ind_min_rmean = find(ismin(iTrial, :));
%         ind_min_rmean = ind_min_rmean(ind_min_rmean>ind_zero); 
%         [min_circ_rmean3, ind_min_circ_rmean3] = min(abs(data.circ_rmean(iTrial, ind_min_rmean)));
%         if ~isempty(ind_min_rmean)
%             data.circ_rmean_OTL3(iTrial, 1) = data.lags(ind_min_rmean(ind_min_circ_rmean3));
%             data.circ_rmean_min3(iTrial, 1) = min_circ_rmean3;
%         else
%             data.circ_rmean_OTL3(iTrial, 1) = nan;
%             data.circ_rmean_min3(iTrial, 1) = nan;
%         end
%     end
% 
%     % Here fist find all maxima for the resultant (corresponding to all
%     % error vectors pointing a given direction) and then among them take
%     % the one associated with the smallest mean error. 
%     % ONLY take if the delay is greater than zero
%     ismax = islocalmax(data.circ_r, 2);
%     ind_zero = findIndex(0, data.lags);
%     for iTrial = 1:data.nTrial
%         ind_max_r = find(ismax(iTrial, :));
%         ind_max_r = ind_max_r(ind_max_r>ind_zero); 
%         [min_circ_rmean2, ind_min_circ_rmean2] = min(abs(data.circ_rmean(iTrial, ind_max_r)));
%         if ~isempty(ind_max_r)
%             data.circ_rmean_OTL2(iTrial, 1) = data.lags(ind_max_r(ind_min_circ_rmean2));
%             data.circ_rmean_min2(iTrial, 1) = min_circ_rmean2;
%         else
%             data.circ_rmean_OTL2(iTrial, 1) = nan;
%             data.circ_rmean_min2(iTrial, 1) = nan;
%         end
%     end
% 
% end

function plotCorrelHandVSNeural_perTarg(data, thresh)
    
    trials = 1:data.nTrial;
    
    fig_fullscreen;
    for iMove=1:data.nMove
        subplot(2, data.nMove, iMove)
        imagesc(data.lags_perTarg, trials, data.circ_r_perTarg{iMove})
        hold on
        plot(data.circ_r_OTL_perTarg{iMove}, trials(data.circ_r_max_perTarg{iMove}>thresh), 'k.')
        xlabel('Lag in s (>0 if neural precedes behavior)')
        ylabel('Trial')
        title(['Target' num2str(iMove)])
        fixTicks
        
        subplot(2, data.nMove, data.nMove+iMove)
        histogram(data.circ_r_OTL_perTarg{iMove}, data.lags_perTarg(1):0.04:data.lags_perTarg(end), 'FaceColor', 'k')
        hold on
        xline(0, 'Color', 'k', 'LineStyle', '--', 'LineWidth', 1.5);
        hold on
        % xline(median(data.lags(ind_max_distr(max_distr>thresh))), 'Color', 'r', 'LineStyle', '-', 'LineWidth', 1.5);
        xlim([data.lags_perTarg(1) data.lags_perTarg(end)])
        % xticks(-nShift:100:nShift);
        % xticklabels
        xlabel('Lag in s (>0 if neural precedes behavior)')
        ylabel('# of trials')
        fixTicks
    end

end


function data = computeCorrelHandVSNeural_perTarg(data, lag_max)

    % running this should be temporary, useless once I've updated the
    % pipeline to align data properly in getStateAlignedPerTarg
    % and save again
    data = getStateAlignedPerTarg(data);

    lags = -lag_max:data.neural_wbin:lag_max; % in seconds
    
    % may want to cut also the part where the hand is not moving
    for iMove = 1:data.nMove
        
        for iTrial = 1:data.nTrial
            hand_dir = deg2rad(data.hand_dir_perTarg{iMove}(:, iTrial));
            neural_dir = deg2rad(data.neural_dir_perTarg{iMove}(:, iTrial));
        
            for iShift = 1:(lag_max/data.neural_wbin)
                % Here we correl future hand_dir with current neural_dir
                v1 = hand_dir(iShift:end);
                v2 = neural_dir(1:length(v1));
                rho = circ_corrcc(v1, v2);
                circ_corr_poslag{iMove}(iTrial, iShift) = rho;
                circ_r_poslag{iMove}(iTrial, iShift) = circ_r(v1-v2); % this will be max when v1 and v2 are aligned
        
                % Here we correl future neural_dir with current hand_dir
                v1 = neural_dir(iShift:end);
                v2 = hand_dir(1:length(v1));
                rho = circ_corrcc(v1, v2);
                circ_corr_neglag{iMove}(iTrial, iShift) = rho;
                circ_r_neglag{iMove}(iTrial, iShift) = circ_r(v2-v1);
            end
        end

        data.lags_perTarg = lags(2:end-1);
        data.circ_r_perTarg{iMove} = [flip(circ_r_neglag{iMove}, 2) circ_r_poslag{iMove}(:, 2:end)];
        data.circ_corr_perTarg{iMove} = [flip(circ_corr_neglag{iMove}, 2) circ_corr_poslag{iMove}(:, 2:end)];
    
        [max_circ_r, ind_max_circ_r] = max(data.circ_r_perTarg{iMove}, [], 2);
        data.circ_r_OTL_perTarg{iMove} = data.lags_perTarg(ind_max_circ_r)';
        data.circ_r_max_perTarg{iMove} = max_circ_r;
    
        [max_circ_corr, ind_max_circ_corr] = max(data.circ_corr_perTarg{iMove}, [], 2);
        data.circ_corr_OTL_perTarg{iMove} = data.lags_perTarg(ind_max_circ_corr)';
        data.circ_corr_max_perTarg{iMove} = max_circ_corr;
    end
    
end


function plotDecodedDirection_perTarg(data)
    
    for iTrial = 1:10%data.nTrial
        f=fig_fullscreen;
        for iMove = 1:data.nMove
            OTL = data.circ_r_OTL_perTarg{iMove}(iTrial); % optimal time lag in ms;
            max_circ_r = data.circ_r_max_perTarg{iMove}(iTrial);
    
            subplot(3, data.nMove, iMove)
            plot(data.state_t_perTarg, wrapTo360(data.neural_dir_perTarg{iMove}(:, iTrial)), 'k-');
            xlim([data.state_t_perTarg(1) data.state_t_perTarg(end)])
            ylim([0 360])
            ylabel('Neural direction (°)')
            fixTicks
        
            subplot(3, data.nMove, data.nMove+iMove)
            plot(data.state_t_perTarg, wrapTo360(data.hand_dir_perTarg{iMove}(:, iTrial)), 'b-');
            xlim([data.state_t_perTarg(1) data.state_t_perTarg(end)])
            ylim([0 360])
            ylabel('Hand direction (°)')
            fixTicks
        
            subplot(3, data.nMove, 2*data.nMove+iMove)
            plot(data.state_t_perTarg, wrapTo360(data.hand_dir_perTarg{iMove}(:, iTrial)), 'b-');
            hold on
            plot(data.state_t_perTarg+OTL, wrapTo360(data.neural_dir_perTarg{iMove}(:, iTrial)), 'k--');
            xlim([data.state_t_perTarg(1) data.state_t_perTarg(end)])
            ylim([0 360])
            ylabel('Direction (°)')
            xlabel(['Time from Targ ' num2str(iMove) ' onset (s)'])
            % title(['Resultant = ' num2str(round(max_circ_r, 2)) ', lag = ' num2str(OTL) ' ms'])
            fixTicks
     
        end
        subtitle(['Trial ' num2str(iTrial)]);
        fixTicks
        annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle', 'none');
    
        tightfig;
        % save the plots as one single pdf file
        filename = ['correl_handVSneuralDirection'];
        if data.savefig && iFactor==1
            exportgraphics(gcf, [data.savepath filename '.pdf'])
            set(gcf, 'renderer', 'Painters')
            exportgraphics(gcf, [data.savepath 'vectorized/' filename '.pdf'])
        elseif data.savefig && iTrial>1
            exportgraphics(gcf, [data.savepath filename '.pdf'], 'Append', true)
            set(gcf, 'renderer', 'Painters')
            exportgraphics(gcf, [data.savepath 'vectorized/' filename '.pdf'], 'Append', true)
        end

        close(f)

        disp(['Saved Trial #' num2str(iTrial)])
    end

end

function plotDecodedDirection_singleTrial(data, showFig)
    
    for iTrial = 1:data.nTrial
        id2keep = ~isnan(data.hand_dir(iTrial, :));
        behav_t = data.behav_t(id2keep);
        ind_neural_start = findIndex(behav_t(1), data.neural_t);
        ind_neural_end = findIndex(behav_t(end), data.neural_t);
        neural_t = data.neural_t(ind_neural_start:ind_neural_end);
        OTL = data.circ_rmean_OTL(iTrial); % optimal time lag in ms;
        min_circ_rmean = data.circ_rmean_min(iTrial);

        f=fig_fullscreen;
        f.Visible = showFig;

        subplot(3, 1, 1)
        plot(neural_t, wrapTo360(data.neural_dir(ind_neural_start:ind_neural_end, iTrial)), 'k-');
        xlim([neural_t(1) neural_t(end)])
        ylim([0 360])
        ylabel('Neural direction (°)')
        fixTicks
    
        subplot(3, 1, 2)
        plot(behav_t, wrapTo360(data.hand_dir(iTrial, id2keep)), 'b-');
        xlim([behav_t(1) behav_t(end)])
        ylim([0 360])
        ylabel('Hand direction (°)')
        fixTicks
    
        subplot(3, 1, 3)
        plot(behav_t, wrapTo360(data.hand_dir(iTrial, id2keep)), 'b-');
        hold on
        plot(neural_t+OTL, wrapTo360(data.neural_dir(ind_neural_start:ind_neural_end, iTrial)), 'k--');
        xlim([behav_t(1) behav_t(end)])
        ylim([0 360])
        ylabel('Direction (°)')
        xlabel('Time from Target 1 onset (s)')
        title(['Mean = ' num2str(round(min_circ_rmean, 2)) ', lag = ' num2str(OTL) ' ms'])
        fixTicks

        % subplot(3, 1, 3)
        % polarplot(deg2rad(data.hand_dir(iTrial, id2keep)), behav_t, 'b-');
        % hold on
        % polarplot(deg2rad(data.neural_dir(ind_neural_start:ind_neural_end, iTrial)), neural_t+OTL, 'k--');
        % % xlim([behav_t(1) behav_t(end)])
        % % ylim([0 360])
        % % ylabel('Direction (°)')
        % % xlabel('Time from Target 1 onset (s)')
        % % title(['xcorr = ' num2str(round(max_correl, 2)) ', lag = ' num2str(OTL) ' ms'])
        % fixTicks

        subtitle(['Trial ' num2str(iTrial)]);
        fixTicks
        annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle', 'none');

        tightfig;
        
        % save the plots as one single pdf file
        filename = 'handVSneuralDirection_realigned_allTrials';
        if data.savefig && iTrial==1
            exportgraphics(gcf, [data.savepath filename '.pdf'])
            set(gcf, 'renderer', 'Painters')
            exportgraphics(gcf, [data.savepath 'vectorized/' filename '.pdf'])
        elseif data.savefig && iTrial>1
            exportgraphics(gcf, [data.savepath filename '.pdf'], 'Append', true)
            set(gcf, 'renderer', 'Painters')
            exportgraphics(gcf, [data.savepath 'vectorized/' filename '.pdf'], 'Append', true)
        end

        close(f)

        disp(['Saved Trial #' num2str(iTrial)])

    end

    disp('Done.')

end

function computeDecodedTrajectory(data)

    for iTrial = 1:10%data.nTrial

        OTL = data.circ_rmean_OTL(iTrial);

        t_start = data.targon_t(iTrial, 2)+0.04;
        t_stop = data.targreached_t(iTrial, data.nReach+1)-OTL;
        ind_t_start_neural = findIndex(t_start, data.neural_t);
        ind_t_stop_neural = findIndex(t_stop, data.neural_t);
        
        hand_dir_decoded = data.neural_dir(ind_t_start_neural:ind_t_stop_neural, iTrial);

        % interpolate hand velocity to match the sampling of the neural
        % data
        hand_vel_interp = interp1(data.behav_t, data.hand_vel(iTrial, :), data.neural_t);
        hand_x_interp = interp1(data.behav_t, data.hand_x(iTrial, :), data.neural_t);
        hand_y_interp = interp1(data.behav_t, data.hand_y(iTrial, :), data.neural_t);
        hand_pos_interp = [hand_x_interp hand_y_interp];
        
        % Shift behavior by the OTL
        hand_vel_shifted = hand_vel_interp(floor(OTL/data.neural_wbin)+(ind_t_start_neural:ind_t_stop_neural));
        hand_pos_shifted = hand_pos_interp(floor(OTL/data.neural_wbin)+(ind_t_start_neural:ind_t_stop_neural), :);
        hand_pos_init = hand_pos_shifted(1, :);
        
        % Now integrate the decoded direction, starting from the initial
        % hand position to compute the decoded hand trajectory
        hand_pos_decoded = [];
        hand_pos_decoded(1, :) = hand_pos_init;
        for iBin = 2:length(hand_dir_decoded)
            hand_dir_rad = deg2rad(hand_dir_decoded(iBin-1));
            hand_dx = hand_vel_shifted(iBin-1)*cos(hand_dir_rad)*data.neural_wbin;
            hand_dy = hand_vel_shifted(iBin-1)*sin(hand_dir_rad)*data.neural_wbin;
            hand_pos_decoded(iBin, 1) = hand_pos_decoded(iBin-1, 1) + hand_dx;
            hand_pos_decoded(iBin, 2) = hand_pos_decoded(iBin-1, 2) + hand_dy;
        end

        fig_fullscreen;
        subplot(1, 2, 1)
        plot(hand_pos_shifted(:, 1), hand_pos_shifted(:, 2), 'k.-')
        hold on 
        plotTarget(data);
        subplot(1, 2, 2)
        plot(hand_pos_decoded(:, 1), hand_pos_decoded(:, 2), 'k.-')
        hold on
        plotTarget(data);
        subtitle(['Trial : ' num2str(iTrial)])

    end

end