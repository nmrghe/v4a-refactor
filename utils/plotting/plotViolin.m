function plotViolin(x, values, color, width)
%PLOTVIOLIN violin plot of one distribution at position x: the outline is
% the estimated density of the values, mirrored left/right; the individual
% values are shown as dots (jittered horizontally), the mean as a white dot
% with a black edge and the median as a horizontal black line.
%
% plotViolin(x, values, color)
% plotViolin(x, values, color, width)
% - x      : position of the violin on the x axis
% - values : vector of values (NaN are ignored)
% - color  : RGB color of the violin and the dots
% - width  : maximal half-width of the violin (default 0.35)
%
% The density is a Gaussian kernel density estimate with Silverman's
% bandwidth (1.06 x std x n^(-1/5)), computed on the range of the values.

    if nargin < 4
        width = 0.35;
    end
    values = values(~isnan(values));
    values = values(:);
    n = length(values);
    if n < 2
        plot(x*ones(n, 1), values, '.', 'Color', color, 'MarkerSize', 12)
        hold on
        return
    end

    % Gaussian kernel density estimate
    bw = 1.06*std(values)*n^(-1/5);
    if bw == 0
        bw = 1; % all values identical
    end
    y = linspace(min(values), max(values), 100)';
    density = mean(exp(-0.5*((y - values')/bw).^2), 2)/(bw*sqrt(2*pi));
    halfWidth = width*density/max(density);

    % Mirrored outline, the individual values, mean and median
    fill([x - halfWidth; flipud(x + halfWidth)], [y; flipud(y)], color, ...
        'FaceAlpha', 0.3, 'EdgeColor', color, 'LineWidth', 1);
    hold on
    jitter = 0.6*width*(rand(n, 1) - 0.5);
    scatter(x + jitter, values, 12, color, 'filled', 'MarkerFaceAlpha', 0.5)
    hold on
    plot(x + [-0.5 0.5]*width, median(values)*[1 1], 'k-', 'LineWidth', 2)
    hold on
    plot(x, mean(values), 'o', 'MarkerFaceColor', 'w', 'MarkerEdgeColor', 'k', 'MarkerSize', 8, 'LineWidth', 1.5)
    hold on

end
