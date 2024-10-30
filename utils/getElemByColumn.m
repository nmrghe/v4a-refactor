function out = getElemByColumn(A, col_index)

    out = A(sub2ind(size(A),1:size(A,1),col_index'));


end