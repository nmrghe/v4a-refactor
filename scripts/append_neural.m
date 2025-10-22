% Clear workspace
ccc;

% Load session of interest
sessions = ...
    {...
    'j210702-land'
    'y180911-land'
    'y180410-codraw'
    'j210805-codraw'
    };

nSession = length(sessions);
for iSession = 1:nSession

    disp(['Saving session #' num2str(iSession)])
    
    session = sessions{iSession};
    load(['../data/' session '/' session '_gpfa.mat'])

    data = getPrepSubspace(data); 
    data = getStateAlignedPerTarg(data, 'alignedTarg', [-0.2 0.8]);
    data = getStateAlignedPerTarg(data, 'alignedMove', [-0.5 0.5]);
    save(['../data/' session '/' session '_gpfa'], 'data')

end

disp('Done.')