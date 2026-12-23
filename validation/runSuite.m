function runSuite()
%RUNSUITE Full test suite, results printed. Run: matlab -batch "cd validation; runSuite"
root = fileparts(fileparts(mfilename("fullpath")));
results = runtests(fullfile(root, "tests"));
fprintf("SUITE pass %d fail %d incomplete %d of %d\n", sum([results.Passed]), ...
    sum([results.Failed]), sum([results.Incomplete]), numel(results));
for i = 1:numel(results)
    if results(i).Failed
        state = "FAIL";
    elseif results(i).Incomplete
        state = "incomplete";
    else
        state = "pass";
    end
    fprintf("  %-10s %s\n", state, results(i).Name);
end
end
