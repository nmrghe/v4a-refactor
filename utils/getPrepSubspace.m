% function data = getPrepSubspace(data)
% % Here the prep subspace is defined as top 2 PCs explaining the variance in
% % time from target on and movement across trials
% 
%     % Extract the single trial trajectory from target on to move (cout)
%     mat = [];
%     for iTrial = 1:data.nTrial
%         t_cout_targon = data.targon_t(iTrial, 2);
%         t_cout_move = data.RT(iTrial, 1);
%         ind_t_targon = findIndex(t_cout_targon, data.neural_t);
%         ind_t_move = findIndex(t_cout_move, data.neural_t);
%         if ind_t_move>ind_t_targon % only consider RT>0
%             mat = [mat; data.factors.m(ind_t_targon:ind_t_move, :, iTrial)]; % (trialxtime) x factors
%         end
%     end
% 
%     data.mean_prep = mean(mat, 1);
%     data.coeff_prep = pca(mat);
%     data.coeff2D_prep = data.coeff_prep(:, 1:2);
% 
%     % Project single-trial neural trajectory onto prep subspace (tensor)
%     % nTime x 2 x nTrial
%     for iTrial = 1:data.nTrial
%         data.proj2D_singletrial_state(:, :, iTrial) = ...
%             (data.factors.m(:, :, iTrial)-data.mean_prep)*data.coeff2D_prep;
%     end
% 
% end

function data = getPrepSubspace(data)
% Here the prep subspace is defined as top 2 PCs explaining the variance 
% in across the trial-avg states computed at movement onset

    % First, align data on first movement onset to define the prep states
    for iTrial = 1:data.nTrial
        t_move = data.RT(iTrial, 1);
        ind_t_move = findIndex(t_move, data.neural_t);
        prep_state(iTrial, :) = data.factors.m(ind_t_move, :, iTrial);
    end

    % Compute avg prep state per condition
    for iCond = 1:data.nCond
        indCond = (data.cond == iCond);
        avg_state_prep(iCond, :) = nanmean(prep_state(indCond, :), 1); % nCond x GPFA comp
    end
    data.state_prep = prep_state;
    data.avg_state_prep = avg_state_prep;
    data.mean_prep = mean(avg_state_prep, 1);
    data.coeff_prep = pca(avg_state_prep);
    data.coeff2D_prep = data.coeff_prep(:, 1:2);

    data.proj2D_avg_state_prep = (data.avg_state_prep-data.mean_prep)*data.coeff2D_prep;
    data.proj2D_state_prep = (data.state_prep-data.mean_prep)*data.coeff2D_prep;

    % Project single-trial neural trajectory onto prep subspace (tensor)
    % nTime x 2 x nTrial
    for iTrial = 1:data.nTrial
        data.proj2D_singletrial_state(:, :, iTrial) = (data.factors.m(:, :, iTrial)-data.mean_prep)*data.coeff2D_prep;
    end

    data.projPCs_avg_state_prep = (data.avg_state_prep-data.mean_prep)*data.coeff_prep;
    data.projPCs_state_prep = (data.state_prep-data.mean_prep)*data.coeff_prep;

    % Project single-trial neural trajectory onto prep subspace (tensor)
    % nTime x nPCs x nTrial
    for iTrial = 1:data.nTrial
        data.projPCs_singletrial_state(:, :, iTrial) = (data.factors.m(:, :, iTrial)-data.mean_prep)*data.coeff_prep;
    end

end

