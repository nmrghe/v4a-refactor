%% TEST_SACCADE_DETECTION - visual check of getSaccades
%
% For the first trials of a session, plots the eye x and y positions with
% a red dashed line at the start of every detected saccade.

ccc;
cfg = v4a_config();

%% Parameters
session = 'j210702-land'; % 'j210805-codraw', 'y180410-codraw', 'j210702-land', 'y180911-land'
trials = 1:10;

%% Plot
data = loadSession(session, 'gpfa');

for iTrial = trials
    figure;
    subplot(2, 1, 1)
    plotEyeWithSaccades(data, data.eye_x, iTrial)
    subplot(2, 1, 2)
    plotEyeWithSaccades(data, data.eye_y, iTrial)
end

%% Local functions

function plotEyeWithSaccades(data, eye, iTrial)
% Eye position of one trial, with a line at the start of every saccade
    plot(data.behav_t, eye(iTrial, :), 'k-')
    hold on
    for tStart = data.saccade(iTrial).tStart
        line([tStart tStart], [min(eye(iTrial, :)) max(eye(iTrial, :))], 'LineStyle', '--', 'Color', 'r')
        hold on
    end
end
