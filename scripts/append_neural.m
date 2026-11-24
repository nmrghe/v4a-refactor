%% APPEND_NEURAL - recompute part of the neural pipeline on existing files
%
% Loads data/<session>/<session>_gpfa.mat, recomputes the prep subspace
% and the states aligned per target (same parameters as save_neural), and
% saves the file back. Use it after changing these functions, instead of
% re-running the whole (slow) save_neural.

ccc;
cfg = v4a_config();

%% Parameters
sessions = cfg.sessions;   % default list, see utils/v4a_config.m

%% Process every session
for iSession = 1:length(sessions)
    disp(['Saving session #' num2str(iSession)])
    session = sessions{iSession};
    data = loadSession(session, 'gpfa');

    data = getPrepSubspace(data);
    data = getStateAlignedPerTarg(data, 'alignedTarg', [-0.2 0.8]);
    data = getStateAlignedPerTarg(data, 'alignedMove', [-0.5 0.5]);

    saveSession(data, session, 'gpfa')
end

disp('Done.')
