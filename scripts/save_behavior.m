%% SAVE_BEHAVIOR - pipeline step 2: task and behavioral data
%
% For every session, loads data/<session>/<session>.mat (output of
% save_data) and adds the task structure, the trial-aligned hand and eye
% signals, reaction times and saccades. Saves data/<session>/<session>_behavior.mat.
%
% Trials are cut from the offset of target 1 (-200 ms) to the reward (+200 ms).
% See README (DATA STRUCT) for the fields that are added.

ccc;
cfg = v4a_config();

%% Parameters
sessions = cfg.sessions;   % default list, see utils/v4a_config.m
win = [-0.2, 0.2];         % s, added before the start / after the stop event

%% Process every session
for iSession = 1:length(sessions)
    session = sessions{iSession};
    data = loadSession(session, 'raw');
    data.monkey = session(1);
    data.task = session(9:end);

    % Task metadata (targets, trial protocols, ranges) using Fred's pipeline
    % TBC: add this part to the post-KS pipeline
    data = preprocessV4A(data, cfg.rawdir_v4a);

    % Color maps used by all figures: one color per condition / per angle
    data.cmap = brewermap(12, 'Paired');
    data.cmap2 = phasemap(360);

    % Task structure
    data = getReachSequence(data);
    data = getTaskInfo(data);

    % Hand and eye signals, from target 1 offset to reward
    data = getAlignedBehavior(data, data.event_dict.targ1off, data.event_dict.rew, win);

    % Reaction times (+ sanity-check figures) and saccades
    data = getReactionTimes(data);
    plotReactionTimes(data);
    data = getSaccades(data);

    saveSession(data, session, 'behavior')
end

disp('Done.')
