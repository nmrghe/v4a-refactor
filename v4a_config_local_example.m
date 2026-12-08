% V4A_CONFIG_LOCAL_EXAMPLE - template for machine-specific settings.
%
% Copy this file to v4a_config_local.m (same folder, the repository root)
% and edit the copy. v4a_config_local.m is ignored by git: code updates
% never overwrite it, and your paths are never shared.
% It is run by utils/v4a_config.m, after the defaults are set: assign only
% the fields of cfg you want to change. Folder paths must end with '/'.

% Processed data and figures (default: data/ and figs/ inside the repository)
% cfg.datadir = '/Users/<you>/v4a_data/';
% cfg.figdir  = '/Users/<you>/v4a_figs/';

% Raw data / Kilosort outputs (only needed for save_data and save_behavior)
% cfg.rawdir_v4a = '/Volumes/work/comco/congloue/data/Vision4Action/DataV4A/';
% cfg.ks2dir     = '/Volumes/work/comco/meirhaeghe.n/v4a/data/';

% Sessions processed by default
% cfg.sessions = {'j210702-land'; 'y180911-land'};
