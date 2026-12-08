function data = getHandSpeedPhase(data)
%GETHANDSPEEDPHASE phase of the hand speed cycle at every time point:
% 0 at a hand speed minimum (hand turn), pi at a hand speed maximum.
%
% data = getHandSpeedPhase(data)
%
% On every trial, the hand speed minima (data.hand_turnId_singleTrial) and
% maxima (data.hand_vel_peakId_singleTrial) alternate in time. The phase
% increases linearly in time from 0 at a minimum to pi at the next maximum
% (acceleration, pi/2 half-way), and from pi at a maximum to 2*pi at the
% next minimum (deceleration, 3*pi/2 half-way). Before the first extremum
% and after the last one of the trial, the phase is NaN. Consecutive
% extrema of the same kind (possible around NaN samples of the hand
% speed) are reduced to the first one.
%
% REQUIRES: data.hand_turnId_singleTrial, data.hand_vel_peakId_singleTrial
%           (see getNeuralTurns), data.neural_t
% ADDS data.handPhase : [nTrial x nTimeNeural] phase (rad, 0 to 2*pi) on
%                       the neural_t time base

    nTime = length(data.neural_t);
    data.handPhase = nan(data.nTrial, nTime);
    for iTrial = 1:data.nTrial
        ind_min = find(data.hand_turnId_singleTrial(iTrial, :));
        ind_max = find(data.hand_vel_peakId_singleTrial(iTrial, :));

        % extrema in time order, with their phase (0 = min, pi = max)
        [ind_ext, order] = sort([ind_min ind_max]);
        isMax = [false(size(ind_min)) true(size(ind_max))];
        isMax = isMax(order);
        keep = [true, diff(isMax) ~= 0]; % alternate min / max
        ind_ext = ind_ext(keep);
        isMax = isMax(keep);

        % linear phase between consecutive extrema
        for k = 1:length(ind_ext)-1
            i1 = ind_ext(k); i2 = ind_ext(k+1);
            phase0 = pi*isMax(k); % 0 after a minimum, pi after a maximum
            data.handPhase(iTrial, i1:i2-1) = phase0 + pi*((i1:i2-1) - i1)/(i2 - i1);
        end
        if ~isempty(ind_ext)
            data.handPhase(iTrial, ind_ext(end)) = pi*isMax(end);
        end
    end

end
