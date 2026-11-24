function [velocity, acceleration, direction, jerk] = savitzkyGolayKinematics(x, y, windowLength, dt)
%SAVITZKYGOLAYKINEMATICS speed, acceleration, direction and jerk of a 2D
% trajectory using Savitzky-Golay differentiation filters.
%
% [velocity, acceleration, direction, jerk] = savitzkyGolayKinematics(x, y, windowLength, dt)
% - x, y         : trajectory coordinates (vectors of the same length)
% - windowLength : length of the filter window (in samples, odd)
% - dt           : sampling period (in s)
% OUTPUT (row vectors of the same length as x):
% - velocity     : speed |d(x,y)/dt|
% - acceleration : d(speed)/dt
% - direction    : movement direction in deg (between -180 and 180)
% - jerk         : d(acceleration)/dt
%
% The derivative is obtained analytically from the local polynomial fit
% (order 2). The first and last windowLength(+1) samples are set to NaN
% because the filter is not valid there.

    polyOrder = 2;
    [~, g] = sgolay(polyOrder, windowLength);
    derivFilter = factorial(1)/(-dt)^1 * g(:, 2); % first-derivative filter
    differentiate = @(v) conv(v, derivFilter, 'same');

    dotX = column(differentiate(x));
    dotY = column(differentiate(y));

    % NB: each quantity is NaN-clipped before being differentiated again,
    % so the NaN edges grow from velocity -> acceleration -> jerk.
    velocity = clipEdges(hypot(dotX, dotY)', windowLength);
    direction = clipEdges(atan2(dotY, dotX)'*180/pi, windowLength); % between -180 and 180 deg
    acceleration = clipEdges(column(differentiate(velocity))', windowLength);
    jerk = clipEdges(column(differentiate(acceleration))', windowLength);

end

function v = clipEdges(v, windowLength)
% NaN-out the samples where the filter window exceeds the signal
    v(1:windowLength) = nan;
    v(end-windowLength:end) = nan;
end

function v = column(v)
    v = v(:);
end
