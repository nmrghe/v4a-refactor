function saveFigure(fig, data, filename, append)
%SAVEFIGURE export a figure as pdf, twice: once in data.savepath (default
% renderer) and once in data.savepath/vectorized (Painters renderer).
% Nothing is saved when data.savefig is false.
%
% INPUT:
% - fig      : figure handle (typically gcf)
% - data     : struct with fields .savefig and .savepath
% - filename : [str] file name without extension
% - append   : [bool, optional] append the figure as a new page of an
%              existing pdf (default false), e.g. iTrial>1 in a trial loop

    if nargin < 4
        append = false;
    end

    if ~data.savefig
        return
    end

    exportgraphics(fig, [data.savepath filename '.pdf'], 'Append', append)
    set(fig, 'renderer', 'Painters')
    exportgraphics(fig, [data.savepath 'vectorized/' filename '.pdf'], 'Append', append)

end
