function data = getSaccades(data)

    sample_window = 0.001; % 1 kHz eye tracking
    % Set the spatial threshold for detecting saccades
    tDist = 4*data.target_rvis(1); % 2 x visual diameter of central target
    switch data.monkey
        case 'j'
            tVel = 100; % deg/s
        case 'y'
            tVel = 100; % deg/s
    end
    % define working space for eye signal
    scaling = 120; % how much to scale the actual working area (in percent)
    eye_x_min = min(data.target_x - data.target_rvis);%min([data.header.target(:).x] - [data.header.target(:).visualRadius]); 
    eye_x_max = max(data.target_x + data.target_rvis);%max([data.header.target(:).x] + [data.header.target(:).visualRadius]); 
    eye_y_min = min(data.target_y - data.target_rvis);%min([data.header.target(:).y] - [data.header.target(:).visualRadius]); 
    eye_y_max = max(data.target_y + data.target_rvis);%max([data.header.target(:).y] + [data.header.target(:).visualRadius]); 
    eye_win = [eye_x_min eye_y_min; eye_x_max eye_y_max];
    temp = (eye_win - mean(eye_win))*scaling/100;
    eye_win = temp + mean(eye_win);

    % define the saturing values for x and y (loss of signal)
    for iTrial = 1:data.nTrial

        % Initialize empty values for the current trial
        tStart = [];  tEnd = []; xStart = []; yStart = []; xEnd = []; 
        yEnd = []; xDist = []; yDist = []; euclidDist = []; peakVel = [];

        xPos = data.eye_x(iTrial, :);
        yPos = data.eye_y(iTrial, :);
        % Remove points out of bounds
        xPos(logical((xPos<eye_win(1, 1))+(xPos>eye_win(2, 1)))) = nan;
        yPos(logical((yPos<eye_win(1, 2))+(yPos>eye_win(2, 2)))) = nan;
        % get the instantaneous eye position and time derivative
        xVel = zeros(size(xPos)); yVel = zeros(size(yPos));
        for ii = 3:(size(xPos, 2) - 2) % 2 additional samples chopped off either end (see ~line 230 above)
            xVel(ii) = (xPos(ii + 2) + xPos(ii + 1) - xPos(ii - 1) - xPos(ii - 2))/(6*sample_window);
            yVel(ii) = (yPos(ii + 2) + yPos(ii + 1) - yPos(ii - 1) - yPos(ii - 2))/(6*sample_window);
        end
        euclidVel = sqrt((xVel.*xVel) + (yVel.*yVel));

        xAcc = zeros(size(xPos)); yAcc = zeros(size(yPos));
        for ii = 3:(size(xVel, 2) - 2) % 2 additional samples chopped off either end (see ~line 230 above)
            xAcc(ii) = (xVel(ii + 2) + xVel(ii + 1) - xVel(ii - 1) - xVel(ii - 2))/(6*sample_window);
            yAcc(ii) = (yVel(ii + 2) + yVel(ii + 1) - yVel(ii - 1) - yVel(ii - 2))/(6*sample_window);
        end
        euclidAcc = sqrt((xAcc.*xAcc) + (yAcc.*yAcc));

        candidates = find(euclidVel > tVel);
        if candidates

            % check for multiple candidate saccades in single
            % trial, using threshold parameters defined at top
            % (see Engbert & Kliegl papers, and Eyelink manual)
            saccades{iTrial} = [];
            diffCandidates = diff(candidates);
            breaks = [0 find(diffCandidates > 1) size(candidates, 2)];
            for jj = 1:(size(breaks, 2) - 1)

                % find individual candidate saccades
                saccade = [candidates(breaks(jj) + 1) candidates(breaks(jj + 1))];

                % % exceeds acceleration threshold?
                % peakAcceleration = max(euclidAcc(saccade(1):saccade(2)));
                % if peakAcceleration > tAcceleration

                    % exceeds amplitude threshold?
                    xDis = xPos(saccade(2)) - xPos(saccade(1));
                    yDis = yPos(saccade(2)) - yPos(saccade(1));
                    euclidDis = sqrt((xDis*xDis) + (yDis*yDis));
                    if euclidDis > tDist

                        % store saccade info
                        peakVelocity = max(euclidVel(saccade(1):saccade(2)));
                        saccades{iTrial} = [saccades{iTrial}; saccade xDis yDis euclidDis peakVelocity];
                        tStart = [tStart data.behav_t(saccade(1))];
                        tEnd = [tEnd data.behav_t(saccade(2))];
                        xStart = [xStart xPos(saccade(1))];
                        yStart = [yStart yPos(saccade(1))];
                        xEnd = [xEnd xPos(saccade(2))];
                        yEnd = [yEnd yPos(saccade(2))];
                        xDist = [xDist xDis];
                        yDist = [yDist yDis];
                        euclidDist = [euclidDist euclidDis];
                        peakVel = [peakVel peakVelocity];
                    end

                % end

            end

        end
        
        data.saccade(iTrial).nSacc = length(tStart);
        data.saccade(iTrial).tStart = tStart;
        data.saccade(iTrial).tEnd = tEnd;
        data.saccade(iTrial).time = tEnd; % take end of saccade as reference
        data.saccade(iTrial).xStart = xStart;
        data.saccade(iTrial).xEnd = xEnd;
        data.saccade(iTrial).yStart = yStart;
        data.saccade(iTrial).yEnd = yEnd;
        data.saccade(iTrial).xDist = xDist;
        data.saccade(iTrial).yDist = yDist;
        data.saccade(iTrial).euclidDist = euclidDist;
        data.saccade(iTrial).peakVel = peakVel;
        % 
        % figure
        % 
        % subplot(3,1,1)
        % plot(data.behav_t, euclidVel, 'b', 'LineWidth', 2);
        % ylabel('Velocity (deg/s)')
        % xlim([data.behav_t(1) data.behav_t(end)])
        % % ylim([0 150]);
        % line([0 700], [30 30], 'LineStyle', '--', 'Color', 'r')
        % 
        % % subplot(3,1,2)
        % % plot(data.behav_t, euclidAcc, 'm', 'LineWidth', 2);
        % % ylabel('Acceleration (deg/s^2)')
        % % xlim([data.behav_t(1) data.behav_t(end)])
        % % % ylim([0 15000]);
        % % line([0 700], [8000 8000], 'LineStyle', '--', 'Color', 'r')
        % 
        % subplot(3,1,2)
        % plot(data.behav_t, data.eye_y(iTrial, :), 'm', 'LineWidth', 2);
        % ylabel('Y-position (cm)')
        % xlim([data.behav_t(1) data.behav_t(end)])
        % % ylim([0 15000]);
        % % line([0 700], [8000 8000], 'LineStyle', '--', 'Color', 'r')
        % 
        % subplot(3,1,3)
        % plot(data.behav_t, data.eye_x(iTrial, :), 'k', 'LineWidth', 2);
        % xlabel('Time (s)')
        % ylabel('X-position (cm)')
        % xlim([data.behav_t(1) data.behav_t(end)])
        % % ylim([-2 2]);
        % 
        % pause(0.5)


    end
    % data.saccades = saccades;

    % NEED to find a way to discard saccades to outside bounds
    
end