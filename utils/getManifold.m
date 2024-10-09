function data = getManifold(data)
% Compute the best transformation that maps the neural and behav manifolds
% NOTE on the nature of the transformation: mathematically, I am finding
% the best projective transformation that maps angular directions in hand
% space and the associated initial conditions in neural space. Intuitively,
% a projective transformation can be seen as trying to change "view point"
% when looking at the hand space until it matches what we see in the neural
% space. This transformation is linear but allows to create distortions
% that may be needed to capture the wiggly shape of the IC structure. To
% ensure that the final neural manifold is well-behaved, I further project
% the transformed onto the convex hull of the ICs; this ensures that
% changes in "neural angle" are smooth in neural space.
%
% For details on projective transformations, see : 
% https://www.dsi.unive.it/~bergamasco/teachingfiles/cvslides2019/11_2D_projective_geometry.pdf  
%
% To summarize:
% Step 1: Define the set of initial conditions (neural space) and their
% associated reach directions (hand space) organized on a circle.
% Step 2: Find the best projective transformation that maps the circularly
% organized reach directions to the set of initial conditions. 
% Step 3: Apply this transformation to the full circle containing the reach
% directions which allows to interpolate to untested reach directions
% Step 4: Project the transformed circle onto the convex hull of the ICs to
% ensure the final manifold is well-behaved in neural space and "smooth"
    
    % First define the behavioral manifold as a circle parameterized by the
    % reach angle
    poly_behav = []; poly_dir = [];
    for iTarg = 1:data.nMove  
        for iCond = 1:data.nCond    
            reach_dir = data.reach_dir(data.cond==iCond, iTarg); % reach direction corresponding to condition
            poly_behav = [poly_behav; cos(deg2rad(reach_dir(1))) sin(deg2rad(reach_dir(1)))];
            poly_dir = [poly_dir; reach_dir(1)];
        end
    end
    % Second the set of initial conditions associated with each reach dir
    poly_neural = [];
    for iTarg = 1:data.nMove 
        poly_neural = [poly_neural; nanmean(data.IC{iTarg}, 3)];
    end
    % [~, Z, transform] = procrustes(poly_neural, poly_behav);
    % data.transform = transform;
    % manifold = transform.b*manifold*transform.T + transform.c(1, :);
    % pp = interparc(data.targ_ang(:)/360, poly_neural(:, 1), poly_neural(:, 2));

    % Define a first manifold based only on fitting centerout data only
    data.manifold_centerout = fitManifold(poly_behav(1:data.nCond, :), poly_neural(1:data.nCond, :));
    
    % Store the behavioral and neural ICs across conditions
    data.polygon_behav_centerout = poly_behav(1:data.nCond, :);
    data.polygon_neural_centerout = poly_neural(1:data.nCond, :);
    data.polygon_dir_centerout = poly_dir(1:data.nCond, :);

    % Define a first manifold based only on fitting centerout data only
    data.manifold = fitManifold(poly_behav, poly_neural);
    
    % Store the behavioral and neural ICs across conditions
    data.polygon_behav = poly_behav;
    data.polygon_neural = poly_neural;
    data.polygon_dir = poly_dir;
    % 
    % % Transform a circle in hand space to fit the initial conditions and
    % % extrapolate to all possible angles between 0 and 360°
    % tform = fitgeotform2d(poly_behav(1:data.nCond, :), poly_neural(1:data.nCond, :), "projective");
    % poly_behav_full = [cos(deg2rad(0:359))' sin(deg2rad(0:359))'];
    % poly_behav_full_transformed = transformPointsForward(tform, poly_behav_full);
    % 
    % % Then define the convex hull including all ICs
    % k = convhull(poly_neural(:, 1),poly_neural(:, 2));
    % convhull_neural = [poly_neural(k, 1),poly_neural(k, 2)];
    % 
    % % And finally project the transformed circle onto the convex hull
    % convhull_neural_interp = interppolygon(convhull_neural, 360);
    % ind_on_convhull = dsearchn(convhull_neural_interp, poly_behav_full_transformed);
    % data.manifold = convhull_neural_interp(ind_on_convhull, :);
    % 
    % % Redo the same but now include all the reach directions to better
    % % estimate the manifold
    % 
    % % Transform a circle in hand space to fit the initial conditions and
    % % extrapolate to all possible angles between 0 and 360°
    % tform = fitgeotform2d(poly_behav, poly_neural, "projective");
    % poly_behav_full = [cos(deg2rad(0:359))' sin(deg2rad(0:359))'];
    % poly_behav_full_transformed = transformPointsForward(tform, poly_behav_full);
    % 
    % % Then define the convex hull including all ICs
    % k = convhull(poly_neural(:, 1),poly_neural(:, 2));
    % convhull_neural = [poly_neural(k, 1),poly_neural(k, 2)];
    % 
    % % And finally project the transformed circle onto the convex hull
    % convhull_neural_interp = interppolygon(convhull_neural, 360);
    % ind_on_convhull = dsearchn(convhull_neural_interp, poly_behav_full_transformed);
    % data.manifold = convhull_neural_interp(ind_on_convhull, :);
    % 
    % % Store the behavioral and neural ICs across conditions
    % data.polygon_behav = poly_behav;
    % data.polygon_neural = poly_neural;
    % data.polygon_dir = poly_dir;
    % % Define the procruste transformation to find the best orientation to
    % % match reach directions in hand space to IC in neural space for plots
    % [~, ~, transform] = procrustes(data.polygon_neural(1:data.nCond, :), data.polygon_behav(1:data.nCond, :), 'scaling', false);
    % data.polygon_transform_behav2neural = transform;

end


function manifold = fitManifold(poly_behav, poly_neural)
    
    % Transform a circle in hand space to fit the initial conditions and
    % extrapolate to all possible angles between 0 and 360°
    tform = fitgeotform2d(poly_behav, poly_neural, "projective");
    poly_behav_full = [cos(deg2rad(0:359))' sin(deg2rad(0:359))'];
    poly_behav_full_transformed = transformPointsForward(tform, poly_behav_full);
    
    % Then define the convex hull including all ICs
    k = convhull(poly_neural(:, 1),poly_neural(:, 2));
    convhull_neural = [poly_neural(k, 1),poly_neural(k, 2)];
    
    % And finally project the transformed circle onto the convex hull
    convhull_neural_interp = interppolygon(convhull_neural, 360);
    ind_on_convhull = dsearchn(convhull_neural_interp, poly_behav_full_transformed);
    manifold = convhull_neural_interp(ind_on_convhull, :);

end
