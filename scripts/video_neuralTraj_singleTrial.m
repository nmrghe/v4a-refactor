%% VIDEO_NEURALTRAJ_SINGLETRIAL - video of single-trial behavior and
% neural trajectories, frame by frame (one frame per neural bin)
%
% Loads data/<session>/<session>_gpfa.mat. Each frame shows:
% - top left  : hand (and optionally eye) position, with the targets that
%               are on, the hand path since the last target and hand turns.
%               With opt.show_turn_arrows, arrows are pinned on the hand
%               path (shown as long as their part of the path is shown,
%               i.e. until the next target offset), pointing in
%               the direction decoded from the neural state (data.neural_dir)
%               and colored like the manifold (data.cmap2):
%               opt.arrow_anchor = 'neural' -> one arrow at every neural
%                   turn, at the hand position at the time of the turn: the
%                   same turns and directions as the compass, so every
%                   compass update has its arrow
%               opt.arrow_anchor = 'hand' -> one arrow per hand turn (one
%                   per dip of the hand speed between two movements, speed
%                   peaks above opt.arrow_minSpeed), pointing in the
%                   direction decoded at the closest neural turn within
%                   +/- opt.arrow_maxLag (grey dot if none), see
%                   getHandTurnDecodedDir. Neural turns with no such hand
%                   turn get no arrow.
%               With opt.show_turn_compass, an inset compass (corner
%               opt.compass_corner of the panel) points in the direction
%               decoded at the last neural turn (data.neural_turnId_singleTrial);
%               it is refreshed at every neural turn and holds its direction
%               in between. The compass ring has the colors of the manifold
%               (data.cmap2), placed at the hand-space direction each color
%               encodes (0 deg = +x, 90 deg = +y), so the needle points in
%               the physical direction.
%               opt.decodedDir_display chooses how the decoded direction is
%               shown on the hand panel:
%               'turns'   -> compass and arrows updated at the neural turns
%                            (as above, with opt.show_turn_compass and
%                            opt.show_turn_arrows)
%               'current' -> no compass and no pinned arrows; one arrow at
%                            the current hand position, pointing in the
%                            direction decoded from the current neural state
%                            (data.neural_dir: projection on the manifold),
%                            colored like the manifold, updated at every frame
% - top right : neural state in the prep subspace, its path since the last
%               target, neural turns, and
%               opt.decoder = 'manifold' -> the IC manifold (colored by
%                   angle); decoded direction = angle of the closest manifold
%                   point (data.neural_dir); inset: decoded direction (arrow
%                   length = distance to the manifold center / manifold radius)
%               opt.decoder = 'IC' -> no manifold: the condition-averaged
%                   ICs of the center-out movement (dots) and, in the
%                   background, the direction decoded at every point of the
%                   plane (color = direction, fading to white as the norm
%                   decreases if opt.IC_mapNorm). Decoded direction = vote of
%                   the ICs weighted by inverse distance (getNeuralDirection
%                   'IC', decodeDirIC): a direction and a norm (1 at an IC,
%                   ~0 far from all of them). The norm scales all the arrows
%                   (pinned arrows, current-position arrow, compass needle,
%                   inset arrow).
%               Everything that shows the decoded direction (arrows,
%               compass, inset, decoded trace of the bottom-left panel)
%               uses the chosen decoder.
% - bottom    : bottomPanels = 'raster' -> hand vs decoded direction over
%               time, and raster of the most modulated units around t
%               bottomPanels = 'pc34'   -> projections on PC3 and PC4
% At the end of every trial, nFlashFrames frames show the whole trial path
% (hand and neural, from the central target offset) with all its turns
% and arrows.
% Trials are grouped in blocks of nTrialPerBlock trials, one video per block,
% saved in figs/<session>/neural/ (if savefig); '_turnArrows' and
% '_turnCompass' are added to the name of the videos with the turn arrows /
% the compass.
%
% Speed: the figure of a trial is drawn once (targets, manifold, time
% courses...); every frame only moves the objects that change (positions,
% paths, turns, arrows, compass, time cursor, raster) and is written to the
% video file right away (frames are not kept in memory).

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
nFlashFrames = 10;           % frames added at the end of each trial showing the whole trial path with all its arrows (10 = 1 s at 10 frames/s; 0 = none)
nClust2keep = 50;            % # units shown in the raster
renderer = 'opengl';         % 'opengl' (fast) or 'painters' (the previous setting, slow)

opt.show_decoded_dir = 1;    % inset with the decoded direction
opt.show_decoded_state = 0;  % closest manifold point to the neural state
opt.show_neural_turns = 1;
opt.show_hand_turns = 1;
opt.show_eye = 0;
opt.show_saccades = 0;
opt.alpha_val = 0.5;         % transparency of the paths
opt.show_turn_arrows = 1;    % arrows on the hand path, pointing to the decoded direction
opt.arrow_anchor = 'neural'; % 'neural': at every neural turn (as the compass); 'hand': at hand turns
opt.arrow_maxLag = 0.2;      % s, ('hand' only) max lag between the hand turn and the neural turn used
opt.arrow_minSpeed = 5;      % cm/s, ('hand' only) one arrow per dip of hand speed between movements (0 = all hand turns)
opt.arrow_length = 1;        % cm
opt.show_turn_compass = 1;   % inset compass on the hand panel: direction decoded at the last neural turn
opt.compass_corner = 'NE';   % corner of the hand panel for the compass: 'NE', 'NW', 'SE' or 'SW'
opt.decodedDir_display = 'turns'; % 'turns': compass + arrows at neural turns; 'current': arrow at the current hand position (decoded direction at every frame)
opt.decoder = 'manifold';    % 'manifold': closest manifold point; 'IC': inverse-distance weighted vote of the center-out ICs (direction + norm)
opt.IC_power = 2;            % ('IC') exponent of the inverse-distance weights (larger = closest IC dominates more)
opt.IC_mapNorm = 1;          % ('IC') background map faded to white as the norm decreases (0: direction only)
visible = 'off';             % show every frame while rendering

switch opt.decodedDir_display
    case 'turns'
    case 'current' % replaces the compass and the turn arrows
        opt.show_turn_arrows = 0;
        opt.show_turn_compass = 0;
    otherwise
        error('opt.decodedDir_display must be ''turns'' or ''current''.')
end
if strcmp(opt.decoder, 'IC')
    opt.show_decoded_state = 0; % no manifold point to show
end

%% Render every session
for iSession = 1:length(sessions)
    session = sessions{iSession};
    data = loadSession(session, 'gpfa');
    data = getNeuralTurns(data); % temporary: recompute with the latest version
    data = setDecoder(data, opt); % data.dec_dir, data.dec_norm
    if opt.show_turn_arrows && strcmp(opt.arrow_anchor, 'hand')
        tmp = data;
        tmp.neural_dir = data.dec_dir; % decoded direction of the chosen decoder
        tmp = getHandTurnDecodedDir(tmp, opt.arrow_maxLag, opt.arrow_minSpeed);
        data.handTurnDir = tmp.handTurnDir;
    end
    data = initFigureOutput(data, session, 'neural', savefig);
    ses = sessionInfo(data, opt, bottomPanels, nClust2keep);

    blocks = 0:nTrialPerBlock:data.nTrial;
    if blocks(end) < data.nTrial
        blocks = [blocks data.nTrial];
    end

    for iBlock = blocksToRender
        trials = (blocks(iBlock)+1):blocks(iBlock+1);

        % video file of the block, written frame by frame
        writerObj = [];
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
            if strcmp(opt.decodedDir_display, 'current')
                name = [name '_currentDirArrow'];
            end
            if strcmp(opt.decoder, 'IC')
                name = [name '_ICdecoder'];
            end
            writerObj = VideoWriter([data.savepath 'video_neuralTraj_prepSubspace_' name '_trial_' ...
                num2str(trials(1)) 'to' num2str(trials(end))], vid_extension);
            writerObj.FrameRate = nFramePerSec;
            open(writerObj);
        end

        for iTrial = trials
            disp(['Processing ' session ' : trial #' num2str(iTrial)])
            tr = trialInfo(data, opt, ses, iTrial);
            [f, g] = initTrialFigure(data, opt, ses, tr, bottomPanels, nFramePerSec, visible, renderer);
            nFrame = length(tr.tt_all);
            for iFrame = 1:nFrame + nFlashFrames
                % last nFlashFrames frames: the last time point, with the whole trial path
                isFlash = iFrame > nFrame;
                fr = frameInfo(data, tr, tr.tt_all(min(iFrame, nFrame)), isFlash);
                updateFrame(data, opt, ses, tr, fr, g)
                drawnow
                if ~isempty(writerObj)
                    writeVideo(writerObj, getframe(f));
                end
            end
            close(f);
        end

        if ~isempty(writerObj)
            close(writerObj);
            disp(['Saved video for ' session ' : trial ' num2str(trials(1)) ' to ' num2str(trials(end))])
        end
    end
end

disp('Done.')

%% Local functions

% ---------------------------------------------------------------- set up

function data = setDecoder(data, opt)
% Decoded direction used everywhere in the video: data.dec_dir [nTime x
% nTrial] (deg) and data.dec_norm (norm of the decoded vector; 1 for the
% manifold decoder, which has no norm)
    switch opt.decoder
        case 'manifold'
            data.dec_dir = data.neural_dir;
            data.dec_norm = ones(size(data.neural_dir));
        case 'IC'
            data = getNeuralDirection(data, 'IC', 'Power', opt.IC_power);
            data.dec_dir = data.neural_dirIC;
            data.dec_norm = data.neural_dirIC_norm;
        otherwise
            error('opt.decoder must be ''manifold'' or ''IC''.')
    end
end

function c = dirColor(data, dir)
% Color of a direction (deg), as on the manifold (data.cmap2, 1 per deg)
    c = data.cmap2(mod(round(dir), 360) + 1, :);
end

function ses = sessionInfo(data, opt, bottomPanels, nClust2keep)
% Quantities that are constant within the session
    % manifold center and radius (decoded-direction inset)
    % (polyshape warns when it simplifies the manifold outline: silenced here only)
    warnState = warning('off', 'MATLAB:polyshape:repairedBySimplify');
    poly_manifold = polyshape(data.manifold);
    warning(warnState);
    ses.centroid_manifold = mean(poly_manifold.Vertices);
    [~, ses.radius_manifold] = dsearchn(data.manifold, ses.centroid_manifold);
    ses.nClust2keep = nClust2keep;
    % neural panel limits, and the map of decoded directions of the IC decoder
    ses.neuralLim = neuralLimits(data);
    if strcmp(opt.decoder, 'IC')
        ses.icMap = decodedDirMap(data, opt, ses.neuralLim);
    end
    if strcmp(bottomPanels, 'raster')
        ses.clust2keep = topModulatedUnits(data, nClust2keep);
    end
end

function tr = trialInfo(data, opt, ses, iTrial)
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
    tr.t_saccades = tr.t_saccades(:);
    tr.iTarg_saccades = zeros(length(tr.t_saccades), 1); % 0 = after the last target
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

    % Hand and neural positions (hand relative to the central target)
    tr.hx = data.hand_x(iTrial, :) - data.target_x(1);
    tr.hy = data.hand_y(iTrial, :) - data.target_y(1);
    tr.state = data.proj2D_singletrial_state(:, :, iTrial); % time x 2
    if opt.show_eye || opt.show_saccades
        tr.eye_x = data.eye_x(iTrial, :) - data.target_x(1);
        tr.eye_y = data.eye_y(iTrial, :) - data.target_y(1);
    end
    tr.target_seq = data.target_seq(iTrial, :);

    % Turns: times (neural_t frame) and positions
    tr.handTurn_t = data.neural_t(data.hand_turnId_singleTrial(iTrial, :));
    ind = findIndices(tr.handTurn_t, data.behav_t);
    tr.handTurn_xy = [tr.hx(ind)' tr.hy(ind)'];
    ind = find(data.neural_turnId_singleTrial(iTrial, :));
    tr.neuralTurn_t = data.neural_t(ind);
    tr.neuralTurn_xy = tr.state(ind, :);

    % Compass: neural turns from the first frame on, and their decoded direction
    ind = find(data.neural_turnId_singleTrial(iTrial, :) & data.neural_t' >= tr.tt_all(1));
    tr.compass_t = data.neural_t(ind);
    tr.compass_dir = data.dec_dir(ind, iTrial);
    tr.compass_norm = data.dec_norm(ind, iTrial);

    % Arrows on the hand path: time they appear, position, direction (NaN = grey dot)
    tr.arrows = struct('t', [], 'x', [], 'y', [], 'dir', [], 'norm', []);
    if opt.show_turn_arrows
        switch opt.arrow_anchor
            case 'neural' % at every neural turn of the compass, hand position at that time
                ind = findIndices(tr.compass_t, data.behav_t);
                tr.arrows.t = tr.compass_t(:);
                tr.arrows.x = tr.hx(ind)';
                tr.arrows.y = tr.hy(ind)';
                tr.arrows.dir = tr.compass_dir(:);
                tr.arrows.norm = tr.compass_norm(:);
            case 'hand'   % at the hand turns, direction of the closest neural turn
                h = data.handTurnDir;
                k = h.trial == iTrial;
                tr.arrows.t = h.t_hand(k);
                tr.arrows.x = h.x(k) - data.target_x(1);
                tr.arrows.y = h.y(k) - data.target_y(1);
                tr.arrows.dir = h.decoded_dir(k);
                tr.arrows.norm = ones(sum(k), 1);
                t_neural = h.t_neural(k);
                ok = ~isnan(t_neural);
                tr.arrows.norm(ok) = data.dec_norm(findIndices(t_neural(ok), data.neural_t), iTrial);
            otherwise
                error('opt.arrow_anchor must be ''neural'' or ''hand''.')
        end
    end

    % Raster: spikes of the top modulated units over the whole trial (+/- 0.5 s),
    % in the trial clock
    if isfield(ses, 'clust2keep')
        t0 = data.targoff_times(iTrial, 1);
        keep = data.spike_times.m > t0 + tr.tt_all(1) - 0.5 & data.spike_times.m < t0 + tr.tt_all(end) + 0.5;
        [isTop, iUnit] = ismember(data.spike_clust.m(keep), ses.clust2keep);
        spike_t = data.spike_times.m(keep) - t0;
        tr.spike_t = spike_t(isTop);
        tr.spike_unit = iUnit(isTop);
    end
end

function fr = frameInfo(data, tr, tt, isFlash)
% Indices of the current time tt, and start of the paths shown at tt
% (fr.t_pathStart): the offset of the previous target, or with isFlash the
% offset of the central target (whole trial path). Hand / neural paths,
% turns and arrows are shown from fr.t_pathStart to tt (fr.hasPath false:
% no path, before the central target offset).
    fr.tt = tt;
    fr.isFlash = isFlash;
    fr.ind_behav_t = findIndex(tt, data.behav_t);
    fr.ind_neural_t = findIndex(tt, data.neural_t);
    fr.iTarg = find(tt < tr.targ_times, 1); % current target
    if isempty(fr.iTarg)
        fr.iTarg = data.nMove+1;
    end
    fr.hasPath = fr.iTarg > 1 || isFlash;
    if isFlash
        fr.t_pathStart = tr.targ_times(1);
    elseif fr.iTarg > 1
        fr.t_pathStart = tr.targ_times(fr.iTarg-1);
    else
        fr.t_pathStart = nan;
    end
    if fr.hasPath
        fr.ind_behav_t_prev_targ = findIndex(fr.t_pathStart, data.behav_t);
        fr.ind_neural_t_prev_targ = findIndex(fr.t_pathStart, data.neural_t);
    end
end

% ------------------------------------------- figure of a trial (drawn once)

function [f, g] = initTrialFigure(data, opt, ses, tr, bottomPanels, nFramePerSec, visible, renderer)
% Draw everything that does not change during the trial and create the
% objects that are updated at every frame (handles in g)
    f = figure('Visible', visible, 'Color', 'w', 'Renderer', renderer);

    g.axBehav = subplot(2, 2, 1);
    g = initBehaviorPanel(data, opt, tr, g);
    g.axNeural = subplot(2, 2, 2);
    g = initNeuralPanel(data, opt, ses, tr, g);
    switch bottomPanels
        case 'raster'
            g.dirCursor = initDirectionPanel(data, tr);
            g = initRasterPanel(ses, g);
        case 'pc34'
            g.pcCursor(1) = initPCPanel(data, tr, 3);
            g.pcCursor(2) = initPCPanel(data, tr, 4);
    end
    g = initAnnotations(data, tr, nFramePerSec, g);
    % insets last, so that no subplot call deletes them
    if opt.show_decoded_dir
        g = initDecodedDirInset(data, g);
    end
    if opt.show_turn_compass
        g = initTurnCompass(data, opt, g);
    end
end

function g = initBehaviorPanel(data, opt, tr, g)
% Targets (outline; shading switched on while the target is on), arrows
% (hidden until they appear) and the moving objects
    th = 0:pi/50:2*pi;
    nTarg = size(data.header.target, 2);
    for iTarg = 1:nTarg
        r = data.target_rlogic(iTarg);
        xunit = r*cos(th) + data.target_x(iTarg) - data.target_x(1);
        yunit = r*sin(th) + data.target_y(iTarg) - data.target_y(1);
        plot(xunit, yunit, 'k');
        hold on
        g.targFill(iTarg) = fill(xunit, yunit, 'k', 'FaceAlpha', 0.2, 'Visible', 'off');
        hold on
    end

    g.handPath = plot(nan, nan, '-', 'color', [tr.color opt.alpha_val], 'LineWidth', 1.5);
    g.handTurns = plot(nan, nan, 'k.', 'MarkerSize', 10, 'LineStyle', 'none');
    g.eye = scatter(nan, nan, 60, [0 0 0], 'Marker', '+', 'Visible', onOff(opt.show_eye));
    g.handSacc = scatter(nan, nan, 60, [0 0 0], 'Marker', 'x', 'Visible', onOff(opt.show_saccades));

    a = tr.arrows;
    g.arrowDot = gobjects(length(a.t), 1);
    g.arrow = gobjects(length(a.t), 1);
    for k = 1:length(a.t)
        if isnan(a.dir(k))
            g.arrowDot(k) = plot(a.x(k), a.y(k), '.', 'Color', [0.6 0.6 0.6], 'MarkerSize', 12, 'Visible', 'off');
        else
            color = dirColor(data, a.dir(k));
            L = opt.arrow_length*a.norm(k); % norm: 1 for the manifold decoder
            g.arrowDot(k) = plot(a.x(k), a.y(k), '.', 'Color', color, 'MarkerSize', 12, 'Visible', 'off');
            g.arrow(k) = quiver(a.x(k), a.y(k), L*cosd(a.dir(k)), L*sind(a.dir(k)), ...
                0, 'Color', color, 'LineWidth', 2, 'MaxHeadSize', 0.8, 'Visible', 'off');
        end
        hold on
    end

    g.hand = scatter(nan, nan, 60, tr.color, 'Marker', 'o', 'MarkerFaceColor', 'w', 'LineWidth', 1);
    if strcmp(opt.decodedDir_display, 'current') % arrow at the current hand position
        g.currentArrow = quiver(0, 0, 0, 0, 0, 'Color', 'k', 'LineWidth', 2.5, 'MaxHeadSize', 0.8, 'Visible', 'off');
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

function g = initNeuralPanel(data, opt, ses, tr, g)
% IC manifold colored by angle ('manifold' decoder) or map of the decoded
% directions and ICs ('IC' decoder), axes, and the moving objects
    switch opt.decoder
        case 'manifold'
            scatter(data.manifold(:, 1), data.manifold(:, 2), 10, data.cmap2, 'filled')
            hold on
        case 'IC'
            m = ses.icMap;
            image(m.x, m.y, m.img);
            set(gca, 'YDir', 'normal')
            hold on
            scatter(data.dirIC.IC(:, 1), data.dirIC.IC(:, 2), 50, dirColor(data, data.dirIC.IC_dir), 'filled', ...
                'MarkerEdgeColor', 'k', 'LineWidth', 1)
            hold on
    end
    plot(-10:0.1:10, zeros(size(-10:0.1:10)), 'k-', 'linewidth', 0.5)
    hold on
    plot(zeros(size(-10:0.1:10)), -10:0.1:10, 'k-', 'linewidth', 0.5)
    hold on
    g.neuralPath = plot(nan, nan, '-', 'color', [tr.color opt.alpha_val], 'LineWidth', 1.5);
    g.neuralTurns = plot(nan, nan, 'k.', 'MarkerSize', 10, 'LineStyle', 'none');
    g.neuralSacc = scatter(nan, nan, 30, [0 0 0], 'Marker', 'x', 'Visible', onOff(opt.show_saccades));
    g.decodedState = scatter(nan, nan, 10, [0 0 0], 'filled', 'MarkerEdgeColor', 'k', 'LineWidth', 1.5, ...
        'Visible', onOff(opt.show_decoded_state));
    g.neuralState = scatter(nan, nan, 60, tr.color, 'Marker', 'o', 'MarkerFaceColor', tr.color);

    axis(ses.neuralLim)
    xlabel('PC 1')
    ylabel('PC 2')
    if strcmp(opt.decoder, 'IC')
        title(sprintf('Neural (IC decoder, power %g)', opt.IC_power))
    else
        title('Neural')
    end
    set(gca, 'TickDir', 'out');
    set(gca, 'box', 'off')
end

function cursor = initDirectionPanel(data, tr)
% Actual hand direction and decoded (neural) direction over the trial;
% returns the time cursor (moved by updateFrame)
    subplot(2, 2, 3);
    ind_behav = 1:findIndex(tr.t_max, data.behav_t);
    ind_neural = 1:findIndex(tr.t_max, data.neural_t);
    plot(data.behav_t(ind_behav), wrapTo360(data.hand_dir(tr.iTrial, ind_behav)), 'k-')
    hold on
    plot(data.neural_t(ind_neural), wrapTo360(data.dec_dir(ind_neural, tr.iTrial)), 'k:')
    hold on
    cursor = xline(tr.tt_all(1), 'k-', 'linewidth', 4, 'alpha', 0.2);
    hold on
    lgd = legend('Actual', 'Decoded', 'AutoUpdate', 'off');
    fontsize(lgd, 6, 'points')
    set(lgd, 'position', [0.42 0.47 0.1 0.05])
    xlabel('Time since trial start (s)')
    ylabel('Hand direction (deg)')
    axis([data.behav_t(1) tr.t_max 0 360])
    set(gca, 'TickDir', 'out');
    set(gca, 'box', 'off')
    yticks(0:90:360)
end

function g = initRasterPanel(ses, g)
% Raster axes of the top modulated units (spikes within +/-500 ms of t)
    subplot(2, 2, 4);
    g.raster = plot(nan, nan, 'k.', 'MarkerSize', 1);
    hold on
    xline(0, 'k-', 'linewidth', 4, 'alpha', 0.2)
    ylim([0 ses.nClust2keep])
    xlim([-0.5 0.5])
    set(gca, 'TickDir', 'out', 'box', 'off', 'xcolor', 'none')
    g.rasterLabel = xlabel(' ', 'Color', [0 0 0], 'Visible', 'on'); % visible although the x axis is hidden
    ylabel('Top modulated neurons')
end

function cursor = initPCPanel(data, tr, iPC)
% Projection of the neural trajectory on PC iPC (3 -> bottom left, 4 ->
% bottom right); returns the time cursor
    subplot(2, 2, iPC);
    ind_neural = 1:findIndex(tr.t_max, data.neural_t);
    plot(data.neural_t(ind_neural), data.projPCs_singletrial_state(ind_neural, iPC, tr.iTrial), 'k-')
    hold on
    cursor = xline(tr.tt_all(1), 'k-', 'linewidth', 4, 'alpha', 0.2);
    hold on
    xlabel('Time since trial start (s)')
    ylabel(['PC' num2str(iPC) ' (a.u.)'])
    xlim([data.behav_t(1) tr.t_max])
    set(gca, 'TickDir', 'out');
    set(gca, 'box', 'off')
end

function g = initAnnotations(data, tr, nFramePerSec, g)
% Session, trial, slow-down factor (fixed) and time relative to the
% current target (updated at every frame)
    a = annotation('textbox', [0,0,1,1], 'string', data.fname, 'LineStyle','none');
    set(a, 'FontSize', 8);
    a = annotation('textbox', [0.92,1,0,0], 'string', ['Trial ' num2str(tr.iTrial)], ...
        'FitBoxToText', 'on', 'HorizontalAlignment', 'left', 'LineStyle','none');
    set(a, 'FontSize', 10);
    a = annotation('textbox', [0,0.04,0,0], 'string', ['Slowed x' num2str(round(1000/(nFramePerSec*20)))], ...
        'FitBoxToText', 'on', 'HorizontalAlignment', 'left', 'LineStyle','none');
    set(a, 'FontSize', 8);
    g.targText = annotation('textbox', [0.5,1,0,0], 'string', ' ', ...
        'FitBoxToText', 'on', 'HorizontalAlignment', 'center', 'LineStyle','none');
    set(g.targText, 'FontSize', 10, 'FontWeight', 'bold');
end

function g = initDecodedDirInset(data, g)
% Inset: ring of the manifold colors and the decoded-direction arrow
    axes('Position', [.8 .85 .1 .1]);
    scatter(cos(deg2rad(0:359)), sin(deg2rad(0:359)), 5, data.cmap2)
    hold on
    axis([-1.4 1.4 -1.1 1.1])
    g.decodedDir = quiver(0, 0, 0, 0, 'k', 'LineWidth', 1.5);
    axis off;
end

function g = initTurnCompass(data, opt, g)
% Inset compass in a corner of the hand panel (opt.compass_corner): ring of
% the manifold colors at the hand-space angle they encode (color of angle a =
% data.cmap2(a+1, :), drawn at angle a), a black circle around it, and the
% needle (updated at every frame)
    pos = get(g.axBehav, 'Position');
    w = 0.22*pos(3); h = 0.26*pos(4);
    x = pos(1) + any(opt.compass_corner == 'E')*(pos(3) - w);
    y = pos(2) + any(opt.compass_corner == 'N')*(pos(4) - h);
    axes('Position', [x, y, w, h]);
    angles = 0:359;
    scatter(cosd(angles), sind(angles), 6, data.cmap2, 'filled')
    hold on
    plot(1.15*cosd(angles), 1.15*sind(angles), 'k-', 'LineWidth', 1.5)
    plot(0, 0, 'k.', 'MarkerSize', 8)
    g.compassNeedle = quiver(0, 0, 1, 0, 0, 'Color', 'k', 'LineWidth', 3, 'MaxHeadSize', 0.6, 'Visible', 'off');
    g.compassTitle = title('no neural turn yet', 'FontSize', 7, 'FontWeight', 'normal');
    axis equal
    axis([-1.25 1.25 -1.25 1.25])
    axis off
end

% ---------------------------------------------------- update at every frame

function updateFrame(data, opt, ses, tr, fr, g)
% Move the objects that change at time fr.tt
    updateBehaviorPanel(data, opt, tr, fr, g)
    updateNeuralPanel(data, opt, tr, fr, g)
    updateTargetText(tr, fr, g)
    if isfield(g, 'decodedDir')
        updateDecodedDirInset(data, opt, ses, tr, fr, g)
    end
    if isfield(g, 'compassNeedle')
        updateTurnCompass(data, tr, fr, g)
    end
    if isfield(g, 'raster')
        set(g.dirCursor, 'Value', fr.tt)
        inWin = tr.spike_t > fr.tt - 0.5 & tr.spike_t < fr.tt + 0.5;
        set(g.raster, 'XData', tr.spike_t(inWin) - fr.tt, 'YData', tr.spike_unit(inWin))
        if fr.tt >= 0, time_sgn = '+'; else, time_sgn = '-'; end
        set(g.rasterLabel, 'String', ['Time since trial start : t = ' time_sgn sprintf('%0.2f', abs(fr.tt)) ' s'])
    end
    if isfield(g, 'pcCursor')
        set(g.pcCursor, 'Value', fr.tt)
    end
end

function updateBehaviorPanel(data, opt, tr, fr, g)
% Hand (filled after movement onset), hand path and turns since the last
% target, eye and saccades, targets that are on, arrows that appeared
    iTarg = fr.iTarg; tt = fr.tt;

    isMoving = (iTarg > 1 && length(tr.move_times) > 1 && tt >= tr.move_times(iTarg-1)) || (iTarg > 1 && tt >= tr.move_times(1));
    if isMoving
        faceColor = tr.color;
    else
        faceColor = 'w';
    end
    set(g.hand, 'XData', tr.hx(fr.ind_behav_t), 'YData', tr.hy(fr.ind_behav_t), 'MarkerFaceColor', faceColor)

    % hand path since the last target (every 20 ms) and hand turns
    [px, py, kx, ky] = deal(nan);
    if fr.hasPath && fr.ind_behav_t >= fr.ind_behav_t_prev_targ
        ind = fr.ind_behav_t_prev_targ:20:fr.ind_behav_t;
        px = tr.hx(ind); py = tr.hy(ind);
        if opt.show_hand_turns
            k = tt >= tr.handTurn_t & tr.handTurn_t >= fr.t_pathStart;
            if any(k)
                kx = tr.handTurn_xy(k, 1); ky = tr.handTurn_xy(k, 2);
            end
        end
    end
    set(g.handPath, 'XData', px, 'YData', py)
    set(g.handTurns, 'XData', kx, 'YData', ky)

    if opt.show_eye
        set(g.eye, 'XData', tr.eye_x(fr.ind_behav_t), 'YData', tr.eye_y(fr.ind_behav_t))
    end
    if opt.show_saccades
        k = tr.iTarg_saccades == iTarg & tr.t_saccades <= tt;
        ind = findIndices(tr.t_saccades(k), data.behav_t);
        set(g.handSacc, 'XData', tr.eye_x(ind), 'YData', tr.eye_y(ind))
    end

    % targets displayed at time tt
    list_targon = tr.target_seq(tt >= tr.targon_times & tt < tr.targoff_times);
    for iTarg_ = 1:length(g.targFill)
        set(g.targFill(iTarg_), 'Visible', onOff(ismember(iTarg_, list_targon)))
    end

    % arrow at the current hand position, pointing to the direction decoded
    % from the current neural state (length scaled by the norm with the IC decoder)
    if isfield(g, 'currentArrow')
        dir = data.dec_dir(fr.ind_neural_t, tr.iTrial);
        L = opt.arrow_length*data.dec_norm(fr.ind_neural_t, tr.iTrial);
        if isnan(dir) || isnan(tr.hx(fr.ind_behav_t))
            set(g.currentArrow, 'Visible', 'off')
        else
            set(g.currentArrow, 'XData', tr.hx(fr.ind_behav_t), 'YData', tr.hy(fr.ind_behav_t), ...
                'UData', L*cosd(dir), 'VData', L*sind(dir), 'Color', dirColor(data, dir), 'Visible', 'on')
        end
    end

    % arrows on the visible part of the hand path (from fr.t_pathStart to tt)
    for k = 1:length(tr.arrows.t)
        isOn = onOff(fr.hasPath && tr.arrows.t(k) >= fr.t_pathStart && tr.arrows.t(k) <= tt);
        set(g.arrowDot(k), 'Visible', isOn)
        if ~isnan(tr.arrows.dir(k))
            set(g.arrow(k), 'Visible', isOn)
        end
    end
end

function updateNeuralPanel(data, opt, tr, fr, g)
% Neural state, its path and turns since the last target, saccades and
% the decoded manifold point
    iTarg = fr.iTarg; tt = fr.tt;
    set(g.neuralState, 'XData', tr.state(fr.ind_neural_t, 1), 'YData', tr.state(fr.ind_neural_t, 2))

    [px, py, kx, ky] = deal(nan);
    if fr.hasPath && fr.ind_neural_t > fr.ind_neural_t_prev_targ
        ind = (fr.ind_neural_t_prev_targ+1):fr.ind_neural_t;
        px = tr.state(ind, 1); py = tr.state(ind, 2);
        if opt.show_neural_turns
            k = tt >= tr.neuralTurn_t & tr.neuralTurn_t >= fr.t_pathStart;
            if any(k)
                kx = tr.neuralTurn_xy(k, 1); ky = tr.neuralTurn_xy(k, 2);
            end
        end
    end
    set(g.neuralPath, 'XData', px, 'YData', py)
    set(g.neuralTurns, 'XData', kx, 'YData', ky)

    if opt.show_saccades
        k = tr.iTarg_saccades == iTarg & tr.t_saccades <= tt;
        ind = findIndices(tr.t_saccades(k), data.neural_t);
        set(g.neuralSacc, 'XData', tr.state(ind, 1), 'YData', tr.state(ind, 2))
    end
    if opt.show_decoded_state
        ind_manifold = data.neural_dir(fr.ind_neural_t, tr.iTrial) + 1; % closest manifold point
        set(g.decodedState, 'XData', data.manifold(ind_manifold, 1), 'YData', data.manifold(ind_manifold, 2), ...
            'CData', data.cmap2(ind_manifold, :))
    end
end

function updateTargetText(tr, fr, g)
% Time since the offset of the previous target
    if fr.iTarg > 1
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
    set(g.targText, 'String', ['Target ' num2str(iTarg) ' ' time_sgn ' ' sprintf('%0.2f', abs(t)) ' s'])
end

function updateDecodedDirInset(data, opt, ses, tr, fr, g)
% Arrow pointing to the decoded direction. Its length is the distance of the
% neural state to the manifold centroid / manifold radius ('manifold'
% decoder), or the norm of the decoded vector ('IC' decoder)
    dir = data.dec_dir(fr.ind_neural_t, tr.iTrial);
    switch opt.decoder
        case 'manifold'
            state = tr.state(fr.ind_neural_t, :);
            r = sqrt(sum((state - ses.centroid_manifold).^2, 2))/ses.radius_manifold;
        case 'IC'
            r = data.dec_norm(fr.ind_neural_t, tr.iTrial);
    end
    set(g.decodedDir, 'UData', r*cosd(dir), 'VData', r*sind(dir))
end

function updateTurnCompass(data, tr, fr, g)
% Needle: direction decoded at the last neural turn shown so far (from the
% first frame of the trial to tt); no needle before the first neural turn
    k = find(tr.compass_t <= fr.tt, 1, 'last');
    if ~isempty(k) && isnan(tr.compass_dir(k))
        set(g.compassNeedle, 'Visible', 'off')
        set(g.compassTitle, 'String', 'undefined direction at the last neural turn')
    elseif isempty(k)
        set(g.compassNeedle, 'Visible', 'off')
        set(g.compassTitle, 'String', 'no neural turn yet')
    else
        dir = tr.compass_dir(k);
        r = 0.85*tr.compass_norm(k); % norm: 1 for the manifold decoder
        set(g.compassNeedle, 'UData', r*cosd(dir), 'VData', r*sind(dir), ...
            'Color', dirColor(data, dir), 'Visible', 'on')
        if tr.compass_norm(k) < 1
            set(g.compassTitle, 'String', sprintf('%d deg (norm %.2f) at neural turn', round(dir), tr.compass_norm(k)))
        else
            set(g.compassTitle, 'String', sprintf('%d deg at neural turn', round(dir)))
        end
    end
end

% ----------------------------------------------------------------- helpers

function lim = neuralLimits(data)
% Axis limits of the neural panel: fixed per monkey (as before), otherwise
% the range of the single-trial states (1st-99th percentile) and of the
% ICs, with a 10% margin
    if strcmp(data.monkey, 'y')
        lim = [-2 2 -1 1];
    elseif strcmp(data.monkey, 'j')
        lim = [-0.6 0.6 -0.7 0.7];
    else
        x = reshape(data.proj2D_singletrial_state(:, 1, :), [], 1);
        y = reshape(data.proj2D_singletrial_state(:, 2, :), [], 1);
        x = [prctile(x, [1 99]) min(data.polygon_neural(:, 1)) max(data.polygon_neural(:, 1))];
        y = [prctile(y, [1 99]) min(data.polygon_neural(:, 2)) max(data.polygon_neural(:, 2))];
        lim = [min(x) max(x) min(y) max(y)];
        lim = lim + 0.1*[-1 1 0 0]*(lim(2) - lim(1)) + 0.1*[0 0 -1 1]*(lim(4) - lim(3));
    end
end

function m = decodedDirMap(data, opt, lim)
% Direction decoded by the IC decoder at every point of a grid covering the
% neural panel (200 x 200): RGB image with the color of the direction
% (data.cmap2), faded to white as the norm decreases (opt.IC_mapNorm)
    n = 200;
    m.x = linspace(lim(1), lim(2), n);
    m.y = linspace(lim(3), lim(4), n);
    [X, Y] = meshgrid(m.x, m.y);
    [dir, normDir] = decodeDirIC([X(:) Y(:)], data.dirIC.IC, data.dirIC.IC_dir, data.dirIC.power);
    rgb = dirColor(data, dir);
    if opt.IC_mapNorm
        rgb = 1 - normDir.*(1 - rgb); % white at norm 0, full color at norm 1
    end
    m.img = reshape(rgb, n, n, 3);
end

function s = onOff(tf)
% 'on' / 'off' from a logical
    if tf
        s = 'on';
    else
        s = 'off';
    end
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
