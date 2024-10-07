function data = preprocessV4A( data, rootfolder)
% Use historical pipeline by Fred to extract meaningful info
    
    dataPath = rootfolder;
    session = [data.fname '-001'];
    array = 'm';
    data = readNEV(dataPath, session, array, data);

end

