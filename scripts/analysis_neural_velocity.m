%% ANALYSIS_NEURAL_VELOCITY - relation between neural turns (minima of
% neural speed) and the behavior
%
% Loads data/<session>/<session>_gpfa.mat and, for every trial, plots the
% hand speed (top) and the neural speed (bottom; speed of the 2D
% trajectory in the prep subspace). Turns (speed minima) of each signal
% are marked with red dots, and shown as red lines on the other signal.
% Target onsets (-) and offsets (--) are shown as black lines.
% Saved as one pdf page per trial in figs/<session>/neural/decoding/
% neuralVShand_vel_per_trial.pdf (if savefig).

ccc;
cfg = v4a_config();

%% Parameters
sessions = cfg.sessions; % default list, see utils/v4a_config.m
savefig = 1;
showFig = 'off';

%% Run every session
for iSession = 1:length(sessions)
    session = sessions{iSession};
    data = loadSession(session, 'gpfa');
    data = initFigureOutput(data, session, 'neural/decoding', savefig);

    % Intervals between consecutive neural turns on every trial (not used further yet)
    for iTrial = 1:data.nTrial
        interTurnInterval{iTrial} = diff(data.neural_t(data.neural_turnId_singleTrial(iTrial, :)));
    end

    plot_neural_velocity(data, showFig);
end

disp('Done.')

%% Local functions

function plot_neural_velocity(data, showFig)
% One page per trial: hand speed (top) and neural speed (bottom)
    for iTrial = 1:data.nTrial
        ind_hand_turns = find(data.hand_turnId_singleTrial(iTrial, :));     % in neural_t
        ind_neural_turns = find(data.neural_turnId_singleTrial(iTrial, :)); % in neural_t
        ind_hand_turns_behav_t = findIndex(data.neural_t(ind_hand_turns)', data.behav_t');

        figure('Visible', showFig);
        subplot(2, 1, 1)
        plot(data.behav_t, data.hand_vel(iTrial, :), 'k-')
        hold on
        plot(data.behav_t(ind_hand_turns_behav_t), data.hand_vel(iTrial, ind_hand_turns_behav_t), 'r.', 'markersize', 10)
        hold on
        markTimes(data.neural_t(ind_neural_turns))
        markTaskEvents(data, iTrial)
        ylabel('Hand vel. (cm/s)');
        title(['Trial ' num2str(iTrial)])
        fixTicks;
        xlim([data.behav_t(1) data.targreached_t(iTrial, end)])

        subplot(2, 1, 2)
        plot(data.neural_t, data.neural_vel(:, iTrial), 'k-')
        hold on
        plot(data.neural_t(ind_neural_turns), data.neural_vel(ind_neural_turns, iTrial), 'r.', 'markersize', 10)
        hold on
        markTimes(data.neural_t(ind_hand_turns))
        markTaskEvents(data, iTrial)
        xlabel(['Time from target 1 on (s)'])
        ylabel('Neural vel. (a.u.)');
        fixTicks;
        xlim([data.behav_t(1) data.targreached_t(iTrial, end)])

        annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle', 'none');

        saveFigure(gcf, data, 'neuralVShand_vel_per_trial', iTrial>1)
        disp(['Saved trial #' num2str(iTrial)])
    end
end

function markTimes(times)
% Red vertical line at every time
    for t = times(:)'
        xline(t, 'r-')
        hold on
    end
end

function markTaskEvents(data, iTrial)
% Black vertical lines at target offsets (--) and onsets (-)
    for iReach = 1:data.nReach+1
        xline(data.behav_t(findIndex(data.targoff_t(iTrial, iReach), data.behav_t)), 'k--');
        hold on
        xline(data.behav_t(findIndex(data.targon_t(iTrial, iReach), data.behav_t)), 'k-');
        hold on
    end
end
