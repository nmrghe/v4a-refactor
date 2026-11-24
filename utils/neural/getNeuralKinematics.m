function [velocity, acceleration, direction, jerk] = getNeuralKinematics(neuralX, neuralY)
%GETNEURALKINEMATICS speed, acceleration, direction and jerk of a 2D
% neural trajectory (e.g. projection on the top 2 PCs).
%
% Uses an 11-bin Savitzky-Golay window, see savitzkyGolayKinematics.
% NB: dt is set to 1 ms (not the neural bin size), so the values are in
% arbitrary units: only their relative changes (e.g. speed minima) matter.

    windowLength = 11; % bins
    dt = 1e-3;
    [velocity, acceleration, direction, jerk] = ...
        savitzkyGolayKinematics(neuralX, neuralY, windowLength, dt);

end
