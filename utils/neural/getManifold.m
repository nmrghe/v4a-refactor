function data = getManifold(data)
%GETMANIFOLD fit the "IC manifold": a closed curve in the 2D neural space
% mapping every reach direction (0-359 deg) to a neural initial condition.
%
% data = getManifold(data)
%
% Method:
% 1) Pair the condition-averaged ICs (neural space) with their reach
%    direction, represented as a point on the unit circle (hand space).
% 2) Fit the projective transformation that best maps the circle points
%    onto the ICs. A projective transformation is linear but can distort
%    the circle (think of a change of view point), which is needed to
%    capture the irregular shape of the ICs. See e.g.
%    https://www.dsi.unive.it/~bergamasco/teachingfiles/cvslides2019/11_2D_projective_geometry.pdf
% 3) Apply it to the full circle (1 point per deg) to interpolate untested
%    directions.
% 4) Project the result onto the convex hull of the ICs so that the
%    manifold is well-behaved and changes smoothly with the angle.
%
% The reach direction of each condition is set by data.predictor (optional):
% - '' or 'target' (default) : direction of the target
% - 'maxVel' / 'maxAccel'    : circular mean of the hand direction at the
%                              time of peak speed / peak acceleration
%
% REQUIRES: data.IC (see getInitialConditions), data.reach_dir, data.cond
% ADDS:
% - manifold [360 x 2]            : fitted on the ICs of all movements
% - manifold_centerout [360 x 2]  : fitted on the center-out movement only
% - polygon_behav, polygon_neural, polygon_dir : the paired points (circle
%   point, IC, direction in deg) of all movements (nMove*nCond rows), and
%   the same for the center-out movement only (_centerout, nCond rows)

    predictor = '';
    if isfield(data, 'predictor')
        predictor = data.predictor;
    end

    % 1) Reach direction (hand space) and IC (neural space) of every
    %    movement x condition
    poly_behav = []; poly_dir = []; poly_neural = [];
    for iMove = 1:data.nMove
        for iCond = 1:data.nCond
            reach_dir = conditionDirection(data, predictor, iMove, iCond);
            poly_behav = [poly_behav; cos(deg2rad(reach_dir)) sin(deg2rad(reach_dir))];
            poly_dir = [poly_dir; reach_dir];
        end
        poly_neural = [poly_neural; nanmean(data.IC{iMove}, 3)];
    end

    % 2-4) Fit on the center-out movement only, and on all movements
    centerout = 1:data.nCond;
    data.manifold_centerout = fitManifold(poly_behav(centerout, :), poly_neural(centerout, :));
    data.polygon_behav_centerout = poly_behav(centerout, :);
    data.polygon_neural_centerout = poly_neural(centerout, :);
    data.polygon_dir_centerout = poly_dir(centerout, :);

    data.manifold = fitManifold(poly_behav, poly_neural);
    data.polygon_behav = poly_behav;
    data.polygon_neural = poly_neural;
    data.polygon_dir = poly_dir;

end

function reach_dir = conditionDirection(data, predictor, iMove, iCond)
% Reach direction (deg) associated with movement iMove of condition iCond
    indCond = find(data.cond == iCond);
    switch predictor
        case {'', 'target'}
            reach_dir = data.reach_dir(indCond(1), iMove); % same for all trials of a condition
        case {'maxVel', 'maxAccel'}
            switch predictor
                case 'maxVel',   t_pred = data.maxVel_t(indCond, iMove);
                case 'maxAccel', t_pred = data.maxAccel_t(indCond, iMove);
            end
            hand_dir = [];
            for k = 1:length(indCond)
                d = data.hand_dir(indCond(k), findIndex(t_pred(k), data.behav_t));
                if ~isnan(d)
                    hand_dir = [hand_dir; d];
                end
            end
            reach_dir = floor(wrapTo360(rad2deg(circ_mean(deg2rad(hand_dir))))); % between 0 and 359
        otherwise
            error('Unknown predictor ''%s''.', predictor)
    end
end

function manifold = fitManifold(poly_behav, poly_neural)
% Map the unit circle onto the ICs (projective transform), then project
% the transformed circle onto the convex hull of the ICs
    tform = fitgeotform2d(poly_behav, poly_neural, "projective");
    circle = [cos(deg2rad(0:359))' sin(deg2rad(0:359))'];
    circle_transformed = transformPointsForward(tform, circle);

    k = convhull(poly_neural(:, 1), poly_neural(:, 2));
    convhull_neural = interppolygon([poly_neural(k, 1), poly_neural(k, 2)], 360);
    manifold = convhull_neural(dsearchn(convhull_neural, circle_transformed), :);
end
