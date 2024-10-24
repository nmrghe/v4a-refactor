function data = getParticipationRatio(data, alignment)
% Perform PCA on trial-avg PSTHs at every time point using a 100-ms window

    for iMove = 1:data.nMove
        nbin_halfwin = 2; % 100 ms
        nTime = length(data.psth_perTarg_t.(alignment));
        PR = nan(nTime, data.nBootstrap);
        VarExplained = nan(nTime, min([(2*nbin_halfwin+1)*data.nCond, data.nClust.m])-1, data.nBootstrap);
        for iBin = (nbin_halfwin+1):(nTime-nbin_halfwin)
            for iBoot = 1:data.nBootstrap
                X = [];
                for iCond = 1:data.nCond
                    M = data.psth_perTarg_bootstrap.m.(alignment){iMove}{iCond}((iBin-nbin_halfwin):(iBin+nbin_halfwin), :, iBoot); % time x neurons
                    X = [X; M];
                end
                [~, ~, ~, ~, lbds] = pca(X); % X is cond x neurons
                eigvals = lbds/100;
                PR(iBin, iBoot) = sum(eigvals)^2/sum(eigvals.^2);
                VarExplained(iBin, :, iBoot) = lbds';
            end
        end
        PR_sorted = sort(PR, 2);
        VarExplained = sort(VarExplained, 3);
        data.PR.(alignment){iMove} = PR_sorted;
        data.PR_lower.(alignment){iMove} = PR_sorted(:, 3);
        data.PR_upper.(alignment){iMove} = PR_sorted(:, end-2);
        data.VarExplained.(alignment){iMove} = VarExplained;
        data.VarExplained_lower.(alignment){iMove} = VarExplained(:, :, 3);
        data.VarExplained_upper.(alignment){iMove} = VarExplained(:, :, end-2);
    end

end
