function data = getNeuralDirection(data)
%GETNEURALDIRECTION "neural direction": project the instantaneous neural
% state onto the IC manifold and read out the reach angle it encodes.
%
% data = getNeuralDirection(data)
%
% data.manifold (see getManifold) has 360 points, point k encoding the
% reach angle k-1 deg. Each neural state is assigned to its closest point.
%
% REQUIRES: data.manifold, data.proj2D_singletrial_state,
%           data.proj2D_singletrial_perTarg.alignedTarg
% ADDS:
% - neural_dir [nTimeNeural x nTrial] : direction in deg, between 0 and 359
% - neural_dir_perTarg{iMove} [nT x nTrial] : same, aligned on target onset.
%   NB: these values are the manifold index, i.e. between 1 and 360
%   (offset by 1 deg compared to neural_dir).

    for iTrial = 1:data.nTrial
        ind_manifold = dsearchn(data.manifold, data.proj2D_singletrial_state(:, :, iTrial));
        data.neural_dir(:, iTrial) = ind_manifold - 1; % between 0 and 359 (deg)

        for iMove = 1:data.nMove
            ind_manifold = dsearchn(data.manifold, data.proj2D_singletrial_perTarg.alignedTarg{iMove}(:, :, iTrial));
            data.neural_dir_perTarg{iMove}(:, iTrial) = ind_manifold;
        end
    end

end
