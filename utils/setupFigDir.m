function setupFigDir(data)
%SETUPFIGDIR create data.savepath and its 'vectorized' subfolder if figures
% are going to be saved (data.savefig) and the folders do not exist yet.

    if data.savefig
        if ~exist(data.savepath, 'dir')
            mkdir(data.savepath)
        end
        if ~exist([data.savepath 'vectorized'], 'dir')
            mkdir([data.savepath 'vectorized'])
        end
    end

end
