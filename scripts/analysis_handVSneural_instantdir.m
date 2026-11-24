%% ANALYSIS_HANDVSNEURAL_INSTANTDIR - (to do) find when the decoded neural
% direction matches the actual hand direction, at every time point of
% every trial

ccc;
cfg = v4a_config();

%% Parameters
session = 'j210805-codraw'; % 'y180410-codraw', 'j210702-land', 'y180911-land'

%% Run
data = loadSession(session, 'gpfa');
data.savefig = 0;

for iTrial = 1:data.nTrial
    % TBD
end
