% Use this script to send GPFA data to Julio

ccc;

session = 'j210702-land';
% session = 'y180911-land';

load([session '_gpfa'])

dat.session = data.fname;
dat.hand_x = data.hand_x;
dat.hand_y = data.hand_y;
dat.behav_t = data.behav_t;
dat.behav_wbin = data.behav_wbin;
dat.gpfa_fac = data.factors;
dat.neural_t = data.neural_t;
dat.neural_wbin = data.neural_wbin;
dat.centerout_dir = data.reach_dir(:, 1);

save([session '_gpfa_concat'], 'dat')