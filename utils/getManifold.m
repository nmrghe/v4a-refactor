function data = getManifold(data)

    % Compute the best transformation that maps the neural and behav manifolds
    % First define the behavioral manifold as a circle parameterized by the
    % reach angle
    poly_behav = [];
    for iTarg = 1:data.nMove  
        for iCond = 1:data.nCond    
            reach_dir = data.reach_dir(data.cond==iCond, iTarg); % reach direction corresponding to condition
            poly_behav = [poly_behav; cos(deg2rad(reach_dir(1))) sin(deg2rad(reach_dir(1)))];
        end
    end
    poly_neural = [];
    for iTarg = 1:data.nMove 
        poly_neural = [poly_neural; nanmean(data.IC{iTarg}, 3)];
    end
    % [~, Z, transform] = procrustes(poly_neural, poly_behav);
    % data.transform = transform;
    % manifold = transform.b*manifold*transform.T + transform.c(1, :);
    % pp = interparc(data.targ_ang(:)/360, poly_neural(:, 1), poly_neural(:, 2));
    
    % First transform a circle in hand space to fit the initial conditions and
    % extrapolate to all possible angles between 0 and 360°
    tform = fitgeotform2d(poly_behav,poly_neural,"projective");
    poly_behav_full = [cos(deg2rad(0:359))' sin(deg2rad(0:359))'];
    poly_behav_full_transformed=transformPointsForward(tform, poly_behav_full);
    
    % Then define the convex hull including all ICs
    k = convhull(poly_neural(:, 1),poly_neural(:, 2));
    convhull_neural = [poly_neural(k, 1),poly_neural(k, 2)];
    
    % And finally project the transformed circle onto the convex hull
    convhull_neural_interp = interppolygon(convhull_neural, 360);
    ind_on_convhull = dsearchn(convhull_neural_interp, poly_behav_full_transformed);
    data.manifold = convhull_neural_interp(ind_on_convhull, :);

end

