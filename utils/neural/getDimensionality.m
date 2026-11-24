function data = getDimensionality(data, alignment)
%GETDIMENSIONALITY participation ratio of the condition-averaged PSTHs at
% every single time bin (no sliding window), with bootstrap.
%
% Same as getParticipationRatio but the PCA is run on [nCond x nUnit] at
% each time point. Not used in the main pipeline (save_neural uses
% getParticipationRatio), kept for comparison.
%
% ADDS PR, PR_lower, PR_upper (same format as getParticipationRatio).
% NB: overwrites the fields written by getParticipationRatio.

    for iMove = 1:data.nMove
        psth_boot = data.psth_perTarg_bootstrap.m.(alignment){iMove};
        PR = [];
        for iTime = 1:length(data.psth_perTarg_t.(alignment))
            for iBoot = 1:data.nBootstrap
                X = [];
                for iCond = 1:data.nCond
                    X = [X; psth_boot{iCond}(iTime, :, iBoot)]; % cond x unit
                end
                [~, ~, ~, ~, explained] = pca(X);
                eigvals = explained/100;
                PR(iTime, iBoot) = sum(eigvals)^2/sum(eigvals.^2);
            end
        end
        PR = sort(PR, 2);
        data.PR.(alignment){iMove} = PR;
        data.PR_lower.(alignment){iMove} = PR(:, 3);
        data.PR_upper.(alignment){iMove} = PR(:, end-2);
    end

end
