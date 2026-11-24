%% ANALYSIS_RECORDING_SESSIONS - when were the sessions of a monkey recorded?
%
% Lists the session folders of the raw data (cfg.rawdir_v4a) and plots,
% for every task, a histogram of the recording days (day 0 = first
% session of the monkey). Saved as figs/<monkey>_recording_sessions.pdf.
% Session folders are named <monkey><yymmdd>-<task>-<nnn>.

ccc
cfg = v4a_config();

%% Parameters
monkey = 'y';
tasks = {'-land'; '-draw'; '-codraw'};

%% List the recording days of every task
listdir = dir(cfg.rawdir_v4a);
nTask = length(tasks);
for iTask = 1:nTask
    days = [];
    for iDir = 1:length(listdir)
        name = listdir(iDir).name;
        if contains(name, tasks{iTask}) && (name(1) == monkey)
            D = datetime(2000+str2double(name(2:3)), str2double(name(4:5)), str2double(name(6:7)));
            days = [days; convertTo(D, 'datenum')];
        end
    end
    daysPerTask{iTask} = days;
    minDays(iTask) = days(1);
    maxDays(iTask) = max(days);
end

%% Plot
fig_fullscreen;
for iTask = 1:nTask
    subplot(nTask, 1, iTask)
    histogram(daysPerTask{iTask}-min(minDays), 0:max(maxDays-minDays), 'FaceColor', 'k')
    title(tasks{iTask}(2:end))
    xlim([0 800])
    ylim([0 5])
    fixTicks
end
xlabel('# Days')
ylabel('# Sessions')
startdate = datetime(min(minDays), 'ConvertFrom', 'datenum');
subtitle(['Monkey ' monkey ' - date 0 = ' char(startdate)])
fixTicks;
exportgraphics(gcf, [cfg.figdir monkey '_recording_sessions.pdf']);
