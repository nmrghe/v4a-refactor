function ind_t = findIndex(t, vec_t)
%FINDINDEXTIME returns the index in vec_t whose corresponding value is
%closest to time t
    
    [~, ind_t] = min(abs(vec_t-t));
end

