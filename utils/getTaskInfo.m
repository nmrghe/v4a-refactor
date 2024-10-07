function data = getTaskInfo(data)
%GETTASKINFO Extract all relevant info, e.g., TP, etc

    % Format target info (redundant with data.header...)
    data.target_x = [data.header.target(:).x];
    data.target_y = [data.header.target(:).y];
    data.target_rlogic = [data.header.target(:).logicalRadius];
    if data.monkey=='j' || data.monkey=='y' 
        % for jazz and enya, visual radius was not the one in dexterity
        % because they were using images instead of native targets
        % radius of 1 cm in dexterity is in fact 0.33 cm on the screen
        data.target_rvis = [data.header.target(:).visualRadius]*(0.33/1);
    else
        data.target_rvis = [data.header.target(:).visualRadius];
    end
    data.target_num = [data.header.target(:).targetNumber];
    data.target_pos = [data.header.target(:).targetOrder];

    % For every trial, define the reach direction/distance/start/end position
    for iTrial = 1:data.nTrial
        x_ref = 1; y_ref = 0; % ref vector pointing toward 0° (rightward)
        for iReach = 1:data.nReach % 

            iTarg_from = data.target_seq(iTrial, iReach);
            iTarg_to = data.target_seq(iTrial, iReach+1);
            x_from = data.target_x(iTarg_from);
            y_from = data.target_y(iTarg_from);
            x_to = data.target_x(iTarg_to);
            y_to = data.target_y(iTarg_to);
            dx = x_to - x_from;
            dy = y_to - y_from;
            ang = atan2d(x_ref*dy-y_ref*dx,x_ref*dx+y_ref*dy);
            if ang<0
                ang = ang+360;
            end
            data.reach_dir(iTrial, iReach) = round(ang); % direction in deg
            data.reach_dist(iTrial, iReach) = sqrt(dx^2 + dy^2); % distance 
            data.reach_xstart(iTrial, iReach) = x_from;
            data.reach_ystart(iTrial, iReach) = y_from;
            data.reach_xend(iTrial, iReach) = x_to;
            data.reach_yend(iTrial, iReach) = y_to;
        end
    end

    % Define conditions by sorting TP per spatially-organized center-out
    % directions (based on target_pos)
    for iTP=1:data.nTP
        targNum_centerout(iTP) = data.header.trialProtocols(iTP).targetList(2); % 1st periph target
    end
    targPos_centerout = data.target_pos(targNum_centerout);
    [~, data.cond2TP] = sort(targPos_centerout);    
    [~, data.TP2cond] = sort(data.cond2TP);

    data.cond = zeros(size(data.TP));
    for iTP=1:data.nTP
        data.cond(data.TP==iTP) = data.TP2cond(iTP);
    end
    data.nCond = length(unique(data.cond));

end