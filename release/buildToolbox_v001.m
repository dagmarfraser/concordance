function out = buildToolbox_v001(version)
%BUILDTOOLBOX_V001 Package toolbox/ as release/Concordance Toolbox.mltbx (saved build script).
%   out = buildToolbox_v001("1.1.0") builds the .mltbx with the same GUID as
%   v1.0.x, minimum release R2025a. The .mltbx is ignored by git; attach it to
%   the GitHub Release.
arguments
    version (1,1) string = "1.1.0"
end
root = fileparts(fileparts(mfilename('fullpath')));
tb = fullfile(root, 'toolbox');
o = matlab.addons.toolbox.ToolboxOptions(tb, "e638943e-982c-4acb-8c31-b3ee0ff5f824");
o.ToolboxName    = "Concordance Toolbox";
o.ToolboxVersion = version;
o.Summary        = "Lin's Concordance Correlation Coefficient (CCC): agreement between two continuous variables.";
o.Description    = "A small, standalone toolbox for Lin's Concordance Correlation Coefficient (CCC), a measure of " + ...
    "agreement between two continuous variables, with a Z-transformation confidence interval and a split into " + ...
    "precision (Pearson r) and accuracy (Cb). Version 1.1.0 corrects the confidence interval: versions up to " + ...
    "1.0.1 returned intervals far too wide (point estimates were correct). Bounds are tested against R " + ...
    "DescTools::CCC() and by coverage simulation. Optional R comparison via CompareR=true (untested on Windows). " + ...
    "Needs the Statistics and Machine Learning Toolbox.";
o.AuthorName    = "Dagmar Scott Fraser";
o.AuthorEmail   = "d.s.fraser@bham.ac.uk";
o.AuthorCompany = "University of Birmingham";
o.MinimumMatlabRelease = "R2025a";
o.ToolboxFiles = o.ToolboxFiles(~endsWith(o.ToolboxFiles, ".DS_Store"));
o.ToolboxMatlabPath = [string(tb), fullfile(tb, "doc"), fullfile(tb, "examples")];
o.ToolboxGettingStartedGuide = fullfile(tb, "doc", "GettingStarted.m");
o.OutputFile = fullfile(root, 'release', 'Concordance Toolbox.mltbx');
matlab.addons.toolbox.packageToolbox(o);
out = o.OutputFile;
fprintf('Built %s (v%s, min %s, %d files)\n', out, version, o.MinimumMatlabRelease, numel(o.ToolboxFiles));
disp(erase(o.ToolboxFiles(:), root))
end
