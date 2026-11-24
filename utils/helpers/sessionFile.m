function f = sessionFile(session, stage)
%SESSIONFILE path of the .mat file of a session at a pipeline stage
% ('raw', 'behavior' or 'gpfa'), see loadSession.

    cfg = v4a_config();
    switch stage
        case 'raw',      suffix = '';
        case 'behavior', suffix = '_behavior';
        case 'gpfa',     suffix = '_gpfa';
        otherwise, error('Unknown stage ''%s''.', stage)
    end
    f = [cfg.datadir session '/' session suffix '.mat'];

end
