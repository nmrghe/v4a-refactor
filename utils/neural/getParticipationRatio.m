function data = getParticipationRatio(data, alignment)
%GETPARTICIPATIONRATIO dimensionality of the population activity over
% time: participation ratio (PR) of the PCA of the condition-averaged
% PSTHs (motor array), in a sliding 100-ms window, with bootstrap.
%
% data = getParticipationRatio(data, alignment)
% - alignment : 'alignedTarg' or 'alignedMove' (see getRasterPSTH_perTarg)
%
% PR = (sum of eigenvalues)^2 / sum of squared eigenvalues; it ranges from
% 1 (one dominant dimension) to the number of dimensions (flat spectrum).
% For each time bin t, PCA is run on the matrix [(5 bins x nCond) x nUnit]
% of PSTHs between t-2 and t+2 bins, for every bootstrap resample.
%
% REQUIRES: data.psth_perTarg_bootstrap.m, data.psth_perTarg_t, data.nClust.m
% ADDS, for alignment a and movement iMove:
% - PR.(a){iMove}         : [nTime x nBootstrap] sorted across bootstraps
% - PR_lower / PR_upper .(a){iMove} : 3rd smallest / largest value (96% CI for 100 bootstraps)
% - VarExplained.(a){iMove} : [nTime x nPC x nBootstrap] % variance explained
%   per PC, sorted across bootstraps; _lower / _upper as for PR

    nbin_halfwin = 2; % 2 bins on each side (= 100 ms window for 20-ms bins)

    for iMove = 1:data.nMove
        psth_boot = data.psth_perTarg_bootstrap.m.(alignment){iMove}; % {iCond}(time x unit x boot)
        nTime = length(data.psth_perTarg_t.(alignment));
        % # of PCs returned by pca: min(# rows - 1, # units)
        nPC = min((2*nbin_halfwin+1)*data.nCond - 1, data.nClust.m);
        PR = nan(nTime, data.nBootstrap);
        VarExplained = nan(nTime, nPC, data.nBootstrap);

        for iBin = (nbin_halfwin+1):(nTime-nbin_halfwin)
            win = (iBin-nbin_halfwin):(iBin+nbin_halfwin);
            for iBoot = 1:data.nBootstrap
                X = [];
                for iCond = 1:data.nCond
                    X = [X; psth_boot{iCond}(win, :, iBoot)]; % (time x cond) x unit
                end
                [~, ~, ~, ~, explained] = pca(X);
                PR(iBin, iBoot) = participationRatio(explained);
                VarExplained(iBin, :, iBoot) = explained';
            end
        end

        PR = sort(PR, 2);
        VarExplained = sort(VarExplained, 3);
        data.PR.(alignment){iMove} = PR;
        data.PR_lower.(alignment){iMove} = PR(:, 3);
        data.PR_upper.(alignment){iMove} = PR(:, end-2);
        data.VarExplained.(alignment){iMove} = VarExplained;
        data.VarExplained_lower.(alignment){iMove} = VarExplained(:, :, 3);
        data.VarExplained_upper.(alignment){iMove} = VarExplained(:, :, end-2);
    end

end

function PR = participationRatio(explained)
% PR from the % variance explained by each PC (scale-invariant)
    eigvals = explained/100;
    PR = sum(eigvals)^2/sum(eigvals.^2);
end
