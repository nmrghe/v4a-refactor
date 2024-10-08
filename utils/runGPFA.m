function data = runGPFA( data ) 
% Run Gaussian Process Factor Analysis on the neural data

% A few comments about GPFA 
% first need to format the spiking data properly (see formatSpike below)
% one thing to note also is that GPFA removes neurons that have no spikes
% which explains why the size of C matrix does not necessarily match the
% number of neurons (since it has removed the ones with no spikes). Also be
% careful because GPFA sort the trials in a random order so need to keep
% track of trial ID for correspondance

    % Check how many simultaneous recordings (e.g., from different cerebus)
    recordings = fieldnames(data.spike_clust);
    nRec = length(recordings); 

    for iRec = 1:nRec % for each dataset
        
        rec = recordings(iRec);
        dat = data.counts_struc.(rec{:});

        % Define a unique ID (= session date + array) for saving GPFA results 
        runIdx = [data.fname '-' rec{1}];
        
        % Select method to extract neural trajectories:
        % 'gpfa' -- Gaussian-process factor analysis
        % 'fa'   -- Smooth and factor analysis
        % 'ppca' -- Smooth and probabilistic principal components analysis
        % 'pca'  -- Smooth and principal components analysis
        method = 'gpfa';
        
        % Select number of latent dimensions
        xDim = 8;
        % NOTE: The optimal dimensionality should be found using
        %       cross-validation (Section 2) below.
        
        % If using a two-stage method ('fa', 'ppca', or 'pca'), select
        % standard deviation (in msec) of Gaussian smoothing kernel.
        kernSD = 30;
        % NOTE: The optimal kernel width should be found using
        %       cross-validation (Section 2) below.
        
        % Extract neural trajectories
        result = neuralTraj(runIdx, dat, 'method', method, 'xDim', xDim, 'kernSDList', kernSD);
        % NOTE: This function does most of the heavy lifting.
        %
        % Orthonormalize neural trajectories
        [estParams, seqTrain] = postprocess(result, 'kernSD', kernSD);
        % NOTE: The importance of orthnormalization is described on
        %       pp.621-622 of Yu et al., J Neurophysiol, 2009.
        
        % Reorder the rows (trials) of seqtrain which have been mixed up
        T = struct2table(seqTrain); % convert the struct array to a table
        sortedT = sortrows(T, 'trialId'); % sort the table by 'trialId'
        seqTrain = table2struct(sortedT); % change it back to struct array
        
        neural_t = data.win_GPFA(1):result.binWidth*1e-3:data.win_GPFA(2);
        data.neural_t = neural_t(1:end-1)';
        data.neural_wbin = result.binWidth*1e-3; % in s
        data.neural_wkernel = kernSD*1e-3; % in s
        data.gpfa_clust2keep.(rec{:}) = result.hasSpikesBool;
        data.gpfa_loadings.(rec{:}) = estParams.Corth; % save the orthonormal GPFA basis
        data.gpfa_clust.(rec{:}) = data.id_clust.(rec{:})(data.gpfa_clust2keep.(rec{:}));
        
        nTrial = data.nTrial;
        nTime = size(data.neural_t, 1);
        nComp = xDim;
        tensor = nan(nTime, nComp, nTrial); % time x component x trial
        for ii = 1:length(seqTrain)
            iTrial = seqTrain(ii).trialId;
            tensor(:, :, iTrial) = seqTrain(ii).xorth';% time x component x trial
        end
        data.factors.(rec{:}) = tensor;

        % % ========================================================
        % % 2) Full cross-validation to find:
        % %  - optimal state dimensionality for all methods
        % %  - optimal smoothing kernel width for two-stage methods
        % % ========================================================
        % 
        % % Select number of cross-validation folds
        % numFolds = 4;
        % 
        % % Perform cross-validation for different state dimensionalities.
        % % Results are saved in mat_results/runXXX/, where XXX is runIdx.
        % for xDim = [2 5 8]
        %     % neuralTraj(runIdx, dat, 'method',  'pca', 'xDim', xDim, 'numFolds', numFolds);
        %     neuralTraj(runIdx, dat, 'method', 'ppca', 'xDim', xDim, 'numFolds', numFolds);
        %     neuralTraj(runIdx, dat, 'method',   'fa', 'xDim', xDim, 'numFolds', numFolds);
        %     neuralTraj(runIdx, dat, 'method', 'gpfa', 'xDim', xDim, 'numFolds', numFolds);
        % end
        % fprintf('\n');
        % % NOTES:
        % % - These function calls are computationally demanding.  Cross-validation
        % %   takes a long time because a separate model has to be fit for each
        % %   state dimensionality and each cross-validation fold.
        % 
        % % Plot prediction error versus state dimensionality.
        % % Results files are loaded from mat_results/runXXX/, where XXX is runIdx.
        % kernSD = 30; % select kernSD for two-stage methods
        % plotPredErrorVsDim(runIdx, kernSD);
        % % NOTES:
        % % - Using this figure, we i) compare the performance (i.e,,
        % %   predictive ability) of different methods for extracting neural
        % %   trajectories, and ii) find the optimal latent dimensionality for
        % %   each method.  The optimal dimensionality is that which gives the
        % %   lowest prediction error.  For the two-stage methods, the latent
        % %   dimensionality and smoothing kernel width must be jointly
        % %   optimized, which requires looking at the next figure.
        % % - In this particular example, the optimal dimensionality is 5. This
        % %   implies that, even though the raw data are evolving in a
        % %   53-dimensional space (i.e., there are 53 units), the system
        % %   appears to be using only 5 degrees of freedom due to firing rate
        % %   correlations across the neural population.
        % % - Analogous to Figure 5A in Yu et al., J Neurophysiol, 2009.
        % 
        % % Plot prediction error versus kernelSD.
        % % Results files are loaded from mat_results/runXXX/, where XXX is runIdx.
        % xDim = 5; % select state dimensionality
        % plotPredErrorVsKernSD(runIdx, xDim);
        % % NOTES:
        % % - This figure is used to find the optimal smoothing kernel for the
        % %   two-stage methods.  The same smoothing kernel is used for all units.
        % % - In this particular example, the optimal standard deviation of a
        % %   Gaussian smoothing kernel with FA is 30 ms.
        % % - Analogous to Figures 5B and 5C in Yu et al., J Neurophysiol, 2009.

    end

end