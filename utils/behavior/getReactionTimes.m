function data = getReactionTimes(data, method)
%GETREACTIONTIMES reaction time and movement onset of every constrained
% movement (one per peripheral target onset).
%
% data = getReactionTimes(data)
% data = getReactionTimes(data, method)
% - method : how the movement onset is detected (default 'accelPeak')
%   'accelPeak' : last hand-speed trough before the acceleration peak
%                 (the acceleration peak itself precedes the speed peak)
%   'velPeak'   : last hand-speed trough at least 160 ms before the speed peak
%
% For movement #iMove, the search window spans from 100 ms before the
% onset of target #iMove+1 (the go cue) to the time that target is reached.
%
% REQUIRES: data.hand_vel, data.hand_accel, data.behav_t, data.targon_t,
%           data.targreached_t, data.nMove
% ADDS ([nTrial x nMove], NaN when no onset is found):
% - RT         : reaction time (s), movement onset - target onset
% - move_t     : movement onset (s, relative to the trial start event)
% - maxVel_t   : time of peak hand speed
% - maxAccel_t : time of peak hand acceleration preceding the speed peak
%
% See also plotReactionTimes to visualize the result.

    if nargin < 2
        method = 'accelPeak';
    end
    switch method
        case 'accelPeak'
            minLag = 0;   % ms between speed trough and acceleration peak
        case 'velPeak'
            minLag = 160; % ms between speed trough and speed peak
        otherwise
            error('Unknown method ''%s''.', method)
    end

    buffer_preGo = 0.1;     % s, start searching before the go cue
    buffer_postReached = 0; % s, stop searching after the target is reached

    data.RT = nan(data.nTrial, data.nMove);
    data.move_t = nan(data.nTrial, data.nMove);
    data.maxVel_t = nan(data.nTrial, data.nMove);
    data.maxAccel_t = nan(data.nTrial, data.nMove);

    for iTrial = 1:data.nTrial
        for iMove = 1:data.nMove
            t_targon = data.targon_t(iTrial, iMove+1); % go cue
            ind_start = findIndex(t_targon - buffer_preGo, data.behav_t);
            ind_stop = findIndex(data.targreached_t(iTrial, iMove+1) + buffer_postReached, data.behav_t);
            vel = data.hand_vel(iTrial, :);

            % Peak speed, and peak acceleration preceding it (relative
            % indices within the search window, 1 = ind_start)
            [~, ind_vel_max] = max(vel(ind_start:ind_stop));
            [~, ind_accel_max] = max(data.hand_accel(iTrial, ind_start:(ind_start+ind_vel_max-1)));

            % Last speed trough at least minLag samples before the reference peak
            switch method
                case 'accelPeak', ind_ref = ind_accel_max;
                case 'velPeak',   ind_ref = ind_vel_max;
            end
            if isempty(ind_ref) || ind_ref <= 2
                continue
            end
            [~, ind_troughs] = findpeaks(-vel(ind_start + (0:ind_ref)));
            ind_trough = ind_troughs(find(ind_ref - ind_troughs > minLag, 1, 'last'));
            if isempty(ind_trough)
                continue
            end

            data.move_t(iTrial, iMove) = data.behav_t(ind_start + ind_trough - 1);
            data.RT(iTrial, iMove) = data.move_t(iTrial, iMove) - t_targon;
            data.maxVel_t(iTrial, iMove) = data.behav_t(ind_start + ind_vel_max - 1);
            data.maxAccel_t(iTrial, iMove) = data.behav_t(ind_start + ind_accel_max - 1);
        end
    end

end
