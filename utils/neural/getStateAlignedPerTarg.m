function data = getStateAlignedPerTarg(data, alignment, win)
%GETSTATEALIGNEDPERTARG neural state (in the prep subspace) and behavior
% around every constrained movement, aligned on target or movement onset.
%
% data = getStateAlignedPerTarg(data, alignment, win)
% - alignment : 'alignedTarg' (target onset) or 'alignedMove' (movement onset)
% - win       : [1 x 2] window (in s) around the alignment event
%
% Every time point is sampled at the neural resolution (neural_wbin) and
% taken from the closest neural / behavioral sample.
%
% REQUIRES: data.proj2D_singletrial_state, data.projPCs_singletrial_state
%           (see getPrepSubspace), data.hand_*, data.eye_*, data.RT, data.targ*_t
% ADDS, for alignment a and movement iMove ({iMove} cells):
% - state_perTarg_win.(a), state_perTarg_t.(a) [1 x nT]
% - proj2D_singletrial_perTarg.(a){iMove}  : [nT x 2 x nTrial]
% - projPCs_singletrial_perTarg.(a){iMove} : [nT x nPC x nTrial]
% - hand_x/hand_y/eye_x/eye_y/hand_dir _perTarg.(a){iMove} : [nTrial x nT]
% - state_postRT_perTarg.(a){iMove}         : [nT x nTrial] true after the RT
% - state_preTargReached_perTarg.(a){iMove} : [nT x nTrial] true before the
%                                             target is reached

    t = win(1):data.neural_wbin:win(2);
    data.state_perTarg_win.(alignment) = win;
    data.state_perTarg_t.(alignment) = t;

    for iMove = 1:data.nMove
        trigger_t = getTriggerTimes(data, alignment, iMove, 'trial');
        for iTrial = 1:data.nTrial
            t_curr = trigger_t(iTrial) + t;
            ind_neural = findIndices(t_curr, data.neural_t);
            ind_behav = findIndices(t_curr, data.behav_t);

            data.proj2D_singletrial_perTarg.(alignment){iMove}(:, :, iTrial) = data.proj2D_singletrial_state(ind_neural, :, iTrial);
            data.projPCs_singletrial_perTarg.(alignment){iMove}(:, :, iTrial) = data.projPCs_singletrial_state(ind_neural, :, iTrial);
            data.hand_x_perTarg.(alignment){iMove}(iTrial, :) = data.hand_x(iTrial, ind_behav);
            data.hand_y_perTarg.(alignment){iMove}(iTrial, :) = data.hand_y(iTrial, ind_behav);
            data.eye_x_perTarg.(alignment){iMove}(iTrial, :) = data.eye_x(iTrial, ind_behav);
            data.eye_y_perTarg.(alignment){iMove}(iTrial, :) = data.eye_y(iTrial, ind_behav);
            data.state_postRT_perTarg.(alignment){iMove}(:, iTrial) = (t >= data.RT(iTrial, iMove));
            data.state_preTargReached_perTarg.(alignment){iMove}(:, iTrial) = (t_curr < data.targreached_t(iTrial, iMove+1));
            data.hand_dir_perTarg.(alignment){iMove}(iTrial, :) = data.hand_dir(iTrial, ind_behav);
        end
    end

end
