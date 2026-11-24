% Find when the decoded neural angle along the manifold matched the actual
% hand direction at every time point of every trial

% Clear workspace
ccc;
cfg = v4a_config();

% Load session of interest
session = 'j210805-codraw'; 
% session = 'y180410-codraw';
% session = 'j210702-land';
% session = 'y180911-land';

load([cfg.datadir session '/' session '_gpfa.mat'])

data.savefig = 0;

for iTrial = 1:data.nTrial

  % TBD
    
end