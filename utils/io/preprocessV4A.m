function data = preprocessV4A(data, rootfolder)
%PREPROCESSV4A read the task metadata (targets, trial protocols, analog
% ranges) from the NEV file of the first sub-session, using the historical
% pipeline by Fred (readNEV).
%
% data = preprocessV4A(data, rootfolder)
% - rootfolder : folder holding one subfolder per recording session
%                (cfg.rawdir_v4a)
% ADDS data.header (see readNEV)

    session = [data.fname '-001'];
    array = 'm';
    data = readNEV(rootfolder, session, array, data);

end
