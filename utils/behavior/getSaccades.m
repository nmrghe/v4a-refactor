function data = getSaccades(data)
%GETSACCADES detect saccades in the eye signal of every trial.
%
% data = getSaccades(data)
%
% A saccade is a run of consecutive samples where the eye speed exceeds a
% velocity threshold (100 /s) AND whose amplitude (distance between the
% first and last sample of the run) exceeds 4 x the visual radius of the
% central target. Samples outside the working area (target area enlarged
% by 20%) are treated as signal loss (NaN).
%
% REQUIRES: data.eye_x, data.eye_y, data.behav_t, data.target_x/y/rvis
% ADDS data.saccade [1 x nTrial struct], fields described in the README
% (nSacc, tStart, tEnd, time, xStart, yStart, xEnd, yEnd, xDist, yDist,
% euclidDist, peakVel). By convention .time is the saccade end.
%
% TODO: saccades towards locations outside the working area are not discarded.

    dt = 0.001;                       % s, eye tracking at 1 kHz
    tDist = 4*data.target_rvis(1);    % amplitude threshold = 2 x visual diameter of central target
    tVel = 100;                       % speed threshold (same for monkeys j and y)

    % Working area of the eye: the area spanned by the targets, enlarged by 20%
    scaling = 120; % in percent
    eye_win = [min(data.target_x - data.target_rvis) min(data.target_y - data.target_rvis); ...
               max(data.target_x + data.target_rvis) max(data.target_y + data.target_rvis)];
    eye_win = (eye_win - mean(eye_win))*scaling/100 + mean(eye_win);

    for iTrial = 1:data.nTrial
        xPos = data.eye_x(iTrial, :);
        yPos = data.eye_y(iTrial, :);
        xPos(xPos < eye_win(1, 1) | xPos > eye_win(2, 1)) = nan;
        yPos(yPos < eye_win(1, 2) | yPos > eye_win(2, 2)) = nan;

        eyeSpeed = euclideanNorm(derivative5pt(xPos, dt), derivative5pt(yPos, dt));

        % Runs of consecutive supra-threshold samples = candidate saccades
        candidates = find(eyeSpeed > tVel);
        if isempty(candidates)
            breaks = 0; % no candidate: skip the loop below
        else
            breaks = [0 find(diff(candidates) > 1) length(candidates)];
        end

        s = struct('tStart', [], 'tEnd', [], 'xStart', [], 'xEnd', [], 'yStart', [], ...
                   'yEnd', [], 'xDist', [], 'yDist', [], 'euclidDist', [], 'peakVel', []);
        for jj = 1:(length(breaks) - 1)
            i1 = candidates(breaks(jj) + 1);   % first sample of the run
            i2 = candidates(breaks(jj + 1));   % last sample of the run
            xDis = xPos(i2) - xPos(i1);
            yDis = yPos(i2) - yPos(i1);
            euclidDis = sqrt((xDis*xDis) + (yDis*yDis));
            if euclidDis > tDist  % amplitude threshold
                s.tStart(end+1) = data.behav_t(i1);
                s.tEnd(end+1) = data.behav_t(i2);
                s.xStart(end+1) = xPos(i1);
                s.yStart(end+1) = yPos(i1);
                s.xEnd(end+1) = xPos(i2);
                s.yEnd(end+1) = yPos(i2);
                s.xDist(end+1) = xDis;
                s.yDist(end+1) = yDis;
                s.euclidDist(end+1) = euclidDis;
                s.peakVel(end+1) = max(eyeSpeed(i1:i2));
            end
        end

        data.saccade(iTrial).nSacc = length(s.tStart);
        data.saccade(iTrial).tStart = s.tStart;
        data.saccade(iTrial).tEnd = s.tEnd;
        data.saccade(iTrial).time = s.tEnd; % take end of saccade as reference
        data.saccade(iTrial).xStart = s.xStart;
        data.saccade(iTrial).xEnd = s.xEnd;
        data.saccade(iTrial).yStart = s.yStart;
        data.saccade(iTrial).yEnd = s.yEnd;
        data.saccade(iTrial).xDist = s.xDist;
        data.saccade(iTrial).yDist = s.yDist;
        data.saccade(iTrial).euclidDist = s.euclidDist;
        data.saccade(iTrial).peakVel = s.peakVel;
    end

end

function v = derivative5pt(x, dt)
% Smoothed derivative v(i) = (x(i+2) + x(i+1) - x(i-1) - x(i-2)) / (6 dt),
% set to 0 for the first and last 2 samples
    v = zeros(size(x));
    v(3:end-2) = (x(5:end) + x(4:end-1) - x(2:end-3) - x(1:end-4))/(6*dt);
end

function s = euclideanNorm(a, b)
% sqrt(a^2 + b^2), element-wise
    s = sqrt((a.*a) + (b.*b));
end
