function data = getTaskInfo(data)
%GETTASKINFO target geometry, reach kinematics expected from the task and
% definition of the conditions.
%
% data = getTaskInfo(data)
%
% REQUIRES: data.header, data.monkey, data.TP, data.nTP, data.nTrial,
%           data.nReach, data.target_seq (see getReachSequence)
% ADDS:
% - target_x, target_y, target_rlogic, target_rvis, target_num, target_pos
%   [1 x nTarg] target position (cm), logical/visual radius (cm), number
%   and spatial order (1 = center, 2 = rightmost, then counterclockwise)
% - reach_dir, reach_dist, reach_xstart, reach_ystart, reach_xend,
%   reach_yend : [nTrial x nReach] direction (deg, 0-359), distance (cm) and
%   start/end positions (cm) of every target-to-target reach
% - cond [nTrial x 1], nCond, cond2TP, TP2cond : conditions are the TPs
%   sorted by the position of their first peripheral (center-out) target

    % ---- Targets
    T = data.header.target;
    data.target_x = [T(:).x];
    data.target_y = [T(:).y];
    data.target_rlogic = [T(:).logicalRadius];
    data.target_rvis = [T(:).visualRadius];
    if data.monkey == 'j' || data.monkey == 'y'
        % For these monkeys, targets were images rather than native
        % Dexterity targets: a radius of 1 cm in Dexterity is 0.33 cm on screen
        data.target_rvis = data.target_rvis * (0.33/1);
    end
    data.target_num = [T(:).targetNumber];
    data.target_pos = [T(:).targetOrder];

    % ---- Reaches: from target_seq(:, iReach) to target_seq(:, iReach+1)
    targ_from = data.target_seq(:, 1:data.nReach);
    targ_to = data.target_seq(:, 2:data.nReach+1);
    x_from = data.target_x(targ_from);
    y_from = data.target_y(targ_from);
    x_to = data.target_x(targ_to);
    y_to = data.target_y(targ_to);
    dx = x_to - x_from;
    dy = y_to - y_from;
    ang = atan2d(dy, dx);           % angle relative to 0 deg (rightward)
    ang(ang < 0) = ang(ang < 0) + 360;
    data.reach_dir = round(reshape(ang, data.nTrial, data.nReach));
    data.reach_dist = reshape(sqrt(dx.^2 + dy.^2), data.nTrial, data.nReach);
    data.reach_xstart = reshape(x_from, data.nTrial, data.nReach);
    data.reach_ystart = reshape(y_from, data.nTrial, data.nReach);
    data.reach_xend = reshape(x_to, data.nTrial, data.nReach);
    data.reach_yend = reshape(y_to, data.nTrial, data.nReach);

    % ---- Conditions: TPs sorted by the position of their 1st peripheral target
    targNum_centerout = arrayfun(@(tp) tp.targetList(2), data.header.trialProtocols(1:data.nTP));
    targPos_centerout = data.target_pos(targNum_centerout);
    [~, data.cond2TP] = sort(targPos_centerout);
    [~, data.TP2cond] = sort(data.cond2TP);

    data.cond = zeros(size(data.TP));
    for iTP = 1:data.nTP
        data.cond(data.TP == iTP) = data.TP2cond(iTP);
    end
    data.nCond = length(unique(data.cond));

end
