function out = getElemByColumn(A, col_index)
%GETELEMBYCOLUMN pick one element per row of A.
%
% out = getElemByColumn(A, col_index)
% - A         : [nRow x nCol] matrix
% - col_index : [nRow x 1] column to take in each row
% - out       : [1 x nRow] with out(i) = A(i, col_index(i))

    out = A(sub2ind(size(A), 1:size(A, 1), col_index'));

end
