% Process data to include all relevant behavioral information (no neural)

% Clear workspace
ccc;

% Load session of interest
% session = 'j210702-land';
% session = 'y180911-land';
% session = 'y180410-codraw';
session = 'j210805-codraw';

load(['../data/' session '/' session '.mat'])

% Identify the monkey and task name
data.monkey = session(1);
data.task = session(9:end);

% Get the info about target location etc. using Fred's pipeline
% TBC: add this part to post-KS pipeline
rootfolder = '/Volumes/work/comco/congloue/data/Vision4Action/DataV4A/';
data = preprocessV4A(data, rootfolder);

% Define useful color maps
data.cmap = brewermap(12, 'Paired');
data.cmap2 = phasemap(360);

% Extract task and trial info
data = getReachSequence(data);
data = getTaskInfo(data);

% Extract hand and eye information for all trials

start_code = data.event_dict.targ1off; % targ1offset
stop_code = data.event_dict.rew; % reward
% switch session(9:end)
%     case 'land'
%         stop_code = data.event_dict.rew; % reward  trialEnd; % end of trial
%     case 'draw'
%         stop_code = data.event_dict.rew; % reward
%     case 'codraw'
%         stop_code = data.event_dict.rew; % reward
% end
win = [-0.2, 0.2];
data = getAlignedBehavior(data, start_code, stop_code, win);

% Compute reaction times
data = getReactionTimes(data);

% Detect saccades on every trial
data = getSaccades(data);

save(['../data/' session '/' session '_behavior'], 'data')
