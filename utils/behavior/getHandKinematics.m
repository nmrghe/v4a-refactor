function [velocity, acceleration, direction, jerk] = getHandKinematics(handPosX, handPosY)
%GETHANDKINEMATICS hand speed (cm/s), acceleration (cm/s^2), direction
% (deg, -180 to 180) and jerk (cm/s^3) from hand positions sampled at 1 kHz.
%
% Uses a 51-sample (51 ms) Savitzky-Golay window, see savitzkyGolayKinematics.

    windowLength = 51; % samples (= ms at 1 kHz)
    dt = 1e-3;         % s
    [velocity, acceleration, direction, jerk] = ...
        savitzkyGolayKinematics(handPosX, handPosY, windowLength, dt);

end
