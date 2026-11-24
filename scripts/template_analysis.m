%% TEMPLATE_ANALYSIS - starting point for a new analysis script
%
% Copy this file to scripts/analysis_<name>.m and describe here:
% - the question the analysis answers
% - the input (pipeline stage: 'behavior' or 'gpfa') and the data fields used
% - the figures produced (saved in figs/<session>/<subfolder>/ if savefig)
%
% Conventions used in the code base:
% - data is the session struct described in the README (DATA STRUCT)
% - computations that other scripts may need go in utils/ (behavior/ or
%   neural/), as data = getSomething(data, ...) with a header listing the
%   fields they REQUIRE and ADD
% - figure-specific code stays here as local functions at the end of the file
% - figures are saved with saveFigure(gcf, data, filename[, append])

ccc;
cfg = v4a_config();

%% Parameters
sessions = cfg.sessions; % default list, see utils/v4a_config.m
savefig = 0;

%% Run every session
for iSession = 1:length(sessions)
    session = sessions{iSession};
    data = loadSession(session, 'gpfa');
    data = initFigureOutput(data, session, 'neural/<subfolder>', savefig);

    data = computeSomething(data);
    plotSomething(data)
end

disp('Done.')

%% Local functions

function data = computeSomething(data)
% Describe what is computed and which fields are added
    for iTrial = 1:data.nTrial
        % e.g. data.something(iTrial) = ...
    end
end

function plotSomething(data)
% Describe the figure
    figure;
    % ... plotting code ...
    annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle', 'none');
    saveFigure(gcf, data, 'something')
end
