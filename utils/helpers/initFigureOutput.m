function data = initFigureOutput(data, session, subfolder, savefig)
%INITFIGUREOUTPUT set where the figures of a session are saved.
%
% data = initFigureOutput(data, session, subfolder, savefig)
% - subfolder : folder inside figs/<session>/, e.g. 'neural/psth'
% - savefig   : true to save the figures (see saveFigure)
%
% Sets data.savepath = figs/<session>/<subfolder>/ and data.savefig, and
% creates the folders if needed.

    cfg = v4a_config();
    data.savepath = [cfg.figdir session '/' subfolder '/'];
    data.savefig = savefig;
    setupFigDir(data)

end
