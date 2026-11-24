% Clear workspace
ccc;
cfg = v4a_config();

% Load session of interest
% session = 'j210702-land';
% session = 'y180911-land';
session = 'y180410-codraw';
% session = 'j210805-codraw';

load([cfg.datadir session '/' session '_gpfa.mat'])
% 
figure; plot(squeeze(data.proj2D_singletrial_state(:, 1, :)), squeeze(data.proj2D_singletrial_state(:, 2, :)))
hold on; plot(data.manifold_centerout(:, 1), data.manifold_centerout(:, 2), 'k-', 'LineWidth', 2)