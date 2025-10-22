% Process data to include all relevant neural information including GPFA

% Clear workspace
ccc;

% Load session of interest
sessions = ...
    {...
    'j210702-land'
    'y180911-land'
    'y180410-codraw'
    'j210805-codraw'
    };

nSession = length(sessions);
for iSession = 1:nSession

    disp(['Saving session #' num2str(iSession)])
    
    session = sessions{iSession};
    load(['../data/' session '/' session '_behavior.mat'])

    % Define the number of bootstraps
    data.nBootstrap = 100;
    
    % Format the spiking data to be compatible with GPFA pipeline
    data = formatSpikeGPFA(data);
    
    % Run GPFA to extract low-d neural factors per trial
    data = runGPFA(data);
    
    % Now keep only the parts that are of interest (eg exclude spike times)
    fields2rmv = {'counts_struc'}; % 'count_bins', 'counts', 
    data = rmfield(data, fields2rmv);
    
    % Define the prep subspace at movement onset and project the data onto it
    data = getPrepSubspace(data); 
    
    % Compute the neural and behavioral states aligned to each target onset
    data = getStateAlignedPerTarg(data, 'alignedTarg', [-0.2 0.8]);

    % Compute the neural and behavioral states aligned to each target onset
    data = getStateAlignedPerTarg(data, 'alignedMove', [-0.5 0.5]);
    
    % Identify time points where the neural trajectory makes sharp turns
    data = getNeuralTurns(data);
    
    % Compute the initial conditions defined by the main neural turn 
    data = getInitialConditions(data);
    
    % Define the IC manifold 
    data = getManifold(data);

    % Project neural state onto manifold to infer instant. neural direction
    data = getNeuralDirection(data);
    
    % Compute rasters and PSTHs aligned to each target onset 
    data = getRasterPSTH_perTarg(data, 'alignedTarg', [-0.2 0.8]);

    % Compute rasters and PSTHs aligned to each movement onset 
    data = getRasterPSTH_perTarg(data, 'alignedMove', [-0.5 0.5]);

    % Compute factors aligned to each target onset 
    data = getFactors_perTarg(data, 'alignedTarg', [-0.2 0.8]);

    % Compute factors aligned to each movement onset 
    data = getFactors_perTarg(data, 'alignedMove', [-0.3 0.7]);

    % Compute the participation ratio of dynamics aligned to Targ onset
    data = getParticipationRatio(data, 'alignedTarg');

    % Compute the participation ratio of dynamics aligned to Move onset
    data = getParticipationRatio(data, 'alignedMove');

    % Compute the optimal time lag between neural and hand direction
    data = getOTL(data);
    
    save(['../data/' session '/' session '_gpfa'], 'data')

end

disp('Done.')