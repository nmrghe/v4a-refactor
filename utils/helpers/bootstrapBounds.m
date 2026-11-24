function [low, high] = bootstrapBounds(M, dim, k)
%BOOTSTRAPBOUNDS confidence bounds from bootstrap samples.
%
% [low, high] = bootstrapBounds(M, dim, k)
% - M   : array of bootstrap samples, bootstraps along dimension dim
% - dim : dimension holding the bootstrap samples
% - k   : rank of the bound: low is the k-th smallest and high the k-th
%         largest value. With 100 bootstraps, k=2 gives a 98% CI and
%         k=3 a 96% CI.

    M = sort(M, dim);
    n = size(M, dim);
    idx = repmat({':'}, 1, ndims(M));
    idx{dim} = k;       low = M(idx{:});
    idx{dim} = n-k+1;   high = M(idx{:});

end
