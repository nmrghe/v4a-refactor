% Process data to include all relevant neural information

% Clear workspace
ccc;

% Load session of interest
% session = 'j210702-land';
% session = 'y180911-land';
% session = 'y180410-codraw';
session = 'j210805-codraw';

load(['../data/' session '/' session '_behavior.mat'])

% Use the same window for slicing behavioral and neural data with GPFA
% Start the GPFA window at the start of the neural window
GPFA_win(1) = data.win(1); 
% Since stop time is variable across trials, take the maximum to be safe
start_times = data.event_times(find_event_index_success(data.event_dict.(data.start_label), data.event_codes, data.event_dict));
stop_times = data.event_times(find_event_index_success(data.event_dict.(data.stop_label), data.event_codes, data.event_dict));
max_t = max(stop_times-start_times);
GPFA_win(2) = data.win(2) + ceil(max_t*10)/10; % round to the next decimal

% Define a unique ID (= session date) for saving GPFA results 
runIdx = str2double(session(2:7));