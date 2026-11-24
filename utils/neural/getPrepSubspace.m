function data = getPrepSubspace(data)
%GETPREPSUBSPACE define a "preparatory" subspace from the neural states at
% the onset of the first movement, and project all single-trial factors on it.
%
% data = getPrepSubspace(data)
%
% The prep subspace is spanned by the PCs of the condition-averaged
% factors (motor array, data.factors.m) at movement onset (first movement).
%
% REQUIRES: data.factors.m, data.neural_t, data.RT, data.cond, data.nCond
% ADDS:
% - state_prep [nTrial x nFactor], avg_state_prep [nCond x nFactor],
%   mean_prep [1 x nFactor] : single-trial / condition-avg / grand-mean state
% - coeff_prep [nFactor x nPC], coeff2D_prep [nFactor x 2] : PCA loadings
% - proj2D_avg_state_prep, proj2D_state_prep : projections on the top 2 PCs
% - projPCs_avg_state_prep, projPCs_state_prep : projections on all PCs
% - proj2D_singletrial_state [nTimeNeural x 2 x nTrial],
%   projPCs_singletrial_state [nTimeNeural x nPC x nTrial] : projection of
%   the whole single-trial trajectories

    factors = data.factors.m; % time x factor x trial

    % Neural state at the onset of the first movement on every trial
    ind_t_move = findIndices(data.RT(:, 1), data.neural_t);
    prep_state = nan(data.nTrial, size(factors, 2));
    for iTrial = 1:data.nTrial
        prep_state(iTrial, :) = factors(ind_t_move(iTrial), :, iTrial);
    end

    % Condition-averaged prep states and their PCs
    avg_state_prep = nan(data.nCond, size(factors, 2));
    for iCond = 1:data.nCond
        avg_state_prep(iCond, :) = nanmean(prep_state(data.cond == iCond, :), 1);
    end
    data.state_prep = prep_state;
    data.avg_state_prep = avg_state_prep;
    data.mean_prep = mean(avg_state_prep, 1);
    data.coeff_prep = pca(avg_state_prep);
    data.coeff2D_prep = data.coeff_prep(:, 1:2);

    project = @(X, coeff) (X - data.mean_prep)*coeff;
    data.proj2D_avg_state_prep = project(data.avg_state_prep, data.coeff2D_prep);
    data.proj2D_state_prep = project(data.state_prep, data.coeff2D_prep);
    data.projPCs_avg_state_prep = project(data.avg_state_prep, data.coeff_prep);
    data.projPCs_state_prep = project(data.state_prep, data.coeff_prep);

    % Project the whole single-trial trajectories (time x PC x trial)
    for iTrial = 1:data.nTrial
        data.proj2D_singletrial_state(:, :, iTrial) = project(factors(:, :, iTrial), data.coeff2D_prep);
        data.projPCs_singletrial_state(:, :, iTrial) = project(factors(:, :, iTrial), data.coeff_prep);
    end

end
