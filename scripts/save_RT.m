% Re-run saccade detection on an existing <session>_behavior.mat file and
% save it back (quick update without re-running the whole save_behavior)

% Clear workspace
ccc;
cfg = v4a_config();

% Load session of interest
% session = 'j210702-land';
% session = 'y180911-land';
% session = 'y180410-codraw';
session = 'j210805-codraw';

load([cfg.datadir session '/' session '_behavior.mat'])

% Detect saccades on every trial
data = getSaccades(data);

save([cfg.datadir session '/' session '_behavior'], 'data')