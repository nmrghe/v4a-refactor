%% VIDEO_NEURALTRAJ_SINGLETRIAL - video of single-trial behavior and
% neural trajectories, frame by frame (one frame per neural bin)
%
% Loads data/<session>/<session>_gpfa.mat. Each frame shows:
% - top left  : hand (and optionally eye) position, with the targets that
%               are on, the hand path since the last target and hand turns.
%               With opt.show_turn_arrows, an arrow is pinned at the hand
%               position of every hand turn (and stays until the end of the
%               trial), pointing in the direction decoded at the closest
%               neural turn (within +/- opt.arrow_maxLag, see
%               getHandTurnDecodedDir) and colored like the manifold. One
%               arrow per dip of the hand speed between two movements (speed
%               peaks above opt.arrow_minSpeed), so that tracking jitter at
%               rest does not produce arrows.
%               With opt.show_turn_compass, an inset compass (top right
%               corner of the panel, opt.compass_corner) points in the direction decoded from
%               the neural state (data.neural_dir) at the last neural turn
%               (data.neural_turnId_singleTrial); it is refreshed at every
%               neural turn and holds its direction in between. The compass
%               ring has the colors of the manifold (data.cmap2), placed at
%               the hand-space direction each color encodes (0 deg = +x,
%               90 deg = +y), so the needle points in the physical direction
% - top right : neural state in the prep subspace, its path since the last
%               target, neural turns, and the IC manifold (colored by angle);
%               inset: decoded direction (arrow length = distance to the
%               manifold center, relative to the manifold radius)
% - bottom    : bottomPanels = 'raster' -> hand vs decoded direction over
%               time, and raster of the most modulated units around t
%               bottomPanels = 'pc34'   -> projections on PC3 and PC4
% Trials are grouped in blocks of nTrialPerBlock trials, one video per block,
% saved in figs/<session>/neural/ (if savefig); '_turnArrows' and
% '_turnCompass' are added to the name of the videos with the turn arrows /
% the compass.

ccc;
cfg = v4a_config();

%% Parameters
sessions = {'y180410-codraw'}; % e.g. cfg.sessions
savefig = 1;

bottomPanels = 'raster';     % 'raster' or 'pc34'
vid_extension = 'MPEG-4';    % or 'Motion JPEG AVI'
nTrialPerBlock = 5;          % trials per video
blocksToRender = 1;          % e.g. 1:nBlock for all trials
nFramePerSec = 10;           % 10 frames/s of 20-ms bins = slowed x5
nClust2keep = 50;            % # units shown in the raster

opt.show_decoded_dir = 1;    % inset with the decoded direction
opt.show_decoded_state = 0;  % closest manifold point to the neural state
opt.show_neural_turns = 1;
opt.show_hand_turns = 1;
opt.show_eye = 0;
opt.show_saccades = 0;
opt.alpha_val = 0.5;         % transparency of the paths
opt.show_turn_arrows = 1;    % arrow at every hand turn, pointing to the decoded direction
opt.arrow_maxLag = 0.2;      % s, max lag between the hand turn and the neural turn used
opt.arrow_minSpeed = 5;      % cm/s, one arrow per dip of hand speed between movements (0 = all hand turns)
opt.arrow_length = 1;        % cm
opt.show_turn_compass = 1;   % inset compass on the hand panel: direction decoded at the last neural turn
opt.compass_corner = 'NE';   % corner of the hand panel for the compass: 'NE', 'NW', 'SE' or 'SW'
visible = 'off';             % show every frame while rendering

%% Render every session
for iSession = 1:length(sessions)
    session = sessions{iSession};
    data = loadSession(session, 'gpfa');
    data = getNeuralTurns(data); % temporary: recompute with the latest version
    if opt.show_turn_arrows
        data = getHandTurnDecodedDir(data, opt.arrow_maxLag, opt.arrow_minSpeed);
    end
    data = initFigureOutput(data, session, 'neural', savefig);

    if strcmp(bottomPanels, 'raster')
        clust2keep = topModulatedUnits(data, nClust2keep);
    end

    blocks = 0:nTrialPerBlock:data.nTrial;
    if blocks(end) < data.nTrial
        blocks = [blocks data.nTrial];
    end

    for iBlock = blocksToRender
        trials = (blocks(iBlock)+1):blocks(iBlock+1);
        iFrame = 1;
        for iTrial = trials
            disp(['Processing ' session ' : trial #' num2str(iTrial)])
            tr = trialInfo(data, iTrial);

            for tt = tr.tt_all
                fr = frameInfo(data, tr, tt);
                f = figure;
                f.Visible = visible;

                axBehav = subplot(2, 2, 1);
                plotBehaviorPanel(data, opt, tr, fr)
                subplot(2, 2, 2);
                plotNeuralPanel(data, opt, tr, fr)
                annotateFrame(data, tr, fr, nFramePerSec)
                if opt.show_decoded_dir
                    plotDecodedDirInset(data, tr, fr)
                end
                switch bottomPanels
                    case 'raster'
                        plotDirectionPanel(data, tr, fr)
                        plotRasterPanel(data, tr, fr, clust2keep, nClust2keep)
                    case 'pc34'
                        plotPCPanel(data, tr, fr, 3)
                        plotPCPanel(data, tr, fr, 4)
                end
                if opt.show_turn_compass % after all the subplots, so that none of them deletes the inset
                    plotTurnCompass(data, opt, tr, fr, axBehav)
                end

                set(gcf, 'color', 'w');
                set(gcf, 'renderer', 'Painters')
                F(iFrame) = getframe(gcf); % store the frame
                iFrame = iFrame+1;
                close(f);
            end
        end

        if data.savefig
            switch bottomPanels
                case 'raster', name = 'withRaster';
                case 'pc34',   name = 'withPC3';
            end
            if opt.show_turn_arrows
                name = [name '_turnArrows'];
            end
            if opt.show_turn_compass
                name = [name '_turnCompass'];
            end
            writerObj = VideoWriter([data.savepath 'video_neuralTraj_prepSubspace_' name '_trial_' ...
                num2str(trials(1)) 'to' num2str(trials(end))], vid_extension);
            writerObj.FrameRate = nFramePerSec;
            open(writerObj);
            for i = 1:length(F)
                frame = F(i);
                writeVideo(writerObj, frame);
            end
            close(writerObj);
        end
        disp(['Saved video for ' session ' : trial ' num2str(trials(1)) ' to ' num2str(trials(end))])
        clearvars F
    end
end

disp('Done.')

%% Local functions

function tr = trialInfo(data, iTrial)
% Quantities that are constant within a trial. Times are rounded up to the
% next 20-ms neural bin where noted.
    tr.iTrial = iTrial;
    tr.color = data.cmap(data.cond(iTrial), :);
    % frames from -100 ms to the time the last target is reached (next bin)
    tr.t_max = data.neural_t(find(data.neural_t > data.targreached_t(iTrial, end), 1));
    tr.tt_all = -0.1:data.neural_wbin:tr.t_max;
    tr.targ_times = data.targoff_t(iTrial, :);
    tr.move_times = data.move_t(iTrial, :);

    % Saccades (time rounded to the next bin) and the target they precede
    tr.t_saccades = data.saccade(iTrial).time;
    tr.iTarg_saccades = [];
    for iSacc = 1:length(tr.t_saccades)
        t_saccade = data.neural_t(find(data.neural_t > tr.t_saccades(iSacc), 1));
        iTarg_saccade = find(t_saccade < tr.targ_times, 1);
        if ~isempty(iTarg_saccade)
            tr.iTarg_saccades(iSacc, 1) = iTarg_saccade;
        end
        tr.t_saccades(iSacc) = t_saccade;
    end

    % Target on/off times (rounded to the next bin); in the co-draw task all
    % targets after the first peripheral one are shown together
    tr.targon_times = data.targon_t(iTrial, :);
    if strcmp(data.task, 'codraw')
        tr.targon_times(3:end) = min(tr.targon_times(3:end));
    end
    tr.targoff_times = data.targoff_t(iTrial, :);
    for iTime = 1:length(tr.targon_times)
        tr.targon_times(iTime) = data.neural_t(find(data.neural_t > tr.targon_times(iTime), 1));
        tr.targoff_times(iTime) = data.neural_t(find(data.neural_t > tr.targoff_times(iTime), 1));
    end
end

function fr = frameInfo(data, tr, tt)
% Indices of the current time tt and of the previous target offset
    fr.tt = tt;
    fr.ind_behav_t = findIndex(tt, data.behav_t);
    fr.ind_neural_t = findIndex(tt, data.neural_t);
    fr.iTarg = find(tt < tr.targ_times, 1); % current target
    if isempty(fr.iTarg)
        fr.iTarg = data.nMove+1;
    end
    if fr.iTarg > 1
        t_prev_targ = tr.targ_times(fr.iTarg-1);
        fr.ind_behav_t_prev_targ = findIndex(t_prev_targ, data.behav_t);
        fr.ind_neural_t_prev_targ = findIndex(t_prev_targ, data.neural_t);
    end
end

function plotBehaviorPanel(data, opt, tr, fr)
% Hand (filled after movement onset), hand path and turns since the last
% target, eye and saccades (optional), and the targets that are on
    iTrial = tr.iTrial; iTarg = fr.iTarg; tt = fr.tt;
    hx = data.hand_x(iTrial, :) - data.target_x(1);
    hy = data.hand_y(iTrial, :) - data.target_y(1);

    % current hand position
    isMoving = (iTarg > 1 && data.nMove > 1 && tt >= tr.move_times(iTarg-1)) || (iTarg > 1 && tt >= tr.move_times(1));
    if isMoving
        faceColor = tr.color;
    else
        faceColor = 'w';
    end
    scatter(hx(fr.ind_behav_t), hy(fr.ind_behav_t), 60, tr.color, 'Marker', 'o', 'MarkerFaceColor', faceColor, 'LineWidth', 1)
    hold on

    % hand path since the last target (every 20 ms) and hand turns
    if iTarg > 1 && fr.ind_behav_t >= fr.ind_behav_t_prev_targ
        ind = fr.ind_behav_t_prev_targ:20:fr.ind_behav_t;
        plot(hx(ind), hy(ind), '-', 'color', [tr.color opt.alpha_val], 'LineWidth', 1.5)
        hold on
        if opt.show_hand_turns == 1
            turn_times = data.neural_t(data.hand_turnId_singleTrial(iTrial, :)); % in the neural_t frame
            for turn_time = turn_times(:)'
                if tt >= turn_time && turn_time >= tr.targ_times(iTarg-1)
                    ind_t_turn = findIndex(turn_time, data.behav_t);
                    plot(hx(ind_t_turn), hy(ind_t_turn), 'k.', 'MarkerSize', 10)
                    hold on
                end
            end
        end
    end

    if opt.show_eye == 1
        scatter(data.eye_x(iTrial, fr.ind_behav_t)-data.target_x(1), ...
            data.eye_y(iTrial, fr.ind_behav_t)-data.target_y(1), 60, 'k', 'Marker', '+')
        hold on
    end
    if opt.show_saccades == 1
        for ind = find(tr.iTarg_saccades == iTarg)'  % saccades before the current target
            if tt >= tr.t_saccades(ind)
                ind_saccade_t = findIndex(tr.t_saccades(ind), data.behav_t);
                scatter(data.eye_x(iTrial, ind_saccade_t)-data.target_x(1), ...
                    data.eye_y(iTrial, ind_saccade_t)-data.target_y(1), 60, 'k', 'Marker', 'x')
                hold on
            end
        end
    end

    % targets displayed at time tt
    list_targon = data.target_seq(iTrial, find((tt >= tr.targon_times).*(tt < tr.targoff_times)));
    plotTarget(data, 'centered', 'filled', list_targon);
    hold on
    if opt.show_turn_arrows
        plotTurnArrows(data, opt, tr, fr)
    end
    offset = 1.5;
    axis([min(data.target_x)-offset-data.target_x(1) max(data.target_x)+offset-data.target_x(1) ...
        min(data.target_y)-offset-data.target_y(1) max(data.target_y)+offset-data.target_y(1)])
    xlabel('Hand x')
    ylabel('Hand y')
    title('Behavior')
    set(gca, 'TickDir', 'out');
    set(gca, 'box', 'off')
end

function plotTurnArrows(data, opt, tr, fr)
% Arrows pinned at the hand turns that already happened (t_hand <= tt),
% pointing in the direction decoded at the closest neural turn, colored by
% that direction (data.cmap2, as the manifold). Hand turns without a
% neural turn within opt.arrow_maxLag are marked with a grey dot only.
    h = data.handTurnDir;
    x0 = data.target_x(1); y0 = data.target_y(1);
    for k = find(h.trial == tr.iTrial & h.t_hand <= fr.tt)'
        if isnan(h.decoded_dir(k))
            plot(h.x(k)-x0, h.y(k)-y0, '.', 'Color', [0.6 0.6 0.6], 'MarkerSize', 12)
        else
            color = data.cmap2(h.decoded_dir(k)+1, :);
            plot(h.x(k)-x0, h.y(k)-y0, '.', 'Color', color, 'MarkerSize', 12)
            hold on
            quiver(h.x(k)-x0, h.y(k)-y0, opt.arrow_length*cosd(h.decoded_dir(k)), ...
                opt.arrow_length*sind(h.decoded_dir(k)), 0, 'Color', color, 'LineWidth', 2, 'MaxHeadSize', 0.8)
        end
        hold on
    end
end

function plotTurnCompass(data, opt, tr, fr, axBehav)
% Inset compass in a corner of the hand panel (axBehav, opt.compass_corner). The
% needle points in the direction decoded at the last neural turn shown so
% far (from the first frame of the trial to the current time tt):
% data.neural_dir at that turn, in deg, which is the hand-space reach angle
% encoded by the closest manifold point. It is refreshed at every neural
% turn. The ring shows the manifold colors data.cmap2 at the hand-space
% angle they encode (color of angle a = data.cmap2(a+1, :), drawn at angle
% a), so color and needle direction both match the hand panel. No needle
% before the first neural turn.
    t = data.neural_t(:)';
    ind_turns = find(data.neural_turnId_singleTrial(tr.iTrial, :) & t >= tr.tt_all(1) & t <= fr.tt);

    pos = get(axBehav, 'Position');
    w = 0.22*pos(3); h = 0.26*pos(4);
    x = pos(1) + any(opt.compass_corner == 'E')*(pos(3) - w);
    y = pos(2) + any(opt.compass_corner == 'N')*(pos(4) - h);
    axes('Position', [x, y, w, h]);
    angles = 0:359;
    scatter(cosd(angles), sind(angles), 6, data.cmap2, 'filled')
    hold on
    plot(0, 0, 'k.', 'MarkerSize', 8)
    if ~isempty(ind_turns)
        ind_last = ind_turns(end);
        dir = data.neural_dir(ind_last, tr.iTrial); % deg, 0-359
        color = data.cmap2(dir+1, :);
        quiver(0, 0, 0.85*cosd(dir), 0.85*sind(dir), 0, 'Color', color, 'LineWidth', 3, 'MaxHeadSize', 0.6)
        if ind_last == fr.ind_neural_t % frame of the update: highlight the ring
            plot(1.15*cosd(angles), 1.15*sind(angles), 'k-', 'LineWidth', 1.5)
        end
        title(sprintf('%d deg at neural turn', round(dir)), 'FontSize', 7, 'FontWeight', 'normal')
    else
        title('no neural turn yet', 'FontSize', 7, 'FontWeight', 'normal')
    end
    axis equal
    axis([-1.25 1.25 -1.25 1.25])
    axis off
end

function plotNeuralPanel(data, opt, tr, fr)
% Neural state, its path and turns since the last target, saccades
% (optional) and the IC manifold
    iTrial = tr.iTrial; iTarg = fr.iTarg; tt = fr.tt;
    state = data.proj2D_singletrial_state(:, :, iTrial); % time x 2

    scatter(state(fr.ind_neural_t, 1), state(fr.ind_neural_t, 2), 60, tr.color, 'Marker', 'o', 'MarkerFaceColor', tr.color)
    hold on
    if iTarg > 1 && fr.ind_neural_t > fr.ind_neural_t_prev_targ
        ind = (fr.ind_neural_t_prev_targ+1):fr.ind_neural_t;
        plot(state(ind, 1), state(ind, 2), '-', 'color', [tr.color opt.alpha_val], 'LineWidth', 1.5)
        hold on
        if opt.show_neural_turns == 1
            turn_times = data.neural_t(data.neural_turnId_singleTrial(iTrial, :));
            for turn_time = turn_times(:)'
                if tt >= turn_time && turn_time >= tr.targ_times(iTarg-1)
                    ind_t_turn = findIndex(turn_time, data.neural_t);
                    plot(state(ind_t_turn, 1), state(ind_t_turn, 2), 'k.', 'MarkerSize', 10)
                    hold on
                end
            end
        end
    end
    hold on

    if opt.show_saccades
        for ind = find(tr.iTarg_saccades == iTarg)'
            if tt >= tr.t_saccades(ind)
                ind_saccade_t = findIndex(tr.t_saccades(ind), data.neural_t);
                scatter(state(ind_saccade_t, 1), state(ind_saccade_t, 2), 30, 'k', 'Marker', 'x')
                hold on
            end
        end
    end

    % IC manifold colored by angle
    scatter(data.manifold(:, 1), data.manifold(:, 2), 10, data.cmap2, 'filled')
    hold on
    if opt.show_decoded_state
        ind_manifold = dsearchn(data.manifold, state(fr.ind_neural_t, :));
        scatter(data.manifold(ind_manifold, 1), data.manifold(ind_manifold, 2), 10, data.cmap2(ind_manifold, :), ...
            'filled', 'MarkerEdgeColor', 'k', 'LineWidth', 1.5)
        hold on
    end

    plot(-10:0.1:10, zeros(size(-10:0.1:10)), 'k-', 'linewidth', 0.5)
    hold on
    plot(zeros(size(-10:0.1:10)), -10:0.1:10, 'k-', 'linewidth', 0.5)
    if strcmp(data.monkey, 'y')
        axis([-2 2 -1 1])
    elseif strcmp(data.monkey, 'j')
        axis([-0.6 0.6 -0.7 0.7])
    end
    xlabel('PC 1')
    ylabel('PC 2')
    title('Neural')
    set(gca, 'TickDir', 'out');
    set(gca, 'box', 'off')
end

function annotateFrame(data, tr, fr, nFramePerSec)
% Session, trial, slow-down factor and time relative to the current target
    a = annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle','none');
    a.FontSize = 8;
    a = annotation('textbox', [0.92,1,0,0], 'string', ['Trial ' num2str(tr.iTrial)], ...
        'FitBoxToText', 'on', 'HorizontalAlignment', 'left', 'LineStyle','none');
    a.FontSize = 10;
    a = annotation('textbox', [0,0.04,0,0], 'string', ['Slowed x' num2str(round(1000/(nFramePerSec*20)))], ...
        'FitBoxToText', 'on', 'HorizontalAlignment', 'left', 'LineStyle','none');
    a.FontSize = 8;

    if fr.iTarg > 1 % time since the offset of the previous target
        t = interp1(-0.1:0.02:10, -0.1:0.02:10, fr.tt-tr.targ_times(fr.iTarg-1), 'previous');
        iTarg = fr.iTarg-1;
    else
        t = fr.tt;
        iTarg = fr.iTarg;
    end
    if t >= 0
        time_sgn = '+';
    else
        time_sgn = '–';
    end
    a = annotation('textbox', [0.5,1,0,0], 'string', ['Target ' num2str(iTarg) ' ' time_sgn ' ' sprintf('%0.2f', abs(t)) ' s'], ...
        'FitBoxToText', 'on', 'HorizontalAlignment', 'center', 'LineStyle','none');
    a.FontSize = 10; a.FontWeight = 'bold';
end

function plotDecodedDirInset(data, tr, fr)
% Inset: arrow pointing to the decoded direction, its length being the
% distance of the neural state to the manifold centroid / manifold radius
    axes('Position', [.8 .85 .1 .1]);
    state = data.proj2D_singletrial_state(fr.ind_neural_t, :, tr.iTrial);
    ind_manifold = dsearchn(data.manifold, state);
    poly_manifold = polyshape(data.manifold);
    warning('off', 'last');
    centroid_manifold = mean(poly_manifold.Vertices);
    [~, radius] = dsearchn(data.manifold, centroid_manifold);
    r = sqrt(sum((state-centroid_manifold).^2, 2))/radius;
    scatter(cos(deg2rad(0:359)), sin(deg2rad(0:359)), 5, data.cmap2)
    hold on
    axis([-1.4 1.4 -1.1 1.1])
    quiver(0, 0, r*cos(deg2rad(ind_manifold-1)), r*sin(deg2rad(ind_manifold-1)), 'k', 'LineWidth', 1.5);
    axis off;
end

function plotDirectionPanel(data, tr, fr)
% Actual hand direction and decoded (neural) direction over the trial
    subplot(2, 2, 3);
    ind_behav = 1:findIndex(tr.t_max, data.behav_t);
    ind_neural = 1:findIndex(tr.t_max, data.neural_t);
    plot(data.behav_t(ind_behav), wrapTo360(data.hand_dir(tr.iTrial, ind_behav)), 'k-')
    hold on
    plot(data.neural_t(ind_neural), wrapTo360(data.neural_dir(ind_neural, tr.iTrial)), 'k:')
    hold on
    xline(fr.tt, 'k-', 'linewidth', 4, 'alpha', 0.2)
    hold on
    lgd = legend('Actual', 'Decoded');
    fontsize(lgd, 6, 'points')
    set(lgd, 'position', [0.42 0.47 0.1 0.05])
    xlabel('Time since trial start (s)')
    ylabel('Hand direction (deg)')
    axis([data.behav_t(1) tr.t_max 0 360])
    set(gca, 'TickDir', 'out');
    set(gca, 'box', 'off')
    yticks(0:90:360)
end

function clust2keep = topModulatedUnits(data, nClust2keep)
% Cluster ids of the units with the largest GPFA loadings on the factors
% that contribute most to PC1 and PC2 of the prep subspace
    [~, ind_fac_pc1] = max(abs(data.coeff2D_prep(:, 1)));
    [~, ind_fac_pc2] = max(abs(data.coeff2D_prep(:, 2)));
    [~, ind_clust_pc1] = maxk(abs(data.gpfa_loadings.m(:, ind_fac_pc1)), nClust2keep);
    [~, ind_clust_pc2] = maxk(abs(data.gpfa_loadings.m(:, ind_fac_pc2)), nClust2keep);
    ind_clust = union(ind_clust_pc1, ind_clust_pc2);
    clust2keep = data.gpfa_clust.m(ind_clust(1:min(nClust2keep, length(ind_clust))));
end

function plotRasterPanel(data, tr, fr, clust2keep, nClust2keep)
% Spikes of the top modulated units within +/-500 ms of the current time
    tt_in_session = fr.tt + data.targoff_times(tr.iTrial, 1);
    win = [-0.5 0.5];
    ind2keep = intersect(find(data.spike_times.m > (tt_in_session+win(1))), find(data.spike_times.m < (tt_in_session+win(2))));
    spike_times = data.spike_times.m(ind2keep);
    [id2keep, ind_clust2keep] = ismember(data.spike_clust.m(ind2keep), clust2keep);

    subplot(2, 2, 4);
    plot(spike_times(id2keep)-tt_in_session, ind_clust2keep(id2keep), 'k.', 'MarkerSize', 1)
    hold on
    xline(0, 'k-', 'linewidth', 4, 'alpha', 0.2)
    ylim([0 nClust2keep])
    xlim(win)
    if fr.tt >= 0
        time_sgn = '+';
    else
        time_sgn = '-';
    end
    h = gca;
    set(h, 'TickDir', 'out');
    set(h, 'box', 'off')
    set(h, 'xcolor', 'none')
    h.XAxis.Label.Color = [0 0 0];
    h.XAxis.Label.Visible = 'on';
    xlabel(['Time since trial start : t = ' time_sgn sprintf('%0.2f', abs(fr.tt)) ' s'])
    ylabel('Top modulated neurons')
end

function plotPCPanel(data, tr, fr, iPC)
% Projection of the neural trajectory on PC iPC (3 -> bottom left, 4 -> bottom right)
    subplot(2, 2, iPC);
    ind_neural = 1:findIndex(tr.t_max, data.neural_t);
    plot(data.neural_t(ind_neural), data.projPCs_singletrial_state(ind_neural, iPC, tr.iTrial), 'k-')
    hold on
    xline(fr.tt, 'k-', 'linewidth', 4, 'alpha', 0.2)
    hold on
    xlabel('Time since trial start (s)')
    ylabel(['PC' num2str(iPC) ' (a.u.)'])
    xlim([data.behav_t(1) tr.t_max])
    set(gca, 'TickDir', 'out');
    set(gca, 'box', 'off')
end
