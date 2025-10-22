function [velocity, acceleration, direction, jerk] = getNeuralKinematics(handPosX, handPosY)

% Computation of hand velocity unsing Savitski-golay filter
% Filter parameters
windowLength = 11;
polyOrder = 2;

% This is the former method used for derivation (using diff). Now the
% derivative are extracted analytically from the polynoms used to filter
% the data and based on Savitski Golay algorithm
%     for i = 1:1:size(data.trials,2)
%         handPosX = data.trials(i).behavior.data.handX;
%         handPosY = data.trials(i).behavior.data.handY;
%         dotX = sgolayfilt(diff(handPosX)/(1/1000), polyOrder, windowLength);
%         dotY = sgolayfilt(diff(handPosY)/(1/1000), polyOrder, windowLength);
%
%         data.trials(i).behavior.data.handVelocity = hypot(dotX, dotY);
%         data.trials(i).behavior.data.handAcceleration = sgolayfilt(diff(data.trials(i).behavior.data.handVelocity)/(1/1000), polyOrder, windowLength);
%     end

% figure; 
% subplot(2, 1, 1)
% plot(data.trial_t(1, :), data.hand_x(1, :), 'k-');
% subplot(2, 1, 2)
% plot(data.trial_t(1, :), vel, 'r-');

dt = 1/1000;
[b,g] = sgolay(polyOrder,windowLength);
%for i = 1:1:size(data.trials,2)
    %handPosX = data.trials(i).behavior.data.handX;
    %handPosY = data.trials(i).behavior.data.handY;
    
    dx = zeros(length(handPosX),4);
    dy = zeros(length(handPosY),4);
    for p = 0:2
        dx(:,p+1) = conv(handPosX, factorial(p)/(-dt)^p * g(:,p+1), 'same');
        dy(:,p+1) = conv(handPosY, factorial(p)/(-dt)^p * g(:,p+1), 'same');
    end
    dotX2 = dx(:,2);
    dotY2 = dy(:,2);
    velocity = hypot(dotX2, dotY2)';
    velocity(1:windowLength) = nan;
    velocity(end-windowLength:end) = nan;
    direction = atan2(dotY2, dotX2)'*180/pi;% btw -180 and 180°
    direction(1:windowLength) = nan;
    direction(end-windowLength:end) = nan;
%     data.trials(i).behavior.data.handVelocity = velocity;
    
    tmpAcceleration = zeros(length(velocity),4);
    for p = 0:2
        tmpAcceleration(:,p+1) = conv(velocity, factorial(p)/(-dt)^p * g(:,p+1), 'same');
    end
    acceleration = tmpAcceleration(:,2)';
    acceleration(1:windowLength) = nan;
    acceleration(end-windowLength:end) = nan;
    
    tmpJerk = zeros(length(velocity),4);
    for p = 0:2
        tmpJerk(:,p+1) = conv(acceleration, factorial(p)/(-dt)^p * g(:,p+1), 'same');
    end
    jerk = tmpJerk(:,2)';
    jerk(1:windowLength) = nan;
    jerk(end-windowLength:end) = nan;
    
end

