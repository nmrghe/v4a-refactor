% Plot the neural trajectories in the prep subspace

% Clear workspace
ccc;

% Load session of interest
% session = 'j210702-land';
session = 'y180911-land';
% session = 'y180410-codraw';
% session = 'j210805-codraw';

load(['../data/' session '/' session '_gpfa.mat'])

% Plot the organization of prep states at move onset 
% by definition, this is the structure we do PCA on
plotPrepStates(data)

% 
plotInitialConditions(data)




%% Plotting functions

function plotPrepStates(data)
    
    figure; 
    scatter(data.proj2D_state_prep(:, 1), data.proj2D_state_prep(:, 2), 10, data.cmap(data.cond, :), 'filled')
    hold on
    scatter(data.proj2D_avg_state_prep(:, 1), data.proj2D_avg_state_prep(:, 2), 200, data.cmap(1:data.nCond, :), 'filled')
    hold off
    axis([-1.5 1.5 -0.6 0.6])

end

function plotInitialConditions(data)
    
    figure; 
    for iTarg = 1:data.nMove
        scatter(data.IC_per_trial{iTarg}(:, 1), data.IC_per_trial{iTarg}(:, 2), 10, data.cmap(data.cond, :), 'filled')
        hold on
        scatter(nanmean(data.IC{iTarg}(:, 1, :), 3), nanmean(data.IC{iTarg}(:, 2, :), 3), 200, data.cmap(1:data.nCond, :), 'filled')
        hold on
        % axis([-1.5 1.5 -0.6 0.6])
    end

end