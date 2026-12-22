function installCheck(version)
%INSTALLCHECK Install the built .mltbx, test the installed copy, uninstall.
%   Refuses to run if any Concordance Toolbox is already installed.
arguments, version (1,1) string = "1.1.0", end
root = fileparts(fileparts(mfilename('fullpath')));
mltbx = fullfile(root, 'release', 'Concordance Toolbox.mltbx');
guid = "e638943e-982c-4acb-8c31-b3ee0ff5f824";
t = matlab.addons.toolbox.installedToolboxes;
assert(isempty(t) || ~any(string({t.Guid}) == guid), "Already installed: not touching it.");
p = strsplit(path, pathsep); dev = p(startsWith(p, root)); if ~isempty(dev), rmpath(dev{:}); end
cd(tempdir)
info = matlab.addons.toolbox.installToolbox(mltbx);
clean = onCleanup(@() matlab.addons.toolbox.uninstallToolbox(info));
fprintf("installed %s %s %s\n", info.Name, info.Version, info.Guid);
assert(string(info.Version) == version && string(info.Guid) == guid);
w = string(which("linCCC")); fprintf("linCCC resolves to %s\n", w);
assert(~startsWith(w, root), "development copy on path");
y1=[494,395,516,434,476,557,413,442,650,433,417,656,267,478,178,423,427]';
y2=[512,430,520,428,500,600,364,380,658,445,432,626,260,477,259,350,451]';
ws = warning("off", "linCCC:SmallSample"); L = linCCC(y1, y2); q = linCCC(y1, y2, 0.05, CompareR=true); warning(ws);
fprintf("PEFR ccc %.6f CI [%.6f, %.6f]; R CI [%.6f, %.6f]\n", L.ccc, L.LowerCI, L.UpperCI, q.rInfo.LowerCI, q.rInfo.UpperCI);
assert(max(abs([L.LowerCI L.UpperCI] - [0.850491873169 0.978726279170])) < 1e-9);
% the test file, copied away from the repository so only the installed toolbox is used
d = string(tempname); mkdir(fullfile(d, "tests")); copyfile(fullfile(root, "tests", "testLinCCC.m"), fullfile(d, "tests"));
setenv("CONCORDANCE_LEGACY_DIR", "");
R = runtests(fullfile(d, "tests", "testLinCCC.m"));
fprintf("INSTALLED TESTS pass %d fail %d incomplete %d of %d\n", sum([R.Passed]), sum([R.Failed]), sum([R.Incomplete]), numel(R));
assert(~any([R.Failed])); rmdir(d, "s");
clear clean
t = matlab.addons.toolbox.installedToolboxes;
assert(isempty(t) || ~any(string({t.Guid}) == guid)); fprintf("uninstalled; environment as found\n");
end
