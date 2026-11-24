%% SAVE_NEURAL - pipeline step 3: neural data (GPFA and derived quantities)
%
% For every session, loads data/<session>/<session>_behavior.mat (output
% of save_behavior), extracts single-trial GPFA factors and all neural
% quantities used by the analyses, and saves data/<session>/<session>_gpfa.mat.
% See README (DATA STRUCT) for the fields that are added.

ccc;
cfg = v4a_config();

%% Parameters
sessions = cfg.sessions;   % default list, see utils/v4a_config.m
nBootstrap = 100;          % # bootstrap resamples for all confidence intervals
win_targ = [-0.2 0.8];     % s, window around target onset
win_move = [-0.5 0.5];     % s, window around movement onset
win_move_factors = [-0.3 0.7]; % s, window around movement onset for the factors

%% Process every session
for iSession = 1:length(sessions)
    disp(['Saving session #' num2str(iSession)])
    session = sessions{iSession};
    data = loadSession(session, 'behavior');
    data.nBootstrap = nBootstrap;

    % GPFA: single-trial low-d factors
    data = formatSpikeGPFA(data);
    data = runGPFA(data);
    data = rmfield(data, {'counts_struc'}); % GPFA input, no longer needed

    % Prep subspace (PCs at movement onset) and states aligned per target
    data = getPrepSubspace(data);
    data = getStateAlignedPerTarg(data, 'alignedTarg', win_targ);
    data = getStateAlignedPerTarg(data, 'alignedMove', win_move);

    % Neural turns -> initial conditions -> IC manifold -> neural direction
    data = getNeuralTurns(data);
    data = getInitialConditions(data);
    data = getManifold(data);
    data = getNeuralDirection(data);

    % Rasters / PSTHs and factors aligned to target and movement onsets
    data = getRasterPSTH_perTarg(data, 'alignedTarg', win_targ);
    data = getRasterPSTH_perTarg(data, 'alignedMove', win_move);
    data = getFactors_perTarg(data, 'alignedTarg', win_targ);
    data = getFactors_perTarg(data, 'alignedMove', win_move_factors);

    % Dimensionality and optimal lag between neural and hand directions
    data = getParticipationRatio(data, 'alignedTarg');
    data = getParticipationRatio(data, 'alignedMove');
    data = getOTL(data);

    saveSession(data, session, 'gpfa')
end

disp('Done.')
