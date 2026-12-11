function data = getNeuralDirection(data, decoder, varargin)
%GETNEURALDIRECTION "neural direction": the reach direction encoded by the
% instantaneous neural state, with one of two decoders.
%
% data = getNeuralDirection(data)                      manifold decoder (as before)
% data = getNeuralDirection(data, 'manifold')
% data = getNeuralDirection(data, 'IC')                IC decoder
% data = getNeuralDirection(data, 'IC', 'Power', 2, 'ICs', 'centerout')
%
% 'manifold' (default): project the state onto the IC manifold and read
%   out the reach angle it encodes. data.manifold (see getManifold) has 360
%   points, point k encoding the reach angle k-1 deg; each neural state is
%   assigned to its closest point.
% 'IC': no manifold. Every condition-averaged IC votes with the unit vector
%   of its reach direction, weighted by the inverse of its distance to the
%   state (to the power 'Power', weights summing to 1), see decodeDirIC.
%   The result is a vector: its angle is the decoded direction, its norm
%   (0 to 1) is 1 when the state is exactly at an IC and close to 0 far
%   from all the ICs (e.g. at their center).
%   Options: 'Power' (default 2), 'ICs' = 'centerout' (default: ICs of the
%   center-out movement, data.polygon_neural_centerout and
%   data.polygon_dir_centerout) or 'all' (ICs of all the movements,
%   data.polygon_neural and data.polygon_dir).
%
% REQUIRES: data.proj2D_singletrial_state, and
%   'manifold': data.manifold, data.proj2D_singletrial_perTarg.alignedTarg
%   'IC'      : data.polygon_neural_centerout, data.polygon_dir_centerout
%               (or data.polygon_neural, data.polygon_dir), see getManifold
% ADDS:
%   'manifold':
%   - neural_dir [nTimeNeural x nTrial] : direction in deg, between 0 and 359
%   - neural_dir_perTarg{iMove} [nT x nTrial] : same, aligned on target onset.
%     NB: these values are the manifold index, i.e. between 1 and 360
%     (offset by 1 deg compared to neural_dir).
%   'IC' (data.neural_dir is not changed):
%   - neural_dirIC      [nTimeNeural x nTrial] : direction in deg (0-360, not rounded)
%   - neural_dirIC_norm [nTimeNeural x nTrial] : norm of the decoded vector (0-1)
%   - dirIC : the ICs used (IC [nIC x 2], IC_dir [nIC x 1] deg) and power

    if nargin < 2 || isempty(decoder)
        decoder = 'manifold';
    end

    switch decoder
        case 'manifold'
            for iTrial = 1:data.nTrial
                ind_manifold = dsearchn(data.manifold, data.proj2D_singletrial_state(:, :, iTrial));
                data.neural_dir(:, iTrial) = ind_manifold - 1; % between 0 and 359 (deg)

                for iMove = 1:data.nMove
                    ind_manifold = dsearchn(data.manifold, data.proj2D_singletrial_perTarg.alignedTarg{iMove}(:, :, iTrial));
                    data.neural_dir_perTarg{iMove}(:, iTrial) = ind_manifold;
                end
            end

        case 'IC'
            p = inputParser;
            addParameter(p, 'Power', 2);
            addParameter(p, 'ICs', 'centerout');
            parse(p, varargin{:});
            switch p.Results.ICs
                case 'centerout'
                    IC = data.polygon_neural_centerout;
                    IC_dir = data.polygon_dir_centerout;
                case 'all'
                    IC = data.polygon_neural;
                    IC_dir = data.polygon_dir;
                otherwise
                    error('''ICs'' must be ''centerout'' or ''all''.')
            end
            nTime = size(data.proj2D_singletrial_state, 1);
            data.neural_dirIC = nan(nTime, data.nTrial);
            data.neural_dirIC_norm = nan(nTime, data.nTrial);
            for iTrial = 1:data.nTrial
                [data.neural_dirIC(:, iTrial), data.neural_dirIC_norm(:, iTrial)] = ...
                    decodeDirIC(data.proj2D_singletrial_state(:, :, iTrial), IC, IC_dir, p.Results.Power);
            end
            data.dirIC.IC = IC;
            data.dirIC.IC_dir = IC_dir(:);
            data.dirIC.power = p.Results.Power;
            data.dirIC.ICs = p.Results.ICs;

        otherwise
            error('decoder must be ''manifold'' or ''IC''.')
    end

end
