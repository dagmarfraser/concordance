function coverageCheck(linCCCFile, options)
%COVERAGECHECK Interval coverage and PEFR bounds for linCCC.
%   coverageCheck() checks the linCCC in this repository.
%   coverageCheck(linCCCFile) checks another copy of linCCC.m, for example the
%   one at commit ce2f616, written out from the shell beforehand (git is not
%   run from MATLAB):
%
%       git -C <repo> show ce2f616:toolbox/linCCC.m > /tmp/linCCC.m
%
%   A copy from before v2.0.0 has other field names: use this script from tag v1.1.1 for it.
%
%   For each case and sample size (a cell), M data sets with a known CCC;
%   reports the mean standard error of Z and the share of nominal 95% intervals
%   that contain the true CCC. Also evaluates the variance as printed in Lin
%   (1989) eq. 2 (coefficients 4 and 2) and the DescTools form (2 and 1/2),
%   computed here independently. The small-sample warning is switched off.
%
%   Seeds (docs/README_SeedPractice_v001.md in the PowerLawSimulationPreReg
%   project): each cell draws from its own substream of threefry4x64_20, numbered
%   caseIndex*1000 + n from the fixed lists below, so a cell's draws do not
%   depend on which other cells run. The full table is for the first master;
%   the others check that coverage agrees within Monte Carlo error (2 combined
%   binomial SEs). Saves the text and a manifest (one row per master and cell)
%   in validation/outputs.
%
%   Options: Masters (default [20261130 1729 271828]), M (data sets per cell,
%   default 20000).
arguments
    linCCCFile (1,1) string = ""
    options.Masters (1,:) double {mustBeInteger, mustBeNonnegative} = [20261130 1729 271828]
    options.M (1,1) double {mustBeInteger, mustBePositive} = 20000
end
here = fileparts(mfilename("fullpath"));
root = fileparts(here);
[label, restorePath] = useLinCCC(root, linCCCFile); %#ok<ASGLU> restores the path when it goes
warningState = warning("off", "linCCC:SmallSample");
restoreWarning = onCleanup(@() warning(warningState));

% Peak expiratory flow rate, the worked example of Bland and Altman (1986).
p1 = [494,395,516,434,476,557,413,442,650,433,417,656,267,478,178,423,427]';
p2 = [512,430,520,428,500,600,364,380,658,445,432,626,260,477,259,350,451]';
L = linCCC(p1, p2);
lines = sprintf("ref %s : %s", label, which("linCCC"));
lines(end + 1) = sprintf("PEFR ccc %.6f CI [%.6f %.6f]  (DescTools [0.850492 0.978726])", L.ccc, L.cccCI);

% Fixed lists: a cell's substream comes from its place in these, so do not reorder them.
SAMPLE_SIZES = [10 17 30 100];
% Each row: correlation rho, mean shift of the second variable, its SD.
CASES = [0.9 0 1; 0.9 0.5 1; 0.7 0.5 1.25; 0.5 1 1; 0.95 0.25 1; 0 0 1];
masters = options.Masters;
M = options.M;
nCells = size(CASES, 1)*numel(SAMPLE_SIZES);
coverage = zeros(nCells, 3, numel(masters));   % linCCC, DescTools form, Lin 1989 as printed
manifest = table('Size', [0 8], 'VariableTypes', repmat("double", 1, 8), 'VariableNames', ...
    ["master" "caseIndex" "rho" "shift" "sd2" "n" "substream" "M"]);
for iMaster = 1:numel(masters)
    if iMaster == 1
        lines(end + 1) = sprintf("master %d, M = %d per cell", masters(1), M); %#ok<AGROW>
        lines(end + 1) = "rho shift sd2 |   n | trueCCC | sdZ | meanSE linCCC, desc, 1989 | " + ...
            "coverage linCCC, desc, 1989"; %#ok<AGROW>
    end
    iCell = 0;
    for c = 1:size(CASES, 1)
        for n = SAMPLE_SIZES
            iCell = iCell + 1;
            substream = c*1000 + n;
            stream = RandStream("threefry4x64_20", "Seed", masters(iMaster));
            stream.Substream = substream;
            s = cellCoverage(CASES(c, :), n, M, stream);
            coverage(iCell, :, iMaster) = s.coverage;
            manifest(end + 1, :) = {masters(iMaster), c, CASES(c, 1), CASES(c, 2), CASES(c, 3), n, ...
                substream, M}; %#ok<AGROW>
            if iMaster == 1
                lines(end + 1) = sprintf("%.2f %.2f %.2f | %3d | %.3f | %.3f | %.3f %.3f %.3f | %.3f %.3f %.3f", ...
                    CASES(c, :), n, s.trueCCC, s.sdZ, s.meanSE, s.coverage); %#ok<AGROW>
            end
        end
    end
end

% Do the other masters agree with the first within Monte Carlo error?
lines(end + 1) = "linCCC coverage by master: lowest, highest over the 24 cells";
for iMaster = 1:numel(masters)
    lines(end + 1) = sprintf("  master %9d: %.3f to %.3f", masters(iMaster), min(coverage(:, 1, iMaster)), ...
        max(coverage(:, 1, iMaster))); %#ok<AGROW>
end
first = coverage(:, :, 1);
for iMaster = 2:numel(masters)
    other = coverage(:, :, iMaster);
    allowed = 2*sqrt(first.*(1 - first)/M + other.*(1 - other)/M);
    agree = abs(other - first) <= allowed;
    lines(end + 1) = sprintf("master %d against %d: %d of %d cells agree within 2 SE (linCCC), " + ...
        "%d of %d (all three forms); largest gap %.4f", masters(iMaster), masters(1), sum(agree(:, 1)), nCells, ...
        sum(agree(:)), numel(agree), max(abs(other(:) - first(:)))); %#ok<AGROW>
end
fprintf("%s\n", lines);

outputName = "coverageCheck";
if linCCCFile ~= ""
    outputName = outputName + "_" + erase(label, ".m");
end
% The saved copy names the repository folder <repo>, so it does not carry a local path.
writelines(replace(lines, root, "<repo>"), fullfile(here, "outputs", outputName + ".txt"));
writetable(manifest, fullfile(here, "outputs", outputName + "Manifest.csv"));
end

function s = cellCoverage(caseRow, n, M, stream)
% M data sets of size n for one case, all drawn from stream; coverage of the nominal 95% interval.
rho = caseRow(1);
shift = caseRow(2);
sd2 = caseRow(3);
s.trueCCC = 2*rho*sd2/(1 + sd2^2 + shift^2);
X = randn(stream, n, M);
Y = shift + sd2*(rho*X + sqrt(1 - rho^2)*randn(stream, n, M));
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
covers = @(se) mean(abs(Z - atanh(s.trueCCC)) <= 1.959964*se);
s.sdZ = std(Z);
s.meanSE = [mean(seZ) mean(seDescTools) mean(seLin1989)];
s.coverage = [covers(seZ) covers(seDescTools) covers(seLin1989)];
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
