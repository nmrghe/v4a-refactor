function [dir, normDir] = decodeDirIC(states, IC, IC_dir, power)
%DECODEDIRIC decode a direction from 2D neural states with the initial
% conditions (ICs) of the center-out movements, without a fitted manifold.
%
% [dir, normDir] = decodeDirIC(states, IC, IC_dir)
% [dir, normDir] = decodeDirIC(states, IC, IC_dir, power)
% - states : [nState x 2] neural states (prep subspace, PC1-PC2)
% - IC     : [nIC x 2] IC of every center-out direction (condition average,
%            e.g. data.polygon_neural_centerout, see getManifold)
% - IC_dir : [nIC x 1] reach direction of every IC (deg, e.g.
%            data.polygon_dir_centerout)
% - power  : exponent of the inverse-distance weights (default 2)
% - dir    : [nState x 1] decoded direction (deg, 0-360; NaN if undefined)
% - normDir: [nState x 1] norm of the decoded vector (0 to 1)
%
% For a state x, every IC i votes with the unit vector of its reach
% direction, u_i = [cos(IC_dir_i), sin(IC_dir_i)], weighted by the inverse
% of the distance d_i = |x - IC_i| to the power 'power', the weights being
% normalized to sum to 1 (inverse-distance weighting):
%     w_i = d_i^-power / sum_j d_j^-power,     v(x) = sum_i w_i u_i
% The decoded direction is the angle of v(x), its norm |v(x)|:
% - x exactly at IC i -> w_i = 1, the others 0 -> norm 1, direction IC_dir_i
% - between two neighboring ICs -> a direction in between, norm a bit < 1
% - far from all the ICs (e.g. at their center) -> all the weights become
%   similar, the unit vectors cancel out -> norm close to 0
% The norm is at most 1 (average of unit vectors with weights summing to 1).
% A larger power makes the closest IC dominate more (sharper transitions
% between directions, norm closer to 1).

    if nargin < 4 || isempty(power)
        power = 2;
    end
    IC_dir = IC_dir(:);
    u = [cosd(IC_dir) sind(IC_dir)];               % [nIC x 2] unit vectors

    dx = states(:, 1) - IC(:, 1)';                 % [nState x nIC]
    dy = states(:, 2) - IC(:, 2)';
    d = sqrt(dx.^2 + dy.^2);
    w = d.^(-power);
    atIC = d < 1e-12;                              % state exactly at an IC: that IC only
    rows = any(atIC, 2);
    w(rows, :) = atIC(rows, :);
    w = w./sum(w, 2);

    v = w*u;                                       % [nState x 2] decoded vectors
    normDir = sqrt(sum(v.^2, 2));
    dir = mod(atan2d(v(:, 2), v(:, 1)), 360);
    bad = any(isnan(states), 2);
    dir(bad) = nan;
    normDir(bad) = nan;
end
