function data = getNeuralDirection(data)
% Project the instantaneous neural state onto the manifold and infer the
% intended direction

    for iTrial = 1:data.nTrial
        ind_manifold = dsearchn(data.manifold, data.proj2D_singletrial_state(:, :, iTrial));
        data.neural_dir(:, iTrial) = ind_manifold-1; % between 0 and 359 (deg)
        
        for iMove = 1:data.nMove
            ind_manifold = dsearchn(data.manifold, data.proj2D_singletrial_perTarg.alignedTarg{iMove}(:, :, iTrial));
            data.neural_dir_perTarg{iMove}(:, iTrial) = ind_manifold;
        end
    end
end

