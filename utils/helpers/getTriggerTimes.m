function trigger_t = getTriggerTimes(data, alignment, iMove, timeRef)
%GETTRIGGERTIMES time of the event used to align movement #iMove on every
% trial: either the onset of the target (go cue) or the movement onset.
%
% trigger_t = getTriggerTimes(data, alignment, iMove, timeRef)
% - alignment : 'alignedTarg' -> onset of target #iMove+1
%               'alignedMove' -> movement onset = target onset + RT
% - iMove     : constrained movement number (1..data.nMove)
% - timeRef   : 'trial'   -> times relative to the trial start event
%                            (uses data.targon_t, same clock as behav_t/neural_t)
%               'session' -> times relative to the session start
%                            (uses data.targon_times, same clock as spike times)
% - trigger_t : [nTrial x 1], NaN when the RT could not be computed

    switch timeRef
        case 'trial'
            targon = data.targon_t(:, iMove+1);
        case 'session'
            targon = data.targon_times(:, iMove+1);
        otherwise
            error('timeRef must be ''trial'' or ''session''.')
    end

    switch alignment
        case 'alignedTarg'
            trigger_t = targon;
        case 'alignedMove'
            trigger_t = targon + data.RT(:, iMove);
        otherwise
            error('alignment must be ''alignedTarg'' or ''alignedMove''.')
    end

end
