function data = loadSession(session, stage)
%LOADSESSION load the data struct of a session at a given pipeline stage.
%
% data = loadSession(session, stage)
% - session : e.g. 'j210702-land'
% - stage   : 'raw'      -> data/<session>/<session>.mat           (save_data)
%             'behavior' -> data/<session>/<session>_behavior.mat  (save_behavior)
%             'gpfa'     -> data/<session>/<session>_gpfa.mat      (save_neural)
%
% See also saveSession.

    S = load(sessionFile(session, stage));
    data = S.data;

end
