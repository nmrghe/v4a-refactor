function data = getOTL(data, lag_max)
%GETOTL optimal time lag (OTL) between the neural direction and the hand
% direction on every trial.
%
% data = getOTL(data)
% data = getOTL(data, lag_max) - lags between -lag_max and +lag_max s (default 1)
%
% On every trial, from 40 ms after the onset of target 2 (when directional
% information appears in the neural data) to the time the last target is
% reached, the hand direction (resampled on neural_t) is compared with the
% neural direction shifted by lags between -lag_max and +lag_max, using:
% - circ_corr  : circular correlation (maximized)
% - circ_rnorm : resultant length of the angular difference (maximized)
% - circ_rmean : mean angular difference (|.| minimized)
% - circ_rnrm  : circ_rnorm - |circ_rmean| (maximized)
% Positive lags mean that the neural direction precedes the hand.
%
% REQUIRES: data.neural_dir (see getNeuralDirection), data.hand_dir,
%           data.targon_t, data.targreached_t; CircStat toolbox
% ADDS:
% - lags [1 x nLag] (s)
% - correl.(measure).corr      : [nTrial x nLag] measure at every lag
% - correl.(measure).OTL       : [nTrial x 1] lag of the optimum
% - correl.(measure).optimum   : [nTrial x 1] value of the optimum
% - correl.(measure).rmean_OTL : [nTrial x 1] circ_rmean at that lag

    if nargin < 2
        lag_max = 1; % s
    end
    lags = -lag_max:data.neural_wbin:lag_max;
    nShift = lag_max/data.neural_wbin;

    for iTrial = 1:data.nTrial
        % Period of interest on this trial
        t_start = data.targon_t(iTrial, 2) + 0.04;
        t_stop = data.targreached_t(iTrial, data.nReach+1);
        ind_behav = findIndex(t_start, data.behav_t):findIndex(t_stop, data.behav_t);
        ind_neural = findIndex(t_start, data.neural_t):findIndex(t_stop, data.neural_t);

        hand_dir = deg2rad(data.hand_dir(iTrial, ind_behav));
        neural_dir = deg2rad(data.neural_dir(ind_neural, iTrial));
        hand_dir = interp1(data.behav_t(ind_behav), hand_dir, data.neural_t(ind_neural), 'spline');

        for iShift = 1:nShift
            % Positive lags: future hand direction vs current neural direction
            v_hand = hand_dir(iShift:end);
            v_neural = neural_dir(1:length(v_hand));
            circ_corr_poslag(iTrial, iShift) = circ_corrcc(v_hand, v_neural);
            circ_r_poslag(iTrial, iShift) = circ_r(v_hand - v_neural); % max when aligned
            circ_rmean_poslag(iTrial, iShift) = circ_mean(v_hand - v_neural);

            % Negative lags: future neural direction vs current hand direction
            v_neural = neural_dir(iShift:end);
            v_hand = hand_dir(1:length(v_neural));
            circ_corr_neglag(iTrial, iShift) = circ_corrcc(v_neural, v_hand);
            circ_r_neglag(iTrial, iShift) = circ_r(v_hand - v_neural);
            circ_rmean_neglag(iTrial, iShift) = circ_mean(v_hand - v_neural);
        end
    end

    % Concatenate negative and positive lags (shift #1 = lag 0 is kept once)
    data.lags = lags(2:end-1);
    joinLags = @(neg, pos) [flip(neg, 2) pos(:, 2:end)];
    data.correl.circ_rnorm.corr = joinLags(circ_r_neglag, circ_r_poslag);       % resultant length
    data.correl.circ_rmean.corr = joinLags(circ_rmean_neglag, circ_rmean_poslag); % mean difference
    data.correl.circ_corr.corr = joinLags(circ_corr_neglag, circ_corr_poslag);    % circular correlation
    data.correl.circ_rnrm.corr = data.correl.circ_rnorm.corr - abs(data.correl.circ_rmean.corr);
    % NB: the 4 measures are stored as fields in that order on purpose

    % Optimal lag of every measure
    measures = fieldnames(data.correl);
    for iMeasure = 1:length(measures)
        m = measures{iMeasure};
        if strcmp(m, 'circ_rmean')
            [optimum, ind_opt] = min(abs(data.correl.(m).corr), [], 2);
        else
            [optimum, ind_opt] = max(data.correl.(m).corr, [], 2);
        end
        data.correl.(m).OTL = data.lags(ind_opt)';
        data.correl.(m).optimum = optimum;
        data.correl.(m).rmean_OTL = getElemByColumn(data.correl.circ_rmean.corr, ind_opt)';
    end

end
