function data = runGPFA( data ) 
% Run Gaussian Process Factor Analysis on the neural data

% A few comments about GPFA 
% first need to format the spiking data properly (see formatSpike below)
% one thing to note also is that GPFA removes neurons that have no spikes
% which explains why the size of C matrix does not necessarily match the
% number of neurons (since it has removed the ones with no spikes). Also be
% careful because GPFA sort the trials in a random order so need to keep
% track of trial ID for correspondance

% Define the time window in which to perform GPFA

% By default, start the window around central target off
win(1) = -0.2; % relative to targ1off (in s)
% By default, stop the window around the time of reward 
% Since reward time is variable across trials, take the maximum to be safe
start_times = data.event_times(find_event_index_success(data.event_dict.targ1off, data.event_codes, data.event_dict));
stop_times = data.event_times(find_event_index_success(data.event_dict.rew, data.event_codes, data.event_dict));
max_rew_t = max(stop_times-start_times);
win(2) = ceil(max_rew_t*10)/10; % round to the next decimal

runIdx = str2double(session(2:7));