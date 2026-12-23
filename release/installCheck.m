function installCheck(version)
%INSTALLCHECK Install the built .mltbx, test the installed copy, uninstall.
%   Refuses to run if any Concordance Toolbox is already installed.
arguments
    version (1,1) string = "2.0.0"
end
root = fileparts(fileparts(mfilename("fullpath")));
mltbx = fullfile(root, "release", "Concordance Toolbox.mltbx");
guid = "e638943e-982c-4acb-8c31-b3ee0ff5f824";
installed = matlab.addons.toolbox.installedToolboxes;
assert(isempty(installed) || ~any(string({installed.Guid}) == guid), "Already installed: not touching it.");

% Take the development copy off the path, so only the installed copy can answer.
pathFolders = strsplit(path, pathsep);
devFolders = pathFolders(startsWith(pathFolders, root));
if ~isempty(devFolders)
    rmpath(devFolders{:});
end
cd(tempdir)
info = matlab.addons.toolbox.installToolbox(mltbx);
uninstall = onCleanup(@() matlab.addons.toolbox.uninstallToolbox(info));
fprintf("installed %s %s %s\n", info.Name, info.Version, info.Guid);
assert(string(info.Version) == version && string(info.Guid) == guid);
copies = string(which("linCCC", "-all"));
fprintf("linCCC resolves to %s\n", copies(1));
assert(isscalar(copies) && ~startsWith(copies, root), "Another copy is on the path: " + join(copies, ", "));

% Peak expiratory flow rate example: the bounds must match DescTools.
y1 = [494,395,516,434,476,557,413,442,650,433,417,656,267,478,178,423,427]';
y2 = [512,430,520,428,500,600,364,380,658,445,432,626,260,477,259,350,451]';
warningState = warning("off", "linCCC:SmallSample");
L = linCCC(y1, y2);
q = linCCC(y1, y2, 0.05, CompareR=true);
warning(warningState);
fprintf("PEFR ccc %.6f CI [%.6f, %.6f]; R CI [%.6f, %.6f]\n", L.ccc, L.cccCI, ...
    q.rInfo.cccCI);
assert(max(abs(L.cccCI - [0.850491873169 0.978726279170])) < 1e-9);

% The test files, copied away from the repository so only the installed toolbox is used.
testFolder = string(tempname);
mkdir(fullfile(testFolder, "tests"));
removeTests = onCleanup(@() rmdir(testFolder, "s"));
for testFile = ["testLinCCC.m" "testLimitsOfAgreement.m" "testKooLiBand.m" "testICCRelation.m"]
    copyfile(fullfile(root, "tests", testFile), fullfile(testFolder, "tests"));
end
results = runtests(fullfile(testFolder, "tests"));
fprintf("INSTALLED TESTS pass %d fail %d incomplete %d of %d\n", sum([results.Passed]), ...
    sum([results.Failed]), sum([results.Incomplete]), numel(results));
assert(~any([results.Failed]) && any([results.Passed]));

clear removeTests uninstall
installed = matlab.addons.toolbox.installedToolboxes;
assert(isempty(installed) || ~any(string({installed.Guid}) == guid));
fprintf("uninstalled; environment as found\n");
end
