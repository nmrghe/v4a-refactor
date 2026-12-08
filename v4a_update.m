function v4a_update()
%V4A_UPDATE get the latest version of the code from GitHub (git pull).
%
% v4a_update
%
% Pulls the new commits of the current branch from GitHub into this copy
% of the repository and makes MATLAB see the new / changed files. Only the
% code is updated: data/, figs/ and v4a_config_local.m are ignored by git
% and are never touched.
%
% To update automatically every time MATLAB starts, add this line to your
% startup.m (type "edit startup" in MATLAB to open it):
%     addpath('<path to the repository>'); v4a_update
%
% If you modified files that are tracked by git, nothing is pulled (to
% avoid mixing your changes with the new ones without you knowing): the
% modified files are listed so that you can commit or discard them first.

    root = fileparts(mfilename('fullpath'));
    git = @(args) system(['git --no-pager -c color.ui=never -c log.decorate=no -C "' root '" ' args]); % plain output: MATLAB's window cannot page or show colors

    [status, ~] = git('rev-parse --is-inside-work-tree');
    if status ~= 0
        warning('v4a_update: %s is not a git repository (or git is not installed).', root);
        return
    end

    % Local modifications of tracked files would conflict with the update
    [~, modified] = git('status --porcelain --untracked-files=no');
    if ~isempty(strtrim(modified))
        warning(['v4a_update: not updated, these files have local changes:\n%s' ...
            'Push them first with v4a_push(''description''), which also gets the new code,\n' ...
            'or discard them (git checkout -- <file>) and run v4a_update again.'], modified);
        return
    end

    [~, before] = git('rev-parse HEAD');
    [status, out] = git('pull --ff-only');
    if status ~= 0
        warning('v4a_update: git pull failed:\n%s', out);
        return
    end
    [~, after] = git('rev-parse HEAD');

    if strcmp(strtrim(before), strtrim(after))
        fprintf('v4a: code already up to date.\n');
    else
        [~, newCommits] = git(['log --oneline ' strtrim(before) '..' strtrim(after)]);
        fprintf('v4a: code updated, new changes:\n%s', newCommits);
        rehash path      % see new files
        clear functions  % reload changed functions
    end

end
