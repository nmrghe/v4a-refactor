function plotTarget(data, varargin)

    filled = 0;
    targ2fill = [];
    if nargin>1
        if strcmp(varargin{1}, 'centered')
            offset_x = data.target_x(1);
            offset_y = data.target_y(1);
        end
    else
        offset_x = 0;
        offset_y = 0;
    end

    nTarg = size(data.header.target, 2);

    if nargin>2
        if strcmp(varargin{2}, 'filled')
            filled = 1;
            if nargin>3
                if isnumeric(varargin{3})
                    targ2fill = varargin{3};
                end
            else
                targ2fill = 2:nTarg;
            end
        end
    end
    
    for iTarg = 1:nTarg
        x = data.target_x(iTarg);
        y = data.target_y(iTarg);
        r = data.target_rlogic(iTarg);
        th = 0:pi/50:2*pi;
        xunit = r * cos(th) + x;
        yunit = r * sin(th) + y;
        plot(xunit-offset_x, yunit-offset_y, 'k');
        hold on
        if filled == 1 && ~isempty(targ2fill)
            if ismember(iTarg, targ2fill)
                fill(xunit-offset_x, yunit-offset_y, 'k', 'FaceAlpha',0.2);
                hold on
            end
        end
    end

end


