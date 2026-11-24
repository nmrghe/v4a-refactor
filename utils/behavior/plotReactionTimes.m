function plotReactionTimes(data, nPlot)
%PLOTREACTIONTIMES sanity-check figures for getReactionTimes:
% 1) hand speed of all trials aligned on target offset
% 2) hand speed aligned on the detected movement onset
% 3) single-trial speed profiles with movement onset (o), peak speed (.)
%    and peak acceleration (x) for the first nPlot trials (default 49)
% 4) distribution of RTs for every movement
%
% plotReactionTimes(data)
% plotReactionTimes(data, nPlot) - nPlot must be a perfect square

    if nargin < 2
        nPlot = 49;
    end
    nPlot = min(nPlot, floor(sqrt(data.nTrial))^2); % sessions with < nPlot trials
    nRow = sqrt(nPlot);

    % 1) Not aligned (aligned on target offset)
    figure;
    for iMove = 1:data.nMove
        subplot(data.nMove, 1, iMove)
        for iTrial = 1:data.nTrial
            plot(data.behav_t-data.targoff_t(iTrial, iMove), data.hand_vel(iTrial, :), '-', 'color', [0 0 0 0.1], 'linewidth', 0.1)
            hold on
        end
        xlabel(['Time from Targ' num2str(iMove) 'off'])
        ylabel('Velocity (cm/s)')
        fixTicks;
    end
    subtitle([data.fname ' - Aligned on target offset']);
    fixTicks

    % 2) Aligned on movement onset
    figure;
    for iMove = 1:data.nMove
        subplot(data.nMove, 1, iMove)
        for iTrial = 1:data.nTrial
            ind_RT = findIndex(data.targoff_t(iTrial, iMove) + data.RT(iTrial, iMove), data.behav_t);
            plot(data.behav_t-data.behav_t(ind_RT), data.hand_vel(iTrial, :), '-', 'color', [0 0 0 0.1], 'linewidth', 0.1)
            hold on
        end
        xlabel(['Time from Move' num2str(iMove) 'on'])
        ylabel('Velocity (cm/s)')
        fixTicks;
    end
    subtitle([data.fname ' - Aligned on movement onset']);
    fixTicks;

    % 3) Single trials
    fig_fullscreen('landscape');
    for iTrial = 1:nPlot
        subplot(nRow, nRow, iTrial)
        hold on;
        vel = data.hand_vel(iTrial, :);
        plot(data.behav_t, vel, 'k-')
        for iMove = 1:data.nMove
            ind_RT = findIndex(data.targoff_t(iTrial, iMove) + data.RT(iTrial, iMove), data.behav_t);
            plot(data.behav_t(ind_RT), vel(ind_RT), 'ko', 'Markersize', 5)
            ind_maxVel = findIndex(data.maxVel_t(iTrial, iMove), data.behav_t);
            plot(data.behav_t(ind_maxVel), vel(ind_maxVel), 'k.', 'Markersize', 10)
            ind_maxAccel = findIndex(data.maxAccel_t(iTrial, iMove), data.behav_t);
            plot(data.behav_t(ind_maxAccel), vel(ind_maxAccel), 'kx', 'Markersize', 5)
        end
        for iReach = 1:data.nReach % target offsets
            ind_targoff = findIndex(data.targoff_t(iTrial, iReach), data.behav_t);
            plot(data.behav_t(ind_targoff)*ones(size(0:max(vel))), 0:max(vel), 'k-')
        end
        axis([-0.2 +inf 0 inf])
    end
    subtitle(data.fname);
    fixTicks;

    % 4) RT distributions
    figure;
    leg = cell(1, data.nMove);
    for iMove = 1:data.nMove
        histogram(data.RT(:, iMove)*1e3, -100:40:800);
        hold on;
        leg{iMove} = ['Targ' num2str(iMove)];
    end
    hold off;
    legend(leg);
    xlim([-100 800])
    xlabel('RT (ms)')
    title(data.fname);
    fixTicks;

end
