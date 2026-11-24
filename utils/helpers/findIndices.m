function ind = findIndices(ts, vec_t)
%FINDINDICES vectorized findIndex: for each time in ts, the index of the
% closest element of vec_t.
%
% ind = findIndices(ts, vec_t)
% - ts    : vector of times
% - vec_t : time vector to search in
% - ind   : indices, same size as ts

    ind = arrayfun(@(t) findIndex(t, vec_t), ts);

end
