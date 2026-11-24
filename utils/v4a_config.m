function cfg = v4a_config()
%V4A_CONFIG central place for paths and default settings of the project.
%
% Every script calls cfg = v4a_config() instead of hard-coding paths, so
% moving the data (or running on another machine) only requires editing
% this file.
%
% OUTPUT: cfg struct with fields
% - root        : [str] root folder of the repository
% - datadir     : [str] processed data, one subfolder per session (data/<session>/)
% - figdir      : [str] figures, one subfolder per session (figs/<session>/)
% - rawdir_v4a  : [str] raw Blackrock files (nev/ns2/ns6) for land/draw/codraw tasks
% - rawdir_cout : [str] raw Blackrock files for the center-out task
% - ks2dir      : [str] folder holding the Kilosort2 outputs and metadata,
%                 which is also where save_data writes the <session>.mat files
% - sessions    : {nSession x 1} default list of sessions processed/analysed
%
% All folder paths end with a file separator so they can be concatenated
% directly, e.g. [cfg.datadir session '/' session '_gpfa.mat'].

    cfg.root = [fileparts(fileparts(mfilename('fullpath'))) filesep];

    % Processed data and figures (inside the repository, not synced on git)
    cfg.datadir = [cfg.root 'data' filesep];
    cfg.figdir  = [cfg.root 'figs' filesep];

    % Raw data on the lab server
    cfg.rawdir_v4a  = '/Volumes/work/comco/congloue/data/Vision4Action/DataV4A/';
    cfg.rawdir_cout = '/Volumes/work/comco/congloue/data/DataCenterOut/';
    cfg.ks2dir      = '/Volumes/work/comco/meirhaeghe.n/v4a/data/';

    % Default sessions (monkey initial + date + task)
    cfg.sessions = ...
        {...
        'j210702-land'
        'y180911-land'
        'y180410-codraw'
        'j210805-codraw'
        };

end
