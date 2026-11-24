function plotVerticalLine(t, yRange, lineSpec)
%PLOTVERTICALLINE vertical line at time t from yRange(1) to yRange(2),
% drawn with plot() (so it is included in the axis limits and legends).
%
% plotVerticalLine(t, [ymin ymax], 'k--')

    y = yRange(1):yRange(2);
    plot(t*ones(size(y)), y, lineSpec);
    hold on;

end
