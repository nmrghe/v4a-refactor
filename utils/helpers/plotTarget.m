function plotTarget(data, varargin)
%PLOTTARGET draw the outline (logical radius) of every target.
%
% plotTarget(data)                                   targets in screen coordinates
% plotTarget(data, 'centered')                       relative to the central target
% plotTarget(data, 'centered', 'filled')             + shade peripheral targets
% plotTarget(data, 'centered', 'filled', targ2fill)  + shade the targets listed in targ2fill
%
% Pass '' (or any other string) instead of 'centered' to keep screen
% coordinates while shading targets.

    offset_x = 0;
    offset_y = 0;
    if nargin > 1 && strcmp(varargin{1}, 'centered')
        offset_x = data.target_x(1);
        offset_y = data.target_y(1);
    end

    nTarg = size(data.header.target, 2);
    targ2fill = [];
    if nargin > 2 && strcmp(varargin{2}, 'filled')
        if nargin > 3 && isnumeric(varargin{3})
            targ2fill = varargin{3};
        elseif nargin <= 3
            targ2fill = 2:nTarg; % all peripheral targets
        end
    end

    th = 0:pi/50:2*pi;
    for iTarg = 1:nTarg
        r = data.target_rlogic(iTarg);
        xunit = r*cos(th) + data.target_x(iTarg) - offset_x;
        yunit = r*sin(th) + data.target_y(iTarg) - offset_y;
        plot(xunit, yunit, 'k');
        hold on
        if ismember(iTarg, targ2fill)
            fill(xunit, yunit, 'k', 'FaceAlpha', 0.2);
            hold on
        end
    end

end
