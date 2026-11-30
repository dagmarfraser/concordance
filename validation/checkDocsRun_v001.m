function checkDocsRun_v001()
%CHECKDOCSRUN_V001 Run the three shipped Live Code documents; report warnings.
root = fileparts(fileparts(mfilename("fullpath")));
addpath(fullfile(root, "toolbox"));
set(groot, "defaultFigureVisible", "off");
for f = ["toolbox/doc/GettingStarted.m" "toolbox/doc/WhyValidatedAgainstR.m" "toolbox/examples/AgreementAnalysisWorkedExample.m"]
    lastwarn("");
    runOne_local(fullfile(root, f));
    [msg, id] = lastwarn;
    fprintf("DOC OK %s (last warning: '%s' %s)\n", f, id, msg);
    close all
end
end
function runOne_local(file)
run(file);
end
