function data = getDimensionality(data, alignment)
% Perform PCA on trial-avg PSTHs at every time point

    for iMove = 1:data.nMove
        PR = [];
        for iTime = 1:length(data.psth_perTarg_t.(alignment))
            for iBoot = 1:data.nBootstrap
                X = [];
                for iCond = 1:data.nCond
                    M = data.psth_perTarg_bootstrap.m.(alignment){iMove}{iCond}(iTime, :, iBoot); % 1 x neurons
                    X = [X; M];
                end
                [~, ~, ~, ~, lbds] = pca(X); % X is cond x neurons
                eigvals = lbds/100;
                PR(iTime, iBoot) = sum(eigvals)^2/sum(eigvals.^2);
            end
        end
        PR_sorted = sort(PR, 2);
        data.PR.(alignment){iMove} = PR_sorted;
        data.PR_lower.(alignment){iMove} = PR_sorted(:, 3);
        data.PR_upper.(alignment){iMove} = PR_sorted(:, end-2);
    end

end
