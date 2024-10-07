function data = readNEV(dataPath, session, array, data)
%
% read_nev.m
% FVB, feb 2020
% Extract the events from Blackrock's NEV file and organize them in a
% structure where they're organized by trial. This function also extract
% the metadata of the experiment and store them in the structure header.
%
% Dependacies :
% codeLib.mat
% NPMK library from blackrock (openNEV.mat)


%**************************************************************************
%**************************************************************************
%              EVENT DECODING
%**************************************************************************
%**************************************************************************
if ispc
    useSlash = '\';
else
    useSlash = '/';
end

% Load the NEV file containing events
% NEV_motor = openNEV([dataPath session useSlash session(1:13) 'm' session(end-3:end) '.nev'],'nosave');
% NEV_visual = openNEV([dataPath session useSlash session(1:13) 'v' session(end-3:end) '.nev'],'nosave');
NEV_motor = openNEV([dataPath session useSlash session(1:end-3) 'm' session(end-3:end) '.nev'],'nosave');
NEV_visual = openNEV([dataPath session useSlash session(1:end-3) 'v' session(end-3:end) '.nev'],'nosave');

% Get all the events from the returned structure
events = double(NEV_motor.Data.SerialDigitalIO.UnparsedData);
visualEvents = double(NEV_visual.Data.SerialDigitalIO.UnparsedData);

% % Uncomment if want to check 
% % Check that the 2 files are identical for behavior
% if not(sum(events - visualEvents) == 0)
%     warning('NEV files are different for motor and visual')
% end

if strcmpi(array, 'm')
    clear visualEvents
    clear NEV_visual
    timestamps = NEV_motor.Data.SerialDigitalIO.TimeStamp';
    clear NEV_motor
elseif strcmpi(array, 'v')
    clear motorEvents
    clear NEV_motor
    timestamps = NEV_visual.Data.SerialDigitalIO.TimeStamp';
    events = visualEvents;
    clear NEV_visual
else
    error('Wrong array')
end


% We check if the clock was reset (because of synchro between systems)
% For this we first compute the interval between all the timestamps
timeIntervals = diff(timestamps);
% and we check if one interval is negative
if not(isempty(find(timeIntervals < 0, 1)))
    % There is a reset, discard the session
    error('Session is incorrect. Reset during the events')
end

events(:,2) = timestamps;
% Load the event code library that contains codes and their corresponding
% labels.
codeLib = load('codeLib.mat');
eventLabels = cell(size(events,1),1);
for i=1:1:size(events,1)    
    eventIndex = find([codeLib.codeLib{:,1}] == events(i,1));
    eventLabels{i,1} = codeLib.codeLib(eventIndex,2);
end

clear motorTimestamps timeIntervals
%**************************************************************************
% Get Target Table
%**************************************************************************
startTargetTable = codeLib.codeLib{strcmp('Target_Table_START', codeLib.codeLib(:,2)), 1};
stopTargetTable = codeLib.codeLib{strcmp('Target_Table_END', codeLib.codeLib(:,2)), 1};
targetTableTMP = events(find(events == startTargetTable)+1:find(events == stopTargetTable)-1);
targetTableCode = reshape(targetTableTMP, 3, size(targetTableTMP',1)/3)';

% Define target number XX from code (that must be of the form 1XX0 )
targetNumber = ((targetTableCode(end,2) - 1000) / 10);
linesPerTarget = size(targetTableCode,1) / targetNumber;

target = nan(targetNumber,linesPerTarget);
for i=1:1:targetNumber
    target(i,:) = targetTableCode((i-1)*linesPerTarget+1:i*linesPerTarget,2);
end
target(:,1)=[];
target(:,end)=[];
% Conversion from bits to cm of target coordinates
target(:,2) = (target(:,2)-2^15)/1000;
target(:,3) = (target(:,3)-2^15)/1000;
% Conversion from bits to cm of target radius
target(:,4) = target(:,4)/1000;
target(:,5) = target(:,5)/1000;

for i=1:1:targetNumber
    data.header.target(i).targetNumber = i;
    data.header.target(i).x = target(i,2);
    data.header.target(i).y = target(i,3);
    data.header.target(i).visualRadius = target(i,4);
    data.header.target(i).logicalRadius = target(i,5);
end

% In order to have a logical and constant numerotation of the targets I
% define a standard with target 2 being the rightmost and targets 3 to 7
% being the others numbered counter clockwise. Target 1 is the center
% target.

% To check the center, I compute the mean value of all target X and Y
% coordinates and assume that the center target is the one that is the
% closest to the mean.
meanPosX = mean([data.header.target(:).x]);
meanPosY = mean([data.header.target(:).y]);
[~, centerTargetIdx] = min(abs(([data.header.target(:).x]-meanPosX) + ([data.header.target(:).y]-meanPosY)));%(([data.header.target(:).x]-meanPosX) + ([data.header.target(:).y]-meanPosY)) == (min(abs(([data.header.target(:).x]-meanPosX) + ([data.header.target(:).y]-meanPosY))));
data.header.target(centerTargetIdx).targetOrder = 1;

% Get the most righty target. Simply the one that has the largest or the
% most positive X coordinate
rightmostTargetIdx = [data.header.target(:).x] == max([data.header.target(:).x]);
data.header.target(rightmostTargetIdx).targetOrder = 2;

% Up right target has one of the largests Y and among these, has the
% largest X. The other one is the upper left target
tmpTargetTable = struct2table(data.header.target);
getupperTable = sortrows(tmpTargetTable,{'y';'x'},'descend');
data.header.target(getupperTable{1,'targetNumber'}).targetOrder = 3;
data.header.target(getupperTable{2,'targetNumber'}).targetOrder = 4;

% Get the most lefty target. Simply the one that has the smallest or the
% most negative X coordinate
leftmostTargetIdx = [data.header.target(:).x] == min([data.header.target(:).x]);
data.header.target(leftmostTargetIdx).targetOrder = 5;

% Low left target has one of the smallests Y and among these, has the
% smallest X. The other one is the lower right target
getlowerTable = sortrows(tmpTargetTable,{'y';'x'},'ascend');
data.header.target(getlowerTable{1,'targetNumber'}).targetOrder = 6;
data.header.target(getlowerTable{2,'targetNumber'}).targetOrder = 7;

clear targetTableTMP targetTableCode targetNumber linesPerTarget target startTargetTable stopTargetTable
%**************************************************************************
% Get Trial Protocol (TP) table
%**************************************************************************
startTPTable = codeLib.codeLib{strcmp('TP_Table_START', codeLib.codeLib(:,2)), 1};
stopTPTable = codeLib.codeLib{strcmp('TP_Table_END', codeLib.codeLib(:,2)), 1};
tpTableTMP = events(find(events == startTPTable)+1:find(events == stopTPTable)-1);
tpTableCode = reshape(tpTableTMP, 3, size(tpTableTMP',1)/3)';
% Define tp number XX from code (that must be of the form 6XX0 )
tpNumber = ((tpTableCode(end,2) - 5000) / 10);
linesPerTP = size(tpTableCode,1) / tpNumber;
tp = nan(tpNumber,linesPerTP);
for i=1:1:tpNumber
    tp(i,:) = tpTableCode((i-1)*linesPerTP+1:i*linesPerTP,2);
end
% remove the first and last column which contain separator codes
tp(:,1)=[];
tp(:,end)=[];
% remove empty TP
for i=size(tp,1):-1:1
    if sum(tp(i,:)) == 0
        tp(i,:) = [];
    end
end
for i=1:1:size(tp,1)
    data.header.trialProtocols(i).targetList = tp(i,1:end-1);
end

clear tpTableTMP startTPTable stopTPTable tp tpNumber tpTableCode linesPerTP
%**************************************************************************
% Get Task Wide Parameters table
%**************************************************************************
% twpTableTMP = motorEvents(find(motorEvents == 65241)+1:find(motorEvents == 65240)-1);
% 
% clear twpTableTMP
%**************************************************************************
% Get range table
%**************************************************************************
rangeTableTMP = events(find(events == 65251)+1:find(events == 65250)-1);
rangeTableCode = reshape(rangeTableTMP, 3, size(rangeTableTMP',1)/3)';
rangeTableCode(:,2) = rangeTableCode(:,2) - 2^15;

% From the range table I extract the different min and max values in cm
% used for the conversion in volts at the kinarm output.
data.header.range.eyeXmax = rangeTableCode(1,2);
data.header.range.eyeXmin = rangeTableCode(2,2);
data.header.range.eyeYmax = rangeTableCode(3,2);
data.header.range.eyeYmin = rangeTableCode(4,2);
data.header.range.handXmax = rangeTableCode(5,2);
data.header.range.handXmin = rangeTableCode(6,2);
data.header.range.handYmax = rangeTableCode(7,2);
data.header.range.handYmin = rangeTableCode(8,2);
data.header.range.targetXmax = rangeTableCode(9,2);
data.header.range.targetXmin = rangeTableCode(10,2);
data.header.range.targetYmax = rangeTableCode(11,2);
data.header.range.targetYmin = rangeTableCode(12,2);
data.header.range.elbowXmax = rangeTableCode(13,2);
data.header.range.elbowXmin = rangeTableCode(14,2);
data.header.range.elbowYmax = rangeTableCode(15,2);
data.header.range.elbowYmin = rangeTableCode(16,2);
data.header.range.L1anglemax = rangeTableCode(17,2);
data.header.range.L1anglemin = rangeTableCode(18,2);
data.header.range.L2anglemax = rangeTableCode(19,2);
data.header.range.L2anglemin = rangeTableCode(20,2);

clear rangeTableTMP rangeTableCode

% %**************************************************************************
% % Get trial times
% %**************************************************************************
% % Look for the event code that corresponds to the start of the trials
% startIndex = find(events(:,1) == 65101);
% trialStartTMP = events(startIndex,2);
% % Look for the event code that corresponds to the end of the trials
% endIndex = find(events(:,1) == 65100);
% trialEnd = events(endIndex,2);
% 
% % Take the N firsts trial start code that correspond to the trial end to
% % make sure we don't have an incomplete trial
% trialStart = trialStartTMP(1:size(trialEnd,1));
% 
% % Compute the trial duration
% trialDuration = trialEnd - trialStart;
% 
% % For each trial
% for i = 1:1:size(trialStart,1)
%     % We store in the structure the timestamp of the start of the trial
%     data.trials(i).events.experiment.startTime = trialStart(i);
%     % The timestamp of the end of the trial
%     data.trials(i).events.experiment.endTime = trialEnd(i);
%     % The trial duration
%     data.trials(i).events.experiment.trialDuration = trialDuration(i);
%     % The trial number
%     data.trials(i).events.experiment.trialNumber = i;
%     % A structure with all the event codes
%     % Labels
%     data.trials(i).events.experiment.eventCodes.values = events(startIndex(i):endIndex(i),1);
%     data.trials(i).events.experiment.eventCodes.labels = eventLabels(startIndex(i):endIndex(i),1);
% 
%     % I also save in the events the timestamps of the events expressed in
%     % different timelines:
%     %   Timestamps in 30th of a ms from the beguining of the experiment
%     data.trials(i).events.experiment.eventCodes.experimentTimeStamps = events(startIndex(i):endIndex(i),2);
%     %   Timestamps in 30th of a ms from the beguining of the trial
%     data.trials(i).events.experiment.eventCodes.trialTimeStamps = events(startIndex(i):endIndex(i),2) - data.trials(i).events.experiment.startTime;    
% end
% 
% % Extract the number of unsuccessful attempts before the sequence is good
% centralTargetOnCode = codeLib.codeLib{strcmp('Target_1_ON', codeLib.codeLib(:,2)), 1};
% % for each trial
% for i = 1:1:size(data.trials,2)
%     % Count how many times the central target has been turned on
%     data.trials(i).behavior.attemptsNumber = sum(data.trials(i).events.experiment.eventCodes.values == centralTargetOnCode);
%     % And take the timestamp of the last central target onset as the
%     % begining of the good sequence
%     data.trials(i).events.goodSequenceStart = data.trials(i).events.experiment.eventCodes.trialTimeStamps(find(data.trials(i).events.experiment.eventCodes.values == centralTargetOnCode, 1, 'last'));    
% end
% 
% % Read in the metadata for each trial which protocol was used in this trial
% startTPIDCode = codeLib.codeLib{strcmp('Current_TP_Index_ON', codeLib.codeLib(:,2)), 1};
% stopTPIDCode = codeLib.codeLib{strcmp('Current_TP_Index_OFF', codeLib.codeLib(:,2)), 1};
% for i = 1:1:size(data.trials,2)
%     firstCodeAfterTPIDon = data.trials(i).events.experiment.eventCodes.values(find(data.trials(i).events.experiment.eventCodes.values == startTPIDCode)+1);
%     lastCodeBeforeTPIDoff = data.trials(i).events.experiment.eventCodes.values(find(data.trials(i).events.experiment.eventCodes.values == stopTPIDCode)-1);
%     if firstCodeAfterTPIDon == lastCodeBeforeTPIDoff
%         data.trials(i).events.experiment.trialProtocol = firstCodeAfterTPIDon;
%     else
%         data.trials(i).events.experiment.trialProtocol = -1;
%     end
% end


disp('Completed Read NEV');

clear eventLabels trialStartTMP trialStart trialEnd trialDuration