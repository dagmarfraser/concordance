function out = buildToolbox(version)
%BUILDTOOLBOX Package toolbox/ as release/Concordance Toolbox.mltbx (saved build script).
%   out = buildToolbox() builds the .mltbx with the same GUID as
%   v1.0.x, minimum release R2025a. The .mltbx is ignored by git; attach it to
%   the GitHub Release.
arguments
    version (1,1) string = "2.0.0"
end
root = fileparts(fileparts(mfilename("fullpath")));
toolboxFolder = fullfile(root, "toolbox");
options = matlab.addons.toolbox.ToolboxOptions(toolboxFolder, "e638943e-982c-4acb-8c31-b3ee0ff5f824");
options.ToolboxName    = "Concordance Toolbox";
options.ToolboxVersion = version;
options.Summary        = "Agreement between two measurements: Lin's concordance correlation (CCC) and limits of agreement.";
options.Description    = "A small, standalone toolbox for Lin's Concordance Correlation Coefficient (CCC), " + ...
    "a measure of agreement between two continuous variables, with a Z-transformation confidence interval " + ...
    "and a split into precision (Pearson r) and accuracy (Cb), and for Bland and Altman's 95% limits " + ...
    "of agreement. New in 2.0.0: limits of agreement, Koo and Li's reliability bands, and the interval of " + ...
    "linCCC as one field, cccCI. Versions up to 1.0.1 returned intervals far too wide: rerun them. " + ...
    "Bounds are tested against R DescTools::CCC() and by coverage simulation. Optional R comparison via " + ...
    "CompareR=true (untested on Windows). Needs the Statistics and Machine Learning Toolbox.";
options.AuthorName    = "Dagmar Scott Fraser";
options.AuthorEmail   = "d.s.fraser@bham.ac.uk";
options.AuthorCompany = "University of Birmingham";
options.MinimumMatlabRelease = "R2025a";
options.ToolboxFiles = options.ToolboxFiles(~endsWith(options.ToolboxFiles, ".DS_Store"));
options.ToolboxMatlabPath = [string(toolboxFolder), fullfile(toolboxFolder, "doc"), ...
    fullfile(toolboxFolder, "examples")];
options.ToolboxGettingStartedGuide = fullfile(toolboxFolder, "doc", "GettingStarted.m");
options.OutputFile = fullfile(root, "release", "Concordance Toolbox.mltbx");
matlab.addons.toolbox.packageToolbox(options);
out = options.OutputFile;
fprintf("Built %s (v%s, min %s, %d files)\n", out, version, options.MinimumMatlabRelease, numel(options.ToolboxFiles));
disp(erase(options.ToolboxFiles(:), root))
end
