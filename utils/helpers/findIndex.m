function ind_t = findIndex(t, vec_t)
%FINDINDEX index of the element of vec_t closest to t.
%
% ind_t = findIndex(t, vec_t)
%
% Typical use: convert a time (in s) into an index of a time vector, e.g.
% findIndex(data.RT(iTrial, 1), data.neural_t). If several elements are
% equally close, the first one is returned. If t is NaN, returns 1.

    [~, ind_t] = min(abs(vec_t - t));

end
