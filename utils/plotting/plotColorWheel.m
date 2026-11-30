function axInset = plotColorWheel(ax, cmap, varargin)
%PLOTCOLORWHEEL draw a color wheel as an inset of an axes, showing which
% color of an angular colormap corresponds to which direction.
%
% axInset = plotColorWheel(ax, cmap)
% axInset = plotColorWheel(ax, cmap, 'Size', 0.3, 'Location', 'northeast')
% - ax   : axes in which to place the inset (e.g. gca)
% - cmap : [360 x 3] colormap, row k = color of the direction k-1 deg
%          (e.g. data.cmap2, the convention of decoded_dir / neural_dir)
% - 'Size'     : inset width/height as a fraction of the axes (default 0.3)
% - 'Location' : 'northeast' (default), 'northwest', 'southeast', 'southwest'
%
% Directions follow the trigonometric convention: 0 deg = rightward,
% angles increasing counterclockwise. Returns the inset axes; the current
% axes is set back to ax.

    p = inputParser;
    addParameter(p, 'Size', 0.3);
    addParameter(p, 'Location', 'northeast');
    parse(p, varargin{:});

    % Inset position inside ax (normalized figure units)
    pos = get(ax, 'Position');
    w = p.Results.Size*pos(3);
    h = p.Results.Size*pos(4);
    switch p.Results.Location
        case 'northeast', xy = [pos(1)+pos(3)-w, pos(2)+pos(4)-h];
        case 'northwest', xy = [pos(1), pos(2)+pos(4)-h];
        case 'southeast', xy = [pos(1)+pos(3)-w, pos(2)];
        case 'southwest', xy = [pos(1), pos(2)];
        otherwise, error('Unknown Location ''%s''.', p.Results.Location)
    end
    axInset = axes('Position', [xy w h]);

    % Ring made of one wedge per degree
    nAngle = size(cmap, 1);
    rIn = 0.65; rOut = 1;
    for k = 1:nAngle
        th = deg2rad((k-1) + [-0.5 0.5] * 360/nAngle);
        th = linspace(th(1), th(2), 4);
        patch([rIn*cos(th) rOut*cos(fliplr(th))], [rIn*sin(th) rOut*sin(fliplr(th))], ...
            cmap(k, :), 'EdgeColor', 'none');
        hold on
    end

    % Direction labels
    labels = {'0°', '90°', '180°', '270°'};
    for iLabel = 1:4
        th = deg2rad((iLabel-1)*90);
        text(1.35*cos(th), 1.35*sin(th), labels{iLabel}, 'FontSize', 7, ...
            'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle');
    end
    axis equal
    axis([-1.6 1.6 -1.6 1.6])
    axis off

    % Make the main axes current again without bringing them to the front
    % (axes(ax) would hide the inset behind them)
    set(ancestor(ax, 'figure'), 'CurrentAxes', ax);

end
