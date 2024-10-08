function data = getDimensionality(data)

    % Compute participation ratio on single-trial data at move onset
    [~, ~, ~, ~, lbds] = pca(data.state_prep);
    eigvals = lbds/100;
    data.PR_atMoveOnset = sum(eigvals)^2/sum(eigvals.^2);
    
    % Compute participation ratio on trial-avg dynamics pre-move onset
    t_pre_move = 200; % ms
    for iTrial = 1:data.nTrial
        ind_t_move_neural = findIndex(data.RT(iTrial, 1), data.neural_t);
        if ind_t_move_neural-t_pre_move/data.wbin>0
            singletrial_state_alignedMove(:, :, iTrial) = data.tensor((ind_t_move_neural-t_pre_move/data.wbin):ind_t_move_neural, :, iTrial);
        else
            singletrial_state_alignedMove(:, :, iTrial) = nan(t_pre_move/data.wbin+1, size(data.tensor, 2));
        end
    end
    % concatenate trial-avg trajectories pre-move
    unique_dir = unique(data.dir);
    % For every direction, define the average prep state ...
    singletrial_state_concat = []; %nan(length(unique_dir)*size(singletrial_state_alignedMove, 1), size(singletrial_state_alignedMove, 2));
    for ii = 1:length(unique_dir)
        iDir = unique_dir(ii);
        singletrial_state_concat = [singletrial_state_concat; ...
            nanmean(singletrial_state_alignedMove(:, :, data.dir==iDir), 3)];
    end
    [~, ~, ~, ~, lbds] = pca(singletrial_state_concat);
    eigvals = lbds/100;
    data.PR_dynamicsPreMove = sum(eigvals)^2/sum(eigvals.^2);

end

