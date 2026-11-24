function saveSession(data, session, stage)
%SAVESESSION save the data struct of a session at a given pipeline stage
% (see loadSession for the stages and file names).

    save(sessionFile(session, stage), 'data')

end
