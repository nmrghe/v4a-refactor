function data = getOTL(data)
    
    lag_max = 1; % in seconds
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
            % % NEED to be careful with resultant since it can be biased if there is a
            % % constant offset between neural and hand direction...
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
    data.correl.circ_rnorm.corr = [flip(circ_r_neglag, 2) circ_r_poslag(:, 2:end)]; % resultant norm
    data.correl.circ_rmean.corr = [flip(circ_rmean_neglag, 2) circ_rmean_poslag(:, 2:end)]; % resultant avg direction
    data.correl.circ_corr.corr = [flip(circ_corr_neglag, 2) circ_corr_poslag(:, 2:end)]; % xcorr
    data.correl.circ_rnrm.corr = data.correl.circ_rnorm.corr - abs(data.correl.circ_rmean.corr); % mixed to maximize
    
    correls = fieldnames(data.correl);
    nCorrel = length(correls);
    for iCorrel = 1:nCorrel
        correl = correls{iCorrel};
        if strcmp(correl, 'circ_corr') || strcmp(correl, 'circ_rnorm') || strcmp(correl, 'circ_rnrm')
             [extrema_correl, ind_extrema_correl] = max(data.correl.(correl).corr, [], 2);
        elseif strcmp(correl, 'circ_rmean')
            [extrema_correl, ind_extrema_correl] = min(abs(data.correl.(correl).corr), [], 2);
        end
        data.correl.(correl).OTL = data.lags(ind_extrema_correl)';
        data.correl.(correl).optimum = extrema_correl;

        ind_OTL = findIndex(data.correl.(correl).OTL', data.lags')';
        data.correl.(correl).rmean_OTL = getElemByColumn(data.correl.circ_rmean.corr, ind_OTL)';
    end

end

