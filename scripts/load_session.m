%% LOAD_SESSION - load a session and show its single-trial neural
% trajectories (prep subspace) together with the center-out IC manifold.

ccc;
cfg = v4a_config();

%% Parameters
session = 'y180410-codraw'; % 'j210702-land', 'y180911-land', 'y180410-codraw', 'j210805-codraw'

%% Load and plot
data = loadSession(session, 'gpfa');

figure;
plot(squeeze(data.proj2D_singletrial_state(:, 1, :)), squeeze(data.proj2D_singletrial_state(:, 2, :)))
hold on;
plot(data.manifold_centerout(:, 1), data.manifold_centerout(:, 2), 'k-', 'LineWidth', 2)
