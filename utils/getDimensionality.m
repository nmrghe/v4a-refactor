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
% 
% function data = getDimensionality(data, alignment)
% % Perform PCA on singl-trial spike counts at every time point
% 
%     for iMove = 1:data.nMove
%         PR = [];
%         for iTime = 1:length(data.psth_perTarg_t.(alignment))
%             X = [];
%             for iTrial = 1:data.nTrial
%                 M = data.spikecount_perTarg.m.(alignment){iMove}(iTime, :, iTrial); % 1 x neurons
%                 if ~isnan(mean(M)) % skip trials with NaNs
%                     X = [X; M];
%                 end
%             end
%             [~, ~, ~, ~, lbds] = pca(X); % X is trial x neuron
%             eigvals = lbds/100;
%             PR(iTime) = sum(eigvals)^2/sum(eigvals.^2);
%         end
%         % PR_sorted = sort(PR, 2);
%         % data.PR.(alignment){iMove} = PR_sorted;
%         % data.PR_lower.(alignment){iMove} = PR_sorted(:, 3);
%         % data.PR_upper.(alignment){iMove} = PR_sorted(:, end-2);
%     end
% 
% end

% function data = getDimensionality(data, alignment)
% % Perform PCA on single-trial states at every time point
% 
%     for iMove = 1:data.nMove
%         PR = [];
%         for iTime = 1:length(data.factors_perTarg_t.(alignment))
%             % Need to remove NaNs
%             M = squeeze(data.factors_perTarg_perTrial.m.(alignment){iMove}(iTime, :, :))'; % trials x factors
%             M(isnan(nanmean(M, 2)), :) = []; 
%             for iBoot = 1:data.nBootstrap
%                 [~, ~, ~, ~, lbds] = pca(datasample(M, size(M, 1), 1));
%                 eigvals = lbds/100;
%                 PR(iTime, iBoot) = sum(eigvals)^2/sum(eigvals.^2);
%             end
%         end
%         PR_sorted = sort(PR, 2);
%         PR_all{iMove} = PR_sorted;
%         PR_lower{iMove} = PR_sorted(:, 3);
%         PR_upper{iMove} = PR_sorted(:, end-2);
%         figure; 
%         plot(data.factors_perTarg_t.(alignment), mean(PR_all{iMove}, 2), 'k-')
%         hold on
%         ciplot(PR_lower{iMove}, PR_upper{iMove}, data.factors_perTarg_t.(alignment), 'k')
%         xlabel(['Time from ' alignment(8:end) ' onset (s)'])
%         ylabel('Participation ratio')
%         fixTicks
%     end
% 
% end