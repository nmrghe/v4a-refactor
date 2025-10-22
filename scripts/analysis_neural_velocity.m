% Investigate the relationship between the neural turns (i.e. when the
% neural velocity is minimum) to the behavior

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

    % figure; imagesc(data.neural_t, 1:data.nTrial, data.neural_turnId_singleTrial)

    for iTrial = 1:data.nTrial
        interTurnInterval{iTrial} = diff(data.neural_t(data.neural_turnId_singleTrial(iTrial, :)));
    end

    showFig = 'off';
    plot_neural_velocity(data, showFig);

end

disp('Done.')


% Functions

function plot_neural_velocity(data, showFig)
    
    for iTrial = 1:data.nTrial
        
        ind_hand_turns = find(data.hand_turnId_singleTrial(iTrial, :));
        ind_neural_turns = find(data.neural_turnId_singleTrial(iTrial, :));

        ind_hand_turns_behav_t= findIndex(data.neural_t(ind_hand_turns)', data.behav_t');

        figure('Visible', showFig);
        subplot(2, 1, 1)
        plot(data.behav_t, data.hand_vel(iTrial, :), 'k-')
        hold on
        plot(data.behav_t(ind_hand_turns_behav_t), data.hand_vel(iTrial, ind_hand_turns_behav_t), 'r.', 'markersize', 10)
        hold on
        for ind_neural_turn = ind_neural_turns
            xline(data.neural_t(ind_neural_turn), 'r-')
            hold on
        end
        for iReach = 1:data.nReach+1 % for each reach
            ind_targoff = findIndex(data.targoff_t(iTrial, iReach), data.behav_t);
            xline(data.behav_t(ind_targoff), 'k--');
            hold on
            ind_targon = findIndex(data.targon_t(iTrial, iReach), data.behav_t);
            xline(data.behav_t(ind_targon), 'k-');
            hold on
        end
        ylabel('Hand vel. (cm/s)');
        title(['Trial ' num2str(iTrial)])
        fixTicks;
        xlim([data.behav_t(1) data.targreached_t(iTrial, end)])

        subplot(2, 1, 2)
        plot(data.neural_t, data.neural_vel(:, iTrial), 'k-')
        hold on
        plot(data.neural_t(ind_neural_turns), data.neural_vel(ind_neural_turns, iTrial), 'r.', 'markersize', 10)
        hold on
        for ind_hand_turn = ind_hand_turns
            xline(data.neural_t(ind_hand_turn), 'r-')
            hold on
        end
        for iReach = 1:data.nReach+1 % for each reach
            ind_targoff = findIndex(data.targoff_t(iTrial, iReach), data.behav_t);
            xline(data.behav_t(ind_targoff), 'k--');
            hold on
            ind_targon = findIndex(data.targon_t(iTrial, iReach), data.behav_t);
            xline(data.behav_t(ind_targon), 'k-');
            hold on
        end
        xlabel(['Time from target 1 on (s)'])
        ylabel('Neural vel. (a.u.)');
        fixTicks;
        xlim([data.behav_t(1) data.targreached_t(iTrial, end)])

        annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle', 'none');

        % save the plots as one single pdf file
        filename = 'neuralVShand_vel_per_trial';
        if data.savefig && iTrial==1
            exportgraphics(gcf, [data.savepath filename '.pdf'])
            set(gcf, 'renderer', 'Painters')
            exportgraphics(gcf, [data.savepath 'vectorized/' filename '.pdf'])
        elseif data.savefig && iTrial>1
            exportgraphics(gcf, [data.savepath filename '.pdf'], 'Append', true)
            set(gcf, 'renderer', 'Painters')
            exportgraphics(gcf, [data.savepath 'vectorized/' filename '.pdf'], 'Append', true)
        end

        disp(['Saved trial #' num2str(iTrial)])
    end

end

function plotTrace(data, trace, turnId, time, iTrial)
    plot(time, trace(iTrial, :), 'k-', 'LineWidth', 1)
    hold on
    % for iMove = 1:data.nMove % for each submovement
    %     ind_move = findIndex(data.move_t(iTrial, iMove), time);
    %     plot(time(ind_move), trace(iTrial, ind_move), 'ko', 'markerfacecolor', 'w', 'Markersize', 4);
    %     hold on;
    %     ind_maxVel = findIndex(data.maxVel_t(iTrial, iMove), time);
    %     plot(time(ind_maxVel), trace(iTrial, ind_maxVel), 'k.', 'Markersize', 12);
    %     hold on;
    %     ind_maxAccel = findIndex(data.maxAccel_t(iTrial, iMove), time);
    %     plot(time(ind_maxAccel), trace(iTrial, ind_maxAccel), 'kx', 'Markersize', 6);
    %     hold on;
    % end
    ind_turnId = findIndex(data.neural_t(find(turnId(iTrial, :)))', time);
    plot(time(ind_turnId),  trace(iTrial, ind_turnId), 'k.', 'markersize', 10)
    hold on;
    for iReach = 1:data.nReach+1 % for each reach
        ind_targoff = findIndex(data.targoff_t(iTrial, iReach), time);
        plot(time(ind_targoff)*ones(size(min(0, min(trace(iTrial, :))):max(trace(iTrial, :)))), min(0, min(trace(iTrial, :))):max(trace(iTrial, :)), 'k--');
        hold on;
        ind_targon = findIndex(data.targon_t(iTrial, iReach), time);
        plot(time(ind_targon)*ones(size(min(0, min(trace(iTrial, :))):max(trace(iTrial, :)))), min(0, min(trace(iTrial, :))):max(trace(iTrial, :)), 'k-');
        hold on;
    end
    xlabel(['Time from ' data.start_label ' (s)'])
    title(['Trial ' num2str(iTrial)])
    fixTicks;
    axis([time(1) time(end) min(0, min(trace(iTrial, :))) max(trace(iTrial, :))])
end