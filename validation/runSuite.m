function runSuite()
%RUNSUITE Full test suite, results printed. Run: matlab -batch "cd validation; runSuite"
%   Set CONCORDANCE_LEGACY_DIR beforehand to include the legacy point-value test.
root = fileparts(fileparts(mfilename("fullpath")));
results = runtests(fullfile(root, "tests"));
fprintf("SUITE pass %d fail %d incomplete %d of %d (legacy dir: '%s')\n", sum([results.Passed]), ...
    sum([results.Failed]), sum([results.Incomplete]), numel(results), getenv("CONCORDANCE_LEGACY_DIR"));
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
