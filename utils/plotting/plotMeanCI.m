function h = plotMeanCI(t, X, lineSpec, ciColor, transform, meanFun)
%PLOTMEANCI plot the mean of bootstrap samples over time with a shaded
% confidence band (2nd smallest to 2nd largest sample, i.e. 98% CI for
% 100 bootstraps).
%
% h = plotMeanCI(t, X, lineSpec, ciColor)
% h = plotMeanCI(t, X, lineSpec, ciColor, transform, meanFun)
% - t         : [1 x nTime] time vector
% - X         : [nTime x nBoot] bootstrap samples
% - lineSpec  : cell array of plot() style arguments for the mean,
%               e.g. {'k-'} or {'-', 'Color', [1 0 0]}
% - ciColor   : color of the band (see ciplot)
% - transform : (optional) function applied to the mean and the bounds
%               before plotting, e.g. @(x) x/max(x). Default: identity
% - meanFun   : (optional) central line computed from X, default
%               @(X) nanmean(X, 2)
% Returns the handle of the mean line.

    if nargin < 5 || isempty(transform)
        transform = @(x) x;
    end
    if nargin < 6
        meanFun = @(X) nanmean(X, 2);
    end

    [low, high] = bootstrapBounds(X, 2, 2);
    h = plot(t, transform(meanFun(X)), lineSpec{:});
    hold on
    ciplot(transform(low), transform(high), t, ciColor)
    hold on

end
