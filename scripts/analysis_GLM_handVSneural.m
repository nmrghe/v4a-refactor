%% ANALYSIS_GLM_HANDVSNEURAL - (work in progress) encode the GPFA factors
% from the hand direction with a GLM at different lags
%
% Loads data/<session>/<session>_gpfa.mat and fits, for every lag between
% -lag_max and +lag_max, a GLM predicting each factor from the hand
% direction; plots the deviance as a function of the lag.
% NB: the positive-lag fit uses distribution '' and the negative-lag fit
% 'Normal' (both with a log link), as in the original version.

ccc;
cfg = v4a_config();

%% Parameters
sessions = {'y180410-codraw'}; % e.g. cfg.sessions
savefig = 0;
lag_max = 0.5; % s

%% Run every session
for iSession = 1:length(sessions)
    session = sessions{iSession};
    data = loadSession(session, 'gpfa');
    data = computeGLM_HandVSNeural_allTrial(data, lag_max);
end

%% Local functions

function data = computeGLM_HandVSNeural_allTrial(data, lag_max)
% For every lag (in neural bins, both signs), pool all trials and fit one
% GLM per factor predicting the factor from [cos sin] of the hand
% direction. Periods as in getOTL (40 ms after target 2 onset to the time
% the last target is reached).
% ADDS GLM.b_poslag/b_neglag{iShift} [nFactor x 3], GLM.dev_poslag/dev_neglag
% [nShift x nFactor], GLM.dev [nLag x nFactor] and lags; plots the
% deviance of every factor as a function of the lag

    lags = -lag_max:data.neural_wbin:lag_max; % in seconds

    for iShift = 1:(lag_max/data.neural_wbin)
        
        data.factors_poslag{iShift} = [];
        data.hand_dir_poslag{iShift} = [];
        data.factors_neglag{iShift} = [];
        data.hand_dir_neglag{iShift} = [];
        
        for iTrial = 1:data.nTrial
            t_start = data.targon_t(iTrial, 2)+0.04;
            t_stop = data.targreached_t(iTrial, data.nReach+1);
            ind_t_start_behav = findIndex(t_start, data.behav_t);
            ind_t_stop_behav = findIndex(t_stop, data.behav_t);
            ind_t_start_neural = findIndex(t_start, data.neural_t);
            ind_t_stop_neural = findIndex(t_stop, data.neural_t);

            hand_dir = deg2rad(data.hand_dir(iTrial, ind_t_start_behav:ind_t_stop_behav));
            behav_t = data.behav_t(ind_t_start_behav:ind_t_stop_behav);

            factors = data.factors.m(ind_t_start_neural:ind_t_stop_neural, :, iTrial); % time x factors
            neural_t = data.neural_t(ind_t_start_neural:ind_t_stop_neural);
            hand_dir_interp = interp1(behav_t, hand_dir, neural_t , 'spline');

            % Here we correl future hand_dir with current neural_dir
            v1 = hand_dir_interp(iShift:end);
            v2 = factors(1:length(v1), :);
            data.hand_dir_poslag{iShift} = [data.hand_dir_poslag{iShift} ; v1];
            data.factors_poslag{iShift} = [data.factors_poslag{iShift} ; v2];

            % Here we correl future neural_dir with current hand_dir
            v1 = factors(iShift:end, :);
            v2 = hand_dir_interp(1:length(v1));
            data.hand_dir_neglag{iShift} = [data.hand_dir_neglag{iShift} ; v2];
            data.factors_neglag{iShift} = [data.factors_neglag{iShift} ; v1];
        end

        X_poslag = [cos(data.hand_dir_poslag{iShift}) sin(data.hand_dir_poslag{iShift})];
        X_neglag = [cos(data.hand_dir_neglag{iShift}) sin(data.hand_dir_neglag{iShift})];
        for iFactor = 1:data.nFactor.m
            y_poslag = data.factors_poslag{iShift}(:, iFactor);
            [b_poslag, dev_poslag] = glmfit(X_poslag, y_poslag, '', 'Link', 'log');
            data.GLM.b_poslag{iShift}(iFactor, :) = b_poslag;
            data.GLM.dev_poslag(iShift, iFactor) = dev_poslag;

            y_neglag = data.factors_neglag{iShift}(:, iFactor);
            [b_neglag, dev_neglag] = glmfit(X_neglag, y_neglag, 'Normal', 'Link', 'log');
            data.GLM.b_neglag{iShift}(iFactor, :) = b_neglag;
            data.GLM.dev_neglag(iShift, iFactor) = dev_neglag;
        end
    end

    data.lags = lags(2:end-1);
    data.GLM.dev = [flip(data.GLM.dev_neglag(1:end, :)); data.GLM.dev_poslag(2:end, :)];
    figure;
    plot(data.lags, data.GLM.dev', '-')
end