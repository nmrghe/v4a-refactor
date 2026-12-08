function v4a_push(message)
%V4A_PUSH send your code changes to GitHub (nmrghe/v4a-refactor).
%
% v4a_push('short description of what you changed')
% v4a_push   - retry pushing commits that are already made (e.g. after a failed push)
%
% Steps:
% 1) list the files you changed or added (files ignored by git, i.e.
%    data/, figs/, v4a_config_local.m and data/figure/video files such as
%    .mat, .pdf, .png, .avi, are never included),
% 2) save them in a commit with your description,
% 3) get the changes pushed in the meantime by others (e.g. by Claude) and
%    put your commit on top of them (git pull --rebase),
% 4) push to GitHub.
% If your changes and the ones on GitHub modify the same lines (conflict),
% nothing is pushed and your commit stays on your machine: the conflicting
% files are listed, see the README (GETTING CODE UPDATES).
%
% Pushing requires your machine to be authenticated on GitHub (SSH key or
% GitHub CLI, see the README).

    if nargin < 1
        message = '';
    end
    root = fileparts(mfilename('fullpath'));
    git = @(args) system(['git --no-pager -c color.ui=never -c log.decorate=no -C "' root '" ' args]); % plain output: MATLAB's window cannot page or show colors

    % 1) Changed / new files (the .gitignore rules exclude data and figures)
    [~, changes] = git('status --porcelain');
    if ~isempty(strtrim(changes))
        if isempty(strtrim(message))
            error('v4a_push: give a short description, e.g. v4a_push(''new threshold in getMissedTargets'')');
        end
        fprintf('v4a_push: files to push:\n%s', changes);

        % 2) Commit (double quotes in the description are replaced by single ones)
        message = strrep(message, '"', '''');
        [status, out] = git(['add -A && git -C "' root '" commit -q -m "' message '"']);
        if status ~= 0
            warning('v4a_push: commit failed:\n%s', out);
            return
        end
    end

    % 3) Integrate the changes pushed in the meantime (your commits go on top of them)
    [~, upstreamBefore] = git('rev-parse @{u}'); % GitHub state last time we synced
    git('fetch -q');
    [~, nLocal] = git('rev-list --count @{u}..HEAD');
    if str2double(nLocal) == 0
        fprintf('v4a_push: nothing to push.\n');
        return
    end
    [status, out] = git('pull --rebase -q');
    if status ~= 0
        [~, conflicts] = git('diff --name-only --diff-filter=U');
        git('rebase --abort');
        warning(['v4a_push: your changes and changes on GitHub modify the same lines of:\n%s' ...
            'Nothing was pushed; your commit is kept on your machine. See README, GETTING CODE UPDATES.\n%s'], conflicts, out);
        return
    end
    [~, newCommits] = git(['log --oneline ' strtrim(upstreamBefore) '..@{u}']);

    % 4) Push
    [status, out] = git('push -q');
    if status ~= 0
        warning(['v4a_push: push failed (is this machine authenticated on GitHub? see README):\n%s' ...
            'Your commit is kept on your machine: run v4a_push again once it is fixed.'], out);
        return
    end
    fprintf('v4a_push: pushed.\n');
    if ~isempty(strtrim(newCommits))
        fprintf('Changes from GitHub were also pulled:\n%s', newCommits);
        rehash path
        clear functions
    end

end
