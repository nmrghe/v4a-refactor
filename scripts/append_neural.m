% Clear workspace
ccc;
cfg = v4a_config();

% Load session of interest
sessions = cfg.sessions; % default list, see utils/v4a_config.m

nSession = length(sessions);
for iSession = 1:nSession

    disp(['Saving session #' num2str(iSession)])
    
    session = sessions{iSession};
    load([cfg.datadir session '/' session '_gpfa.mat'])

    data = getPrepSubspace(data); 
    data = getStateAlignedPerTarg(data, 'alignedTarg', [-0.2 0.8]);
    data = getStateAlignedPerTarg(data, 'alignedMove', [-0.5 0.5]);
    save([cfg.datadir session '/' session '_gpfa'], 'data')

end

disp('Done.')