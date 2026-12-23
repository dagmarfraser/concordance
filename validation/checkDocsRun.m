function checkDocsRun()
%CHECKDOCSRUN Run the three shipped Live Code documents; report warnings.
root = fileparts(fileparts(mfilename("fullpath")));
addpath(fullfile(root, "toolbox"));
set(groot, "defaultFigureVisible", "off");
documents = ["toolbox/doc/GettingStarted.m" "toolbox/doc/WhyValidatedAgainstR.m" ...
    "toolbox/examples/AgreementAnalysisWorkedExample.m"];
for f = documents
    lastwarn("");
    runOne_local(fullfile(root, f));
    [msg, id] = lastwarn;
    fprintf("DOC OK %s (last warning: '%s' %s)\n", f, id, msg);
    close all
end
end
function runOne_local(file)
% A function of its own, so that each document runs in a clean workspace.
run(file);
end
