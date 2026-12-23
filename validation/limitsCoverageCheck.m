function limitsCoverageCheck(options)
%LIMITSCOVERAGECHECK How often the intervals of limitsOfAgreement cover the true values.
%   M sets of n normal differences with known bias (0) and SD (1); one case is enough, because shifting or
%   rescaling the differences shifts or rescales every interval with them. Reports the share of nominal 95%
%   intervals that contain the true bias, lower limit (-1.96) and upper limit (1.96), for
%   the limits with both formulas (1999 and 1986).
%
%   Seeds as in coverageCheck: threefry4x64_20, substream n, three masters. Saves the text and a manifest in
%   validation/outputs.
arguments
    options.Masters (1,:) double {mustBeInteger, mustBeNonnegative} = [20261130 1729 271828]
    options.M (1,1) double {mustBeInteger, mustBePositive} = 20000
end
here = fileparts(mfilename("fullpath"));
addpath(fullfile(here, "..", "toolbox"));
lines = "Coverage of nominal 95% intervals, " + options.M + " data sets per row (Monte Carlo SE about 0.0015)";
lines(end + 1) = "   master |   n |  bias  lower limit  upper limit | 1986: lower limit  upper limit";
manifest = table('Size', [0 4], 'VariableTypes', repmat("double", 1, 4), ...
    'VariableNames', ["master" "n" "substream" "M"]);
for master = options.Masters
    for n = [5 10 17 30 100]
        stream = RandStream("threefry4x64_20", "Seed", master);
        stream.Substream = n;
        differences = randn(stream, n, options.M);
        covered = false(options.M, 5);
        for m = 1:options.M
            a = limitsOfAgreement(differences(:, m), zeros(n, 1));
            intervals = [a.biasCI; a.lowerLimitCI; a.upperLimitCI; a.lowerLimitCI1986; a.upperLimitCI1986];
            truth = [0; -1.96; 1.96; -1.96; 1.96];
            covered(m, :) = intervals(:, 1) <= truth & truth <= intervals(:, 2);
        end
        lines(end + 1) = sprintf("%9d | %3d | %.3f     %.3f        %.3f    |          %.3f        %.3f", ...
            master, n, mean(covered)); %#ok<AGROW>
        manifest(end + 1, :) = {master, n, n, options.M}; %#ok<AGROW>
    end
end
fprintf("%s\n", lines);
writelines(lines, fullfile(here, "outputs", "limitsCoverageCheck.txt"));
writetable(manifest, fullfile(here, "outputs", "limitsCoverageCheckManifest.csv"));
end
