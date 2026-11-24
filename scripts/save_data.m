function data = save_data(fname, array)
%SAVEDATA saves behavioral, task and neural data in one .mat file
% 
% INPUT: 
% - fname (string) is the data id (i.e., monkeydate-task)
% - array (string): either 'm', 'v' or 'both'
% example: save_data('j210702-land', 'm');
%
% OUTPUT: fname.mat containing the following variables:
% - behav_data [ntime x 16] and behav_times [ntime x 1] corresponding to
% the behavioral data sampled at a 1-ms resolution. The behavioral features
% stored in the columns of behav_data are as follows :
%   * col 1: eyeX
%   * col 2: eyeY
%   * col 3: handX
%   * col 4: handY
%   * col 5: targetX
%   * col 6: targetY
%   * col 7: rawEyeX
%   * col 8: rawEyeY
%   * col 9: pupilSize
%   * col 10-16: miscellaneous
% - event_codes [ntime x 1], event_times [ntime x 1] sampled at 30kHz. The
% meaning of the codes can be found in the library event_dict
% - spike_clust and spike_times (structures .m and .v) contain the clust_id
% and time (sampled at 30kHz) of every spike for m and v arrays separately
% - ch (structure .m and .v: [nClustx3]) contains the mapping between clust_id (starts
% at 0 as it comes from KS2) and channel_id (up to 96 for m, 128 for v
% - temp (structure .m and .v) contains the KS2 template associated with
% each cluster (on the channel that its amplitude was maximum)
% - ch_map [4x32] contains the channel number associated with each visual
% areas (rows represent in the order: v1, v2, dp, 7a)
% - nsession is the number of sessions that were concatenated
% - t_offset is the time offset that was applied to separate the session
% that were concatenated to prevent events/spikes to interact intersessions
    
    % Locate where to access the nev ns2 ns6 files 
    % (root folder changes slightly depending on the task)
    % (all paths are defined in utils/v4a_config.m)
    cfg = v4a_config();
    task = fname(9:end);
    if strcmp(task, 'land') || strcmp(task, 'draw') || strcmp(task, 'codraw')
        datapath = cfg.rawdir_v4a;
    elseif strcmp(task, 'cout')
        datapath = [cfg.rawdir_cout fname '/'];
    else 
        error('Wrong task name.')
    end
    
    % Locate where the data will be saved. This is also where the
    % subfolders of the KS2 outputs and the metadata were placed
    savepath = cfg.ks2dir;
    
    % list all subfolders in root data folder and select those
    % corresponding to the current date
    subfolders = dir(datapath);
    
    event_codes = []; event_times = []; listsession = [];
    behav_data = []; behav_times = [];
    offset_m = []; durSec_m = []; offset_v = []; durSec_v = [];
    t_offset = 10000;
    date = fname(1:7);
    for ifolder = 1:length(subfolders)
        sessiontask = subfolders(ifolder).name(9:end-4);
        if length(subfolders(ifolder).name)>=7 && strcmp(subfolders(ifolder).name(1:7), date) && strcmp(sessiontask, task)% if same date
            session = subfolders(ifolder).name(end-2:end); % e.g. 001
            disp(['Processing session #' session])
            
            % extract NEV (task) data
            [codes, times] = readNEVdata(datapath, [date '-' sessiontask], session);
            event_codes = [event_codes; codes];
            isession = str2double(session(end));
            listsession = [listsession; isession];
            event_times = [event_times; (isession-1)*t_offset + times];
            
            % extract NS2 (behavior) data
            [dat, timeline] = readNS2data(datapath, [date '-' sessiontask], session);
            behav_data = [behav_data; dat];
            behav_times = [behav_times; (isession-1)*t_offset + timeline];
            
            % extract NS6 (spikes) metadata (offset and duration)
            if strcmp(array, 'm') || strcmp(array, 'both')
                [offsetNS6, durSecNS6] = readMETAdata(savepath, [date '-' task], session, 'm');
                offset_m = [offset_m offsetNS6];
                durSec_m = [durSec_m durSecNS6];
            end
            if strcmp(array, 'v') || strcmp(array, 'both')
                [offsetNS6, durSecNS6] = readMETAdata(savepath, [date '-' task], session, 'v');
                offset_v = [offset_v offsetNS6];
                durSec_v = [durSec_v durSecNS6];
            end
        end  
    end
    nsession = max(listsession);% save number of sessions for this file
    
    event_dict = define_event_dict(); % save library of event codes
    params = get_task_params(event_codes, event_dict); % save params of the task
    
    monkey = fname(1);
    ch_map = define_ch_map(monkey); % for visual arrays
    
    if strcmp(array, 'm') || strcmp(array, 'both')
        [st_m, cl_m] = readKSdata(savepath, fname, 'm', offset_m, durSec_m, t_offset);
        [temp_m, ch_m] = extracttemplateinfo( savepath, fname, 'm', ch_map);
        spike_times.m = st_m; 
        spike_clust.m = cl_m;
        ch.m = ch_m;
        temp.m = temp_m;
    end
    if strcmp(array, 'v') || strcmp(array, 'both')
        [st_v, cl_v] = readKSdata(savepath, fname, 'v', offset_v, durSec_v, t_offset);
        [temp_v, ch_v] = extracttemplateinfo( savepath, fname, 'v', ch_map);
        spike_times.v = st_v;
        spike_clust.v = cl_v;
        ch.v = ch_v;
        temp.v = temp_v;
    end
    
    data.fname = fname;
    data.event_codes = event_codes;
    data.event_times = event_times;
    data.nsession = nsession;
    data.behav_data = behav_data;
    data.behav_times = behav_times;
    data.t_offset = t_offset;
    data.event_dict = event_dict;
    data.spike_times = spike_times;
    data.spike_clust = spike_clust;
    data.ch = ch;
    data.temp = temp;
    data.ch_map = ch_map;
    data.params = params;
    data.datapath = savepath;
    
    save([savepath fname '/' fname '.mat'], 'data')
       
%     save([savepath fname '/' fname '.mat'], 'event_codes', 'event_times', ...
%         'nsession', 'behav_data', 'behav_times', 't_offset', 'event_dict', ...
%          'spike_times', 'spike_clust', 'ch', 'temp', 'ch_map', 'params');

end

function [codes, times] = readNEVdata(datapath, fname, session)
% Event codes and times (s) of one sub-session from the NEV files of the
% motor (m) and visual (v) systems, checking that they agree
    
    array = 'm';
    nev_m = openNEV([datapath fname '-' session '/' fname '-' array '-' session '.nev'], 'read', 'nosave', 'nomat');
    fs = double(nev_m.MetaTags.SampleRes);
    codes_m = nev_m.Data.SerialDigitalIO.UnparsedData; 
    times_m = double(nev_m.Data.SerialDigitalIO.TimeStamp')/fs; % in sec
    
    array = 'v';
    nev_v = openNEV([datapath fname '-' session '/' fname '-' array '-' session '.nev'], 'read', 'nosave', 'nomat');
    codes_v = nev_v.Data.SerialDigitalIO.UnparsedData; 
    times_v = double(nev_v.Data.SerialDigitalIO.TimeStamp')/fs; % in sec
    
    if size(codes_m, 1)==size(codes_v, 1)
    
        % Check that the 2 NEV files are identical
        if not(sum(codes_m - codes_v) == 0)
            warning('NEV files are different for motor and visual')
        end
        codes = codes_m;
        times = times_m;

        % We check if the clock was reset (because of synchro between systems)
        % For this we first compute the interval between all the timestamps
        % and we check if one interval is negative
        if not(isempty(find(diff(times) < 0, 1)))
            % There is a reset, discard the session
            error('Session is incorrect. There was a clock reset in the NEV')
        end
        
    else
        % check in which one there is a code repeat
        if nnz(diff(double(codes_m)))==(size(codes_m, 1)-1)
            codes = codes_m;
            times = times_m;
        elseif nnz(diff(double(codes_v)))==(size(codes_v, 1)-1)
            codes = codes_v;
            times = times_v;
        else
            error('There is a code repeat in both m and v.')
        end
            
    end

end

function [data, timeline] = readNS2data(datapath, fname, session)
% Analog behavioral channels (1 kHz, NS2 file) of the last recording
% segment of one sub-session, and their time stamps (s)

    array = 'm';
    ns = openNSx([datapath fname '-' session '/' fname '-' array '-' session '.ns2'], 'read');
    nRec = size(ns.Data, 2);
    disp(['Found ' num2str(nRec) ' segments in this session.'])
    for iRec = 1:nRec
        dur = ns.MetaTags.DataDurationSec(iRec);
        disp(['Segment #' num2str(iRec) ': ' num2str(dur) ' sec'])
    end
    disp(['Took the last segment of duration: ' num2str(dur) ' sec'])
    res = ns.MetaTags.TimeRes;
    fs = ns.MetaTags.SamplingFreq;
    % for the offset, I need to check if the formula is correct. 
    % not entirely clear to me why I need to multiple by 30 since the
    % timestamp should normally be given by the NEV in samples
    % THis current version is the one that works. 
    offset = ns.MetaTags.Timestamp(end);%*res/fs; % in 30th of ms
    data = ns.Data{end}';
    timeline = offset + (0:size(ns.Data{end}, 2)-1)*res/fs; 
    timeline = timeline'/res; % in sec 
end

function [offsetNS6, durSecNS6] = readMETAdata(savepath, fname, session, array)
% Offset and duration of a sub-session in the concatenated NS6 file given
% to Kilosort2 (saved in <session>-<array>-<nnn>_ns6metadata.mat)
    path = [savepath fname '/' fname '-' array '_outputKS2/'];
    load([path '/' fname '-' array '-' session '_ns6metadata.mat'])
    offsetNS6 = offset;
    durSecNS6 = durSec;
end

function [st, cl] = readKSdata(savepath, fname, array, offset, durSec, t_offset)
% Slice spike_times into the original recordings so as to align with the
% rest of the data (ns2 and nev)
%
% INPUT:
% spike_times (in sec)
% spike_cluster
% durSec [1xN] where N is the nb of sessions that were concatenated;
% duration in seconds of each session
% timestamp [1xN] where N is the nb of sessions that were concatenated;
% offset (in samples) associated with each session
%
% OUTPUT:
% sp: cell type of size {1xN} where each cell has two fields sp.clust and
% sp.times realigned to original clock
    
    path = [savepath fname '/' fname '-' array '_outputKS2/'];
    
    fs = 30000; % sample freq in Hz
    spike_times = double(readNPY([path 'spike_times.npy']))/fs; % in sec
    spike_clust = readNPY([path 'spike_clusters.npy']);

    nSession = length(durSec); % number of sessions that were concatenated
    cumDur = cumsum(durSec); % duration starting from session 1
    
    % for session 1, keep the spike_times as is
    sp{1}.times = spike_times(spike_times<=cumDur(1)) + offset(1)/fs;
    sp{1}.clust = spike_clust(spike_times<=cumDur(1));
    
    % for other sessions, offset the times by the duration since start of
    % all sessions
    if nSession > 1
        for iSession = 2:nSession
            id2keep = logical((cumDur(iSession-1)<spike_times).*(spike_times<=cumDur(iSession)));
            sp{iSession}.times = spike_times(id2keep) - cumDur(iSession-1) + offset(iSession)/fs;
            sp{iSession}.clust = spike_clust(id2keep);
        end
    else
        disp('Data is from only one session')
    end   
    
    st = [];
    cl = [];
    for iSession = 1:nSession
        st = [st; sp{iSession}.times+(iSession-1)*t_offset];
        cl = [cl; sp{iSession}.clust];
    end
end

function [ temp, ch ] = extracttemplateinfo( savepath, fname, array, ch_mapping)
%EXTRACTCHANNEL determine the channel and template assoc. with each cluster
%   Detailed explanation goes here
    
    path = [savepath fname '/' fname '-' array '_outputKS2/'];
    templates = readNPY([path 'templates.npy']);
    channel_map = readNPY([path 'channel_map.npy']);
    nClust = size(templates, 1);
    for iClust=1:nClust
        [~, iCh] = max(sum(abs(squeeze(templates(iClust, :, :))), 1));
        temp(iClust, :) = squeeze(templates(iClust, :, iCh));
        ch(iClust, 1) = iClust-1;
        ch(iClust, 2) = channel_map(iCh)+1;
        if array == 'v'
            [ind_array, ~] = find(ch_mapping==ch(iClust, 2));
            ch(iClust, 3) = ind_array;
        elseif array == 'm'
            ch(iClust, 3) = 1;
        else
            error('wrong array')
        end
    end
    
end

function ch_map = define_ch_map(monkey)
% [4 x 32] channel numbers of the visual arrays (rows: V1, V2, DP, 7a)
    
    if strcmp(monkey, 'j') || strcmp(monkey, 'y')
        

        ch_map(1, :) = [ % V1
                122     6   11  25  20  ...
                64  1   9   13  21  27  ...
                61  3   17  19      29  ...
                63  4   15  10  14  31  ...
                    7       12  120 18  ...
                2   5   8   23  16  22  ...
                ];

        ch_map(2, :) = [ % V2
                95  41  43  44  118     ...
                33  45  47  51  56  57  ...
                    34  49  53  55      ...
                35  36      50  54  62  ...
                37  38  48  46  52  60  ...
                39  40  42  116 58  59  ...
                ];

        ch_map(3, :) = [ % DP
                65  77      80  83  90  ...
                67  79  70      86  91  ...
                69  114 72  81  85  92  ...
                71  66  74  82  87  93  ...
                73  68  76  84  88  94  ...
                75      78      89  96  ...
                ];
            
        ch_map(4, :) = [ % 7a
                24  32  101 106 111 119 ...
                126 97  102 107     121 ...
                26  99      108 113 123 ...
                124 98  103     112 125 ...
                28  100 104 109 115 127 ...
                30      105 110 117 128 ...
                ]; 
    end
    
end

function ch_labels = label_ch_arrays(ch, chmap)  
% Array (1-4) of every channel in ch, from the channel map chmap
    varrays = {'V1','V2','DP','7A'};
    nclust = size(ch.v, 1);
    for icl = 1:nclust
        [ind_array, ~] = find(chmap==ch.v(ch.v(:, 1)==icl-1, 2));
        ch_labels.v{icl, 1} = varrays{ind_array};
    end
        
    nclust = size(ch.m, 1);
    for icl = 1:nclust
        ch_labels.m{icl, 1} = 'M';
    end
end

function event_dict = define_event_dict()
% Names and codes of the task events
    
    event_dict.targ1on              = 20011;
    event_dict.targ1off             = 20010;
    event_dict.targ1reached         = 20012;
    event_dict.targ2on              = 20021;
    event_dict.targ2off             = 20020;
    event_dict.targ2reached         = 20022;
    event_dict.targ3on              = 20031;
    event_dict.targ3off             = 20030;
    event_dict.targ3reached         = 20032;
    event_dict.targ4on              = 20041;
    event_dict.targ4off             = 20040;
    event_dict.targ4reached         = 20042;
    event_dict.targ5on              = 20051;
    event_dict.targ5off             = 20050;
    event_dict.targ5reached         = 20052;
    event_dict.targ6on              = 20061;
    event_dict.targ6off             = 20060;
    event_dict.targ6reached         = 20062;
    event_dict.targ7on              = 20071;
    event_dict.targ7off             = 20070;
    event_dict.targ7reached         = 20072;
    event_dict.preTP                = 11041;
    event_dict.rew                  = 40001;
    event_dict.preLandTimeCenter    = 7051;
    event_dict.preLandTimePeriph    = 7041;
    event_dict.preRewDur            = 7021;
    event_dict.preMaxReachTime      = 7011;
    event_dict.trialStart           = 65101;
    event_dict.trialEnd             = 65100;

end

function params = get_task_params(event_codes, event_dict)
% Task parameters sent as event codes after their 'pre' code (landing
% times, reward duration, max reach time)

    params.landTimeCenter = double(event_codes(findEventIndex(event_dict.preLandTimeCenter, event_codes)+1));
    params.landTimePeriph = double(event_codes(findEventIndex(event_dict.preLandTimePeriph, event_codes)+1));
    params.rewDur = double(event_codes(findEventIndex(event_dict.preRewDur, event_codes)+1));
    params.maxReachTime = double(event_codes(findEventIndex(event_dict.preMaxReachTime, event_codes)+1));
    
end