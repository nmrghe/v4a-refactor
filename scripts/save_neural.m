% Process data to include all relevant neural information including GPFA

% Clear workspace
ccc;

% Load session of interest
% session = 'j210702-land';
% session = 'y180911-land';
% session = 'y180410-codraw';
session = 'j210805-codraw';

load(['../data/' session '/' session '_behavior.mat'])

% Format the spiking data to be compatible with GPFA pipeline
data = formatSpikeGPFA(data);

% Run GPFA to extract low-d neural factors per trial
data = runGPFA(data);

% Now keep only the parts that are of interest (eg exclude spike times)
fields2rmv = {'counts_struc'}; % 'count_bins', 'counts', 
data = rmfield(data, fields2rmv);

save(['../data/' session '/' session '_gpfa'], 'data')