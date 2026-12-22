function coverageCheck(linCCCFile)
%COVERAGECHECK Interval coverage and PEFR bounds for linCCC.
%   coverageCheck() checks the linCCC in this repository.
%   coverageCheck(linCCCFile) checks another copy of linCCC.m, for example the
%   one at commit ce2f616, written out from the shell beforehand (git is not
%   run from MATLAB):
%
%       git -C <repo> show ce2f616:toolbox/linCCC.m > /tmp/linCCC.m
%
%   For each case and sample size, M data sets with a known CCC; reports the
%   mean standard error of Z and the share of nominal 95% intervals that
%   contain the true CCC. Also evaluates the variance as printed in Lin (1989)
%   eq. 2 (coefficients 4 and 2) and the DescTools form (2 and 1/2), computed
%   here independently. The small-sample warning is switched off.
%
%   Seed: rng(20261130) once, before the first case.
arguments
    linCCCFile (1,1) string = ""
end
root = fileparts(fileparts(mfilename("fullpath")));
[label, restorePath] = useLinCCC(root, linCCCFile); %#ok<ASGLU> restores the path when it goes
warningState = warning("off", "linCCC:SmallSample");
restoreWarning = onCleanup(@() warning(warningState));

% Peak expiratory flow rate, the worked example of Bland and Altman (1986).
p1 = [494,395,516,434,476,557,413,442,650,433,417,656,267,478,178,423,427]';
p2 = [512,430,520,428,500,600,364,380,658,445,432,626,260,477,259,350,451]';
L = linCCC(p1, p2);
fprintf("ref %s : %s\nPEFR ccc %.6f CI [%.6f %.6f]  (DescTools [0.850492 0.978726])\n", label, ...
    which("linCCC"), L.ccc, L.LowerCI, L.UpperCI);

rng(20261130);
M = 20000;
sampleSizes = [10 17 30 100];
% Each row: correlation rho, mean shift of the second variable, its SD.
cases = [0.9 0 1; 0.9 0.5 1; 0.7 0.5 1.25; 0.5 1 1; 0.95 0.25 1; 0 0 1];
fprintf("rho shift sd2 |   n | trueCCC | sdZ | meanSE linCCC, desc, 1989 | coverage linCCC, desc, 1989\n");
for c = 1:size(cases, 1)
    rho = cases(c, 1);
    shift = cases(c, 2);
    sd2 = cases(c, 3);
    trueCCC = 2*rho*sd2/(1 + sd2^2 + shift^2);
    for n = sampleSizes
        X = randn(n, M);
        Y = shift + sd2*(rho*X + sqrt(1 - rho^2)*randn(n, M));
        [Z, seZ, r, ccc, u] = deal(zeros(1, M));
        for m = 1:M
            q = linCCC(X(:, m), Y(:, m));
            Z(m) = q.Z;
            seZ(m) = q.seZ;
            r(m) = q.r;
            ccc(m) = q.ccc;
            u(m) = q.u;
        end
        [seDescTools, seLin1989] = alternativeStandardErrors(ccc, r, u, n);
        covers = @(se) mean(abs(Z - atanh(trueCCC)) <= 1.959964*se);
        fprintf("%.2f %.2f %.2f | %3d | %.3f | %.3f | %.3f %.3f %.3f | %.3f %.3f %.3f\n", rho, shift, sd2, n, ...
            trueCCC, std(Z), mean(seZ), mean(seDescTools), mean(seLin1989), covers(seZ), covers(seDescTools), ...
            covers(seLin1989));
    end
end
end

function [seDescTools, seLin1989] = alternativeStandardErrors(ccc, r, u, n)
% Standard error of Z from Lin (1989) eq. 2, with the coefficients DescTools uses (2 and 1/2) and as
% printed (4 and 2). The printed form can go negative under the root; real() keeps its real part.
k = 1 - ccc.^2;
A = (1 - r.^2).*ccc.^2./(k.*r.^2);
B = ccc.^3.*(1 - ccc).*u.^2./(r.*k.^2);
C = ccc.^4.*u.^4./(r.^2.*k.^2);
seDescTools = sqrt((A + 2*B - 0.5*C)/(n - 2));
seLin1989 = real(sqrt((A + 4*B - 2*C)/(n - 2)));
end

function [label, restorePath] = useLinCCC(root, linCCCFile)
% Puts the chosen linCCC first on the path; restorePath undoes it.
if linCCCFile == ""
    label = "worktree";
    folder = fullfile(root, "toolbox");
    copyFolder = "";
else
    [~, name, ext] = fileparts(linCCCFile);
    label = name + ext;
    copyFolder = string(tempname);
    mkdir(copyFolder);
    copyfile(linCCCFile, fullfile(copyFolder, "linCCC.m"));
    folder = copyFolder;
end
addpath(folder);
clear linCCC
restorePath = onCleanup(@() removeFolder(folder, copyFolder));
end

function removeFolder(folder, copyFolder)
rmpath(folder);
if copyFolder ~= ""
    rmdir(copyFolder, "s");
end
end
