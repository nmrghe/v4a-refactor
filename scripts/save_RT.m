% Process data to include all relevant task information, not including RT
% or any neural data

% Clear workspace
ccc;

% Load session of interest
% session = 'j210702-land';
% session = 'y180911-land';
% session = 'y180410-codraw';
session = 'j210805-codraw';

load(['../data/' session '/' session '_behavior.mat'])

% Detect saccades on every trial
data = getSaccades(data);

save(['../data/' session '/' session '_behavior'], 'data')