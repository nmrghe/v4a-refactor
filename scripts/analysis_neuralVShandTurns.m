% Test the correlation between hand and neural turns, which look almost
% synchronised at the trial level based on the videos

% Clear workspace
ccc;

% Load session of interest
sessions = ...
    {...
    'j210702-land'
    % 'y180911-land' 
    % 'y180410-codraw'
    % 'j210805-codraw'
    };

savefig = 0;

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

    neural_turnId = data.neural_turnId_singleTrial;
    hand_turnId = data.hand_turnId_singleTrial;
    res = compute_delay(data, neural_turnId, hand_turnId);
    counts_hand_turnDelay = histcounts(res.hand_turnDelay_all, res.lag_peri_turn, "Normalization","probability");

    boot_delay_concat = []; counts_hand_turnDelay_bootstrap = [];
    for iBoot = 1:data.nBootstrap
        neural_turnId = data.neural_turnId_singleTrial;
        hand_turnId = circshift(data.hand_turnId_singleTrial, iBoot, 1); % shift trials to create surrogate data
        boot{iBoot} = compute_delay(data, neural_turnId, hand_turnId);
        boot_delay_concat = [boot_delay_concat; boot{iBoot}.hand_turnDelay_all];
        counts_hand_turnDelay_bootstrap(iBoot, :) = histcounts(boot{iBoot}.hand_turnDelay_all, res.lag_peri_turn, "Normalization","probability");
    end

    counts_hand_turnDelay_bootstrap = sort(counts_hand_turnDelay_bootstrap, 1);

    inter_neural_turn_interval_all = [];
    inter_hand_turn_interval_all = [];
    for iTrial = 1:data.nTrial
        inter_neural_turn_interval{iTrial} = diff(data.neural_t(neural_turnId(iTrial, :)));
        inter_hand_turn_interval{iTrial} = diff(data.neural_t(hand_turnId(iTrial, :)));
        inter_neural_turn_interval_all = [inter_neural_turn_interval_all; inter_neural_turn_interval{iTrial}];
        inter_hand_turn_interval_all = [inter_hand_turn_interval_all; inter_hand_turn_interval{iTrial}];
        mean_inter_neural_turn_interval(iTrial) = mean(inter_neural_turn_interval{iTrial});
        mean_inter_hand_turn_interval(iTrial) = mean(inter_hand_turn_interval{iTrial});
    end
    figure;
    histogram(inter_neural_turn_interval_all, 0:0.02:0.8)
    hold on 
    histogram(inter_hand_turn_interval_all, 0:0.02:0.8)

    figure;
    plot(mean_inter_neural_turn_interval, mean_inter_hand_turn_interval, 'k.')

    % Plot the distribution of neural states at hand turns 
    figure;
    for iTrial = 1:data.nTrial
        ind_turn = find(hand_turnId(iTrial, :));
        ind_turn(data.neural_t(ind_turn)<0.3) = [];
        scatter(data.proj2D_singletrial_state(ind_turn, 1, iTrial), ...
                data.proj2D_singletrial_state(ind_turn, 2, iTrial), ...
                10, 'k', 'filled')
        hold on
    end
    hold on
    plot(data.manifold_centerout(:, 1), data.manifold_centerout(:, 2), 'k-', 'LineWidth', 2)


    % Correlate the number of hand and neural turns
    figure;
    nHandTurn = sum(logical(hand_turnId), 2);
    nNeuralTurn = sum(logical(neural_turnId), 2);

    [rho, pval] = corr(nHandTurn, nNeuralTurn);

    figure;
    hand_edges = 0:30;
    neural_edges = 0:30;
    N = histcounts2(nHandTurn,nNeuralTurn,hand_edges,neural_edges);
    imagesc(N')
    set(gca,'YDir','normal')
    hold on
    h = refline(1, 0);
    h.Color = 'k';
    hold on
    h = refline(2, 0);
    h.Color = 'r';
    axis([1 30 1 30])
    xlabel('# of hand turns')
    ylabel('# of neural turns')
    title(['\rho = ' num2str(rho) ', p = ' num2str(pval)])
    fixTicks;

    figure;
    x = (res.lag_peri_turn(1:end-1)+res.lag_peri_turn(2:end))/2;
    counts_hand_turnDelay_bootLow = counts_hand_turnDelay_bootstrap(2, :);
    counts_hand_turnDelay_bootHigh = counts_hand_turnDelay_bootstrap(end-1, :);
    plot(x, counts_hand_turnDelay, 'k-', 'LineWidth', 1)
    hold on
    ciplot(counts_hand_turnDelay_bootLow, counts_hand_turnDelay_bootHigh, x, 'k')
    legend('Data', 'Null', 'Location', 'northwest')
    hold on
    xline(0, 'k--','HandleVisibility','off')
    hold on
    M = ceil(max(counts_hand_turnDelay)*100)/100;
    ind_sig_high = find(counts_hand_turnDelay>counts_hand_turnDelay_bootHigh);
    ind_sig_low = find(counts_hand_turnDelay<counts_hand_turnDelay_bootLow);
    % plot(x(union(ind_sig_high, ind_sig_low)),counts_hand_turnDelay(union(ind_sig_high, ind_sig_low)), 'k.', 'MarkerSize', 10)
    % plot(x(union(ind_sig_high, ind_sig_low)), M*ones(size(union(ind_sig_high, ind_sig_low))), 'k.')
    axis([-0.35 0.35 0 M])
    xlabel('Lag (s)')
    ylabel('Proba.')
    title('Probability of hand turn | neural turn @ t=0')
    fixTicks

    annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle', 'none');

    % save the plots as a pdf file
    filename = ['lag_HandVSNeural_turn'];
    exportgraphics(gcf, [data.savepath filename '.pdf'])
    set(gcf, 'renderer', 'Painters')
    exportgraphics(gcf, [data.savepath 'vectorized/' filename '.pdf'])
    
end

disp('Done.')


function out = compute_delay(data, neural_turnId, hand_turnId)
    
    win_peri_turn = [-0.4 0.4]; % in s
    win_peri_turn_bins = win_peri_turn/data.neural_wbin; % neural bins
    lag_peri_turn = win_peri_turn(1):data.neural_wbin:win_peri_turn(2);
     
    hand_turnDelay_all = [];
    for iTrial = 1:data.nTrial
        ind_neural_turns = find(neural_turnId(iTrial, :));
        % crop indices so that we're sure we can look in the window around
        % the index without going out of bounds
        ind_neural_turns(ind_neural_turns+win_peri_turn_bins(1)<=0) = [];
        ind_neural_turns(ind_neural_turns+win_peri_turn_bins(2)>length(data.neural_t)) = [];
        if ~isempty(ind_neural_turns)
            for ind_neural_turn = ind_neural_turns
                local_hand_turnIds = hand_turnId(iTrial, (ind_neural_turn+win_peri_turn_bins(1)):(ind_neural_turn+win_peri_turn_bins(2)));
                ind_potential_hand_turns = find(local_hand_turnIds);
                if ~isempty(ind_potential_hand_turns)
                    [~, ind_min_delay] =  min(abs(lag_peri_turn(ind_potential_hand_turns))); % find the hand turn closest to the neural turn
                    hand_turnDelay_all = [hand_turnDelay_all; lag_peri_turn(ind_potential_hand_turns(ind_min_delay))];
                end
                
            end
        end
    end

    out.hand_turnDelay_all = hand_turnDelay_all;
    out.lag_peri_turn = lag_peri_turn;

end

% % Test the correlation between hand and neural turns, which look almost
% % synchronised at the trial level based on the videos
% 
% % Clear workspace
% ccc;
% 
% % Load session of interest
% sessions = ...
%     {...
%     'j210702-land'
%     'y180911-land'
%     'y180410-codraw'
%     'j210805-codraw'
%     };
% 
% savefig = 0;
% 
% nSession = length(sessions);
% for iSession = 1:nSession
% 
%     session = sessions{iSession};
%     load(['../data/' session '/' session '_gpfa.mat'])
% 
%     % % Temporary
%     % data = getNeuralTurns(data);
% 
%     % Setup everything for saving the figures
%     data.savepath = ['../figs/' session '/neural/decoding/'];
%     data.savefig = savefig;
%     if ~exist(data.savepath, 'dir') && data.savefig
%         mkdir(data.savepath)
%         mkdir([data.savepath '/vectorized'])
%     end 
% 
%     neural_turnMag_singleTrial = data.neural_turnMag_singleTrial;
%     hand_turnMag_singleTrial = data.hand_turnMag_singleTrial;
% 
%     res = compute_delay(data, neural_turnMag_singleTrial, hand_turnMag_singleTrial);
%     counts_hand_turnDelay = histcounts(res.hand_turnDelay_all, res.lag_peri_turn, "Normalization","probability");
% 
%     boot_delay_concat = []; counts_hand_turnDelay_bootstrap = [];
%     for iBoot = 1:data.nBootstrap
%         neural_turnMag_singleTrial = data.neural_turnMag_singleTrial;
%         hand_turnMag_singleTrial = circshift(data.hand_turnMag_singleTrial, iBoot, 1); % shift trials to create surrogate data
%         boot{iBoot} = compute_delay(data, neural_turnMag_singleTrial, hand_turnMag_singleTrial);
%         boot_delay_concat = [boot_delay_concat; boot{iBoot}.hand_turnDelay_all];
%         counts_hand_turnDelay_bootstrap(iBoot, :) = histcounts(boot{iBoot}.hand_turnDelay_all, res.lag_peri_turn, "Normalization","probability");
%     end
% 
%     counts_hand_turnDelay_bootstrap = sort(counts_hand_turnDelay_bootstrap, 1);
% 
%     % figure;
%     % % subplot(2, 1, 1)
%     % histogram(res.hand_turnDelay_all, res.lag_peri_turn, 'FaceColor','k', 'Normalization','probability')
%     % hold on
%     % histogram(boot_delay_concat, res.lag_peri_turn, 'FaceColor','w', 'Normalization','probability', 'FaceAlpha', 0.3)
%     % axis([-0.35 0.35 0 0.1])
%     % legend('Data', 'Null')
%     % xlabel('Lag (s)')
%     % ylabel('Proba.')
%     % fixTicks
% 
%     figure;
%     x = (res.lag_peri_turn(1:end-1)+res.lag_peri_turn(2:end))/2;
%     counts_hand_turnDelay_bootLow = counts_hand_turnDelay_bootstrap(2, :);
%     counts_hand_turnDelay_bootHigh = counts_hand_turnDelay_bootstrap(end-1, :);
%     plot(x, counts_hand_turnDelay, 'k-', 'LineWidth', 1)
%     hold on
%     ciplot(counts_hand_turnDelay_bootLow, counts_hand_turnDelay_bootHigh, x, 'k')
%     legend('Data', 'Null', 'Location', 'northwest')
%     hold on
%     xline(0, 'k--','HandleVisibility','off')
%     hold on
%     M = ceil(max(counts_hand_turnDelay)*100)/100;
%     ind_sig_high = find(counts_hand_turnDelay>counts_hand_turnDelay_bootHigh);
%     ind_sig_low = find(counts_hand_turnDelay<counts_hand_turnDelay_bootLow);
%     % plot(x(union(ind_sig_high, ind_sig_low)),counts_hand_turnDelay(union(ind_sig_high, ind_sig_low)), 'k.', 'MarkerSize', 10)
%     % plot(x(union(ind_sig_high, ind_sig_low)), M*ones(size(union(ind_sig_high, ind_sig_low))), 'k.')
%     axis([-0.35 0.35 0 M])
%     xlabel('Lag (s)')
%     ylabel('Proba.')
%     title('Probability of hand turn | neural turn @ t=0')
%     fixTicks
% 
%     annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle', 'none');
% 
%     % save the plots as a pdf file
%     filename = ['lag_HandVSNeural_turn'];
%     exportgraphics(gcf, [data.savepath filename '.pdf'])
%     set(gcf, 'renderer', 'Painters')
%     exportgraphics(gcf, [data.savepath 'vectorized/' filename '.pdf'])
% 
% end
% 
% 
% function out = compute_delay(data, neural_turnMag_singleTrial, hand_turnMag_singleTrial)
% 
%     neural_turn_thresh = 0.5;
%     hand_turn_thresh = 0.5;
%     win_peri_turn = [-0.4 0.4]; % in s
%     win_peri_turn_bins = win_peri_turn/data.neural_wbin; % neural bins
%     lag_peri_turn = win_peri_turn(1):data.neural_wbin:win_peri_turn(2);
% 
%     neural_turnMags_all = [];
%     hand_turnMags_all = [];
%     hand_turnDelay_all = [];
%     for iTrial = 2:data.nTrial
%         neural_turnMags = neural_turnMag_singleTrial(iTrial, :);
%         hand_turnMags = hand_turnMag_singleTrial(iTrial, :);%data.hand_turnMag_singleTrial(randi(data.nTrial), :);%
%         ind_neural_turns = find(neural_turnMags>neural_turn_thresh);
%         ind_neural_turns(ind_neural_turns+win_peri_turn_bins(1)<=0) = [];
%         ind_neural_turns(ind_neural_turns+win_peri_turn_bins(2)>length(data.neural_t)) = [];
%         if ~isempty(ind_neural_turns)
%             for ind_neural_turn = ind_neural_turns
%                 local_hand_turnMags = hand_turnMags((ind_neural_turn+win_peri_turn_bins(1)):(ind_neural_turn+win_peri_turn_bins(2)));
%                 ind_potential_hand_turns = find(local_hand_turnMags>hand_turn_thresh);
%                 if ~isempty(ind_potential_hand_turns)
%                     [~, ind_min_delay] =  min(abs(lag_peri_turn(ind_potential_hand_turns)));
%                     hand_turnDelay_all = [hand_turnDelay_all; lag_peri_turn(ind_potential_hand_turns(ind_min_delay))];
%                     hand_turnMags_all = [hand_turnMags_all; local_hand_turnMags(ind_potential_hand_turns(ind_min_delay))];
%                     neural_turnMags_all = [neural_turnMags_all; neural_turnMags(ind_neural_turn)];
%                 end
% 
%             end
%         end
%     end
% 
%     out.hand_turnDelay_all = hand_turnDelay_all;
%     out.hand_turnMags_all = hand_turnMags_all;
%     out.neural_turnMags_all = neural_turnMags_all;
%     out.lag_peri_turn = lag_peri_turn;
% 
% end