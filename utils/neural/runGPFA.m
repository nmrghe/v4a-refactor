function data = runGPFA(data)
%RUNGPFA extract low-dimensional, smooth single-trial neural trajectories
% with Gaussian Process Factor Analysis (Yu et al., J Neurophysiol 2009).
%
% data = runGPFA(data)
%
% Runs GPFA separately on each recording (data.counts_struc, see
% formatSpikeGPFA). Results are cached by the GPFA toolbox in
% <datadir>/gpfa_runs/<session>-<rec>/ (re-used if they already exist).
%
% Notes:
% - GPFA discards units without any spike in the analysed trials, so the
%   loading matrix can have fewer rows than id_clust (see gpfa_clust).
% - GPFA returns the trials in a random order: they are re-sorted by trialId.
% - xDim and kernSD should ideally be chosen by cross-validation, see
%   utils/gpfa/example.m (Section 2) and plotPredErrorVsDim.
%
% ADDS:
% - neural_t [nTimeNeural x 1] bin times (s, relative to the start event),
%   neural_wbin (bin size, s), neural_wkernel (s)
% For each recording rec:
% - factors.(rec)         : [nTimeNeural x xDim x nTrial] orthonormalized factors
% - gpfa_loadings.(rec)   : [nNeuron x xDim] orthonormal loading matrix
% - gpfa_clust2keep.(rec) : [nUnit x 1] true for units kept by GPFA
% - gpfa_clust.(rec)      : cluster id of the units kept by GPFA

    method = 'gpfa'; % or two-stage methods: 'fa', 'ppca', 'pca'
    xDim = 8;        % number of latent dimensions
    kernSD = 30;     % ms, smoothing kernel (only used by two-stage methods)

    recordings = fieldnames(data.spike_clust);
    for iRec = 1:length(recordings)
        rec = recordings{iRec};
        runIdx = [data.fname '-' rec]; % unique ID for caching the results

        result = neuralTraj(runIdx, data.counts_struc.(rec), ...
            'method', method, 'xDim', xDim, 'kernSDList', kernSD);
        % Orthonormalize the trajectories (pp.621-622 of Yu et al. 2009)
        [estParams, seqTrain] = postprocess(result, 'kernSD', kernSD);

        % Put the trials back in their original order
        [~, order] = sort([seqTrain.trialId]);
        seqTrain = seqTrain(order);

        neural_t = data.win_GPFA(1):result.binWidth*1e-3:data.win_GPFA(2);
        data.neural_t = neural_t(1:end-1)';
        data.neural_wbin = result.binWidth*1e-3;  % s
        data.neural_wkernel = kernSD*1e-3;        % s
        data.gpfa_clust2keep.(rec) = result.hasSpikesBool;
        data.gpfa_loadings.(rec) = estParams.Corth;
        data.gpfa_clust.(rec) = data.id_clust.(rec)(data.gpfa_clust2keep.(rec));

        factors = nan(length(data.neural_t), xDim, data.nTrial); % time x factor x trial
        for ii = 1:length(seqTrain)
            factors(:, :, seqTrain(ii).trialId) = seqTrain(ii).xorth';
        end
        data.factors.(rec) = factors;
    end

end
