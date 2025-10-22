ccc

rootfolder = '/Volumes/work/comco/congloue/data/Vision4Action/DataV4A/';

monkey = 'y';
tasks = {'-land'; '-draw'; '-codraw'};
nTask = length(tasks);

data.savepath = '../figs/';

listdir = dir(rootfolder);
nDir = length(listdir);

for iTask = 1:nTask
    days = [];
    task = tasks{iTask};
    for iDir = 1:nDir
        % If session folder matches the monkey and the task
        if contains(listdir(iDir).name, task) && (listdir(iDir).name(1) == monkey)
            YY = str2double(listdir(iDir).name(2:3));
            MM = str2double(listdir(iDir).name(4:5));
            DD = str2double(listdir(iDir).name(6:7));
            D = datetime(2000+YY, MM, DD); % 
            days = [days; convertTo(D, 'datenum')];
        end
    end
    daysPerTask{iTask} = days;
    minDays(iTask) = days(1);
    maxDays(iTask) = max(days);
end

f=fig_fullscreen;
for iTask = 1:nTask
    subplot(nTask, 1, iTask)
    histogram(daysPerTask{iTask}-min(minDays), 0:max(maxDays-minDays), 'FaceColor','k')
    title([tasks{iTask}(2:end)])
    xlim([0 800])
    ylim([0 5])
    fixTicks
end
xlabel('# Days')
ylabel('# Sessions')
startdate = datetime(min(minDays), 'ConvertFrom', 'datenum');
subtitle(['Monkey ' monkey ' - date 0 = ' char(startdate)])
fixTicks;

exportgraphics(gcf, [data.savepath monkey '_recording_sessions.pdf']);
set(gcf, 'renderer', 'Painters');