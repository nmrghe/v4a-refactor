% Test the saccade detection

% Clear workspace
ccc;
cfg = v4a_config();

% Load session of interest
% session = 'j210805-codraw'; 
% session = 'y180410-codraw';
session = 'j210702-land';
% session = 'y180911-land';

load([cfg.datadir session '/' session '_gpfa.mat'])

for iTrial = 1:10%data.nTrial
    figure;
    subplot(2, 1, 1)
    plot(data.behav_t, data.eye_x(iTrial, :), 'k-')
    hold on
    for iSacc = 1:data.saccade(iTrial).nSacc
        tStart = data.saccade(iTrial).tStart(iSacc);
        tEnd = data.saccade(iTrial).tEnd(iSacc);
        line([tStart tStart], [min(data.eye_x(iTrial, :)) max(data.eye_x(iTrial, :))], 'LineStyle', '--', 'Color', 'r')
        hold on 
        % line([tEnd tEnd], [min(data.eye_x(iTrial, :)) max(data.eye_x(iTrial, :))], 'LineStyle', '--', 'Color', 'r')
        % hold on
    end

    subplot(2, 1, 2)
    plot(data.behav_t, data.eye_y(iTrial, :), 'k-')
    hold on
    for iSacc = 1:data.saccade(iTrial).nSacc
        tStart = data.saccade(iTrial).tStart(iSacc);
        tEnd = data.saccade(iTrial).tEnd(iSacc);
        line([tStart tStart], [min(data.eye_y(iTrial, :)) max(data.eye_y(iTrial, :))], 'LineStyle', '--', 'Color', 'r')
        hold on 
        % line([tEnd tEnd], [min(data.eye_x(iTrial, :)) max(data.eye_x(iTrial, :))], 'LineStyle', '--', 'Color', 'r')
        % hold on
    end

    

end