function coverageCheck_v002(ref)
%COVERAGECHECK_V002 As v001, with the small-sample warning switched off.
%   coverageCheck_v001()          current working-tree linCCC
%   coverageCheck_v001("ce2f616") linCCC at that commit (extracted to tempdir)
%   Also evaluates the variance as printed in Lin (1989) eq. 2 (coefficients
%   4 and 2) and the DescTools form (2 and 1/2), computed here independently.
arguments, ref (1,1) string = "worktree", end
root = fileparts(fileparts(mfilename("fullpath")));
cleanup = useVersion_local(root, ref); %#ok<NASGU>
ws = warning("off", "linCCC:SmallSample"); restoreWarning = onCleanup(@() warning(ws)); %#ok<NASGU>
p1 = [494,395,516,434,476,557,413,442,650,433,417,656,267,478,178,423,427]';
p2 = [512,430,520,428,500,600,364,380,658,445,432,626,260,477,259,350,451]';
L = linCCC(p1, p2);
fprintf("ref %s : %s\nPEFR ccc %.6f CI [%.6f %.6f]  (DescTools [0.850492 0.978726])\n", ref, which("linCCC"), L.ccc, L.LowerCI, L.UpperCI);
rng(20261130); M = 20000; ns = [10 17 30 100];
cases = [0.9 0 1; 0.9 0.5 1; 0.7 0.5 1.25; 0.5 1 1; 0.95 0.25 1; 0 0 1];
fprintf("rho shift sd2 |   n | trueCCC | sdZ | meanSE linCCC, desc, 1989 | coverage linCCC, desc, 1989\n");
for c = 1:size(cases,1)
  rho = cases(c,1); mu = cases(c,2); s = cases(c,3); T = 2*rho*s/(1+s^2+mu^2);
  for n = ns
    X = randn(n,M); Y = mu + s*(rho*X + sqrt(1-rho^2)*randn(n,M));
    Z = zeros(1,M); se = Z; r = Z; p = Z; u = Z;
    for m = 1:M
      q = linCCC(X(:,m), Y(:,m)); Z(m) = q.Z; se(m) = q.seZ; r(m) = q.r; p(m) = q.ccc; u(m) = q.u;
    end
    k = 1 - p.^2; A = (1-r.^2).*p.^2./(k.*r.^2); B = p.^3.*(1-p).*u.^2./(r.*k.^2); C = p.^4.*u.^4./(r.^2.*k.^2);
    sd = sqrt((A + 2*B - 0.5*C)/(n-2)); s89 = real(sqrt((A + 4*B - 2*C)/(n-2)));
    cv = @(e) mean(abs(Z - atanh(T)) <= 1.959964*e);
    fprintf("%.2f %.2f %.2f | %3d | %.3f | %.3f | %.3f %.3f %.3f | %.3f %.3f %.3f\n", rho, mu, s, n, T, std(Z), ...
        mean(se), mean(sd), mean(s89), cv(se), cv(sd), cv(s89));
  end
end
end

function c = useVersion_local(root, ref)
d = fullfile(root, "toolbox"); tmp = "";
if ref ~= "worktree"
    tmp = string(tempname); mkdir(tmp); d = tmp;
    [st, out] = system(sprintf('git -C "%s" show %s:toolbox/linCCC.m > "%s"', root, ref, fullfile(tmp, "linCCC.m")));
    assert(st == 0, "%s", out);
end
addpath(d); clear linCCC
c = onCleanup(@() restore_local(d, tmp));
end

function restore_local(d, tmp)
rmpath(d); if tmp ~= "", rmdir(tmp, "s"); end
end
