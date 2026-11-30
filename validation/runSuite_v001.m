function runSuite_v001()
%RUNSUITE_V001 Full test suite, results printed. Run: matlab -batch "cd validation; runSuite_v001"
%   Set CONCORDANCE_LEGACY_DIR beforehand to include the legacy point-value test.
root = fileparts(fileparts(mfilename("fullpath")));
R = runtests(fullfile(root, "tests"));
fprintf("SUITE pass %d fail %d incomplete %d of %d (legacy dir: '%s')\n", sum([R.Passed]), ...
    sum([R.Failed]), sum([R.Incomplete]), numel(R), getenv("CONCORDANCE_LEGACY_DIR"));
for i = 1:numel(R)
    s = "pass"; if R(i).Failed, s = "FAIL"; elseif R(i).Incomplete, s = "incomplete"; end
    fprintf("  %-10s %s\n", s, R(i).Name);
end
end
