%% SAVE_RT - re-run saccade detection on an existing behavior file
%
% Loads data/<session>/<session>_behavior.mat, re-detects the saccades
% (getSaccades) and saves the file back: a quick update without re-running
% the whole save_behavior.

ccc;
cfg = v4a_config();

%% Parameters
session = 'j210805-codraw'; % 'j210702-land', 'y180911-land', 'y180410-codraw', 'j210805-codraw'

%% Update
data = loadSession(session, 'behavior');
data = getSaccades(data);
saveSession(data, session, 'behavior')
