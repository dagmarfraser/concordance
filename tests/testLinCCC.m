classdef testLinCCC < matlab.unittest.TestCase
%TESTLINCCC Unit tests for linCCC.m.
%
% Toolbox: concordance
% Covers: source-equivalence (linCCC_v001), the canonical Bland-Altman
% (1986) PEFR dataset, arguments-block validation, error paths, and
% both CompareR branches (available and degraded-mode).

    properties (Constant)
        % No hardcoded personal path here (see CHANGELOG.md 2026-07-20 fix) --
        % set CONCORDANCE_LEGACY_DIR as an environment variable if you want
        % to opt in to the source-equivalence check against the original
        % linCCC_v001.m on your own machine. Unset (the case for every
        % File Exchange/GitHub user, and previously silently true on every
        % machine here too, since the old hardcoded path was already
        % stale) -- the test below filters cleanly, by design.
    end

    methods (TestClassSetup)
        function addToolboxAndLegacyPaths(testCase)
            toolboxDir = fullfile(fileparts(mfilename("fullpath")), "..", "toolbox");
            addpath(toolboxDir);
            testCase.addTeardown(@() rmpath(toolboxDir));

            legacyDir = string(getenv("CONCORDANCE_LEGACY_DIR"));
            if strlength(legacyDir) > 0 && isfolder(legacyDir)
                addpath(legacyDir);
                testCase.addTeardown(@() rmpath(legacyDir));
            end
        end
    end

    methods (Test)
        function testMatchesSourceForSameData(testCase)
            testCase.assumeTrue(exist("linCCC_v001", "file") == 2, ...
                "linCCC_v001 not on path; skipping source-equivalence test.");
            rng(1);
            y1 = randn(50, 1) * 10 + 100;
            y2 = y1 + randn(50, 1) * 3;

            resOld = linCCC_v001(y1, y2);
            resNew = linCCC(y1, y2);

            % Point-estimate regression only, NOT validation. The interval fields
            % differ on purpose: linCCC_v001 carries the v1.0.0 variance defect.
            fields = ["ccc", "r", "Cb", "n", "u", "v", "Z", "alpha"];
            for f = fields
                testCase.verifyEqual(resNew.(f), resOld.(f), ...
                    sprintf("Field %s did not match source linCCC_v001", f));
            end
        end

        function testPEFRCanonicalDataset(testCase)
            % Bland-Altman (1986) PEFR data, also used in DescTools'/epiR's
            % own documentation. Known validated value from test_R_CCC.m.
            y1 = [494,395,516,434,476,557,413,442,650,433,417,656,267,478,178,423,427]';
            y2 = [512,430,520,428,500,600,364,380,658,445,432,626,260,477,259,350,451]';
            result = linCCC(y1, y2);
            testCase.verifyEqual(result.ccc, 0.942742, "AbsTol", 1e-6);
        end

        function testAlphaOutOfRangeErrors(testCase)
            y1 = randn(20, 1); y2 = y1 + randn(20, 1) * 0.1;
            testCase.verifyError(@() linCCC(y1, y2, 0), "MATLAB:validators:mustBeInRange");
            testCase.verifyError(@() linCCC(y1, y2, 1), "MATLAB:validators:mustBeInRange");
            testCase.verifyError(@() linCCC(y1, y2, 1.5), "MATLAB:validators:mustBeInRange");
        end

        function testUnequalLengthErrorsWithClearMessage(testCase)
            testCase.verifyError(@() linCCC([1; 2; 3], [1; 2]), "linCCC:UnequalLength");
        end

        function testInsufficientDataErrors(testCase)
            testCase.verifyError(@() linCCC([1; 2], [1; 2]), "linCCC:InsufficientData");
        end

        function testNaNPairwiseDeletion(testCase)
            rng(5);
            y1 = randn(20, 1);
            y2 = y1 + randn(20, 1) * 0.1;
            y1(3) = NaN;
            y2(7) = NaN;
            result = linCCC(y1, y2);
            testCase.verifyEqual(result.n, 18);
        end

        function testDefaultRInfoWhenNotRequested(testCase)
            y1 = randn(20, 1); y2 = y1 + randn(20, 1) * 0.1;
            result = linCCC(y1, y2);
            testCase.verifyFalse(result.rInfo.available);
            testCase.verifyEqual(result.rInfo.message, "CompareR not requested");
        end

        function testCompareRSuccessPathWhenAvailable(testCase)
            testCase.assumeTrue(~isempty(which_test_rscript()), ...
                "Rscript not on path on this machine; success-path test not applicable.");
            rng(1);
            y1 = randn(50, 1) * 10 + 100;
            y2 = y1 + randn(50, 1) * 3;
            result = testCase.verifyWarningFree(@() linCCC(y1, y2, 0.05, CompareR=true));
            testCase.verifyTrue(result.rInfo.available);
            testCase.verifyTrue(isfinite(result.rInfo.ccc));
            testCase.verifyEqual(result.ccc, result.rInfo.ccc, "AbsTol", 0.001, ...
                "MATLAB and R CCC should agree within the validated 0.001 threshold");
            testCase.verifyEqual(result.rInfo.message, "");
            testCase.verifyEqual([result.LowerCI result.UpperCI], ...
                [result.rInfo.LowerCI result.rInfo.UpperCI], "AbsTol", 1e-6, ...
                "Confidence bounds must agree with R, not only the point value");
        end

        function testCompareRIntervalWithShiftScaleAndAlpha(testCase)
            testCase.assumeTrue(~isempty(which_test_rscript()), ...
                "Rscript not on path on this machine; success-path test not applicable.");
            rng(3);
            y1 = randn(25, 1);
            y2 = 0.8 + 1.4 * y1 + 0.6 * randn(25, 1);
            for a = [0.01 0.05 0.2]
                result = linCCC(y1, y2, a, CompareR=true);
                testCase.verifyEqual([result.LowerCI result.UpperCI], ...
                    [result.rInfo.LowerCI result.rInfo.UpperCI], "AbsTol", 1e-6);
            end
        end

        function testCompareRPEFRAgreesWithinValidatedThreshold(testCase)
            testCase.assumeTrue(~isempty(which_test_rscript()), ...
                "Rscript not on path on this machine; success-path test not applicable.");
            y1 = [494,395,516,434,476,557,413,442,650,433,417,656,267,478,178,423,427]';
            y2 = [512,430,520,428,500,600,364,380,658,445,432,626,260,477,259,350,451]';
            result = linCCC(y1, y2, 0.05, CompareR=true);
            testCase.verifyLessThan(result.rInfo.gap, 0.001);
        end

        function testCompareRDegradesGracefullyWhenRscriptUnavailable(testCase)
            % Simulates R absence by stripping PATH for the duration of
            % this test, rather than requiring a machine without R.
            % Restores PATH afterward via addTeardown regardless of
            % test outcome.
            originalPath = getenv("PATH");
            setenv("PATH", "/usr/bin:/bin");
            testCase.addTeardown(@() setenv("PATH", originalPath));

            testCase.assumeTrue(isempty(which_test_rscript()), ...
                "Rscript still resolvable even with a stripped PATH on this machine; " + ...
                "degraded-mode simulation not applicable here.");

            rng(2);
            y1 = randn(30, 1) * 5 + 50;
            y2 = y1 + randn(30, 1) * 2;

            testCase.verifyWarning(@() linCCC(y1, y2, 0.05, CompareR=true), "linCCC:NoR");
            result = linCCC(y1, y2, 0.05, CompareR=true);
            testCase.verifyFalse(result.rInfo.available);
            testCase.verifyTrue(isfinite(result.ccc), ...
                "Core CCC computation must succeed regardless of CompareR availability");
        end

        function testIntervalAndDecompositionMatchStoredDescTools(testCase)
            % Reference values: R DescTools 0.99.60, CCC(y1, y2,
            % ci="z-transform", conf.level), generated by
            % validation/descToolsReference_v001.R (2026-11-30). No R needed.
            % DescTools defines the shifts the other way round:
            % linCCC v = 1/s.shift and u = -l.shift.
            pefr1 = [494,395,516,434,476,557,413,442,650,433,417,656,267,478,178,423,427]';
            pefr2 = [512,430,520,428,500,600,364,380,658,445,432,626,260,477,259,350,451]';
            x = (1:12)';
            shiftY = [2.9,3.4,5.2,5.8,7.1,7.4,9.6,9.9,11.2,12.8,13.1,14.6]';
            scaleY = [1.2,3.9,4.1,7.8,7.9,10.1,13.2,12.9,16.8,16.1,20.2,19.9]';
            negY = [11.1,9.2,10.4,7.1,8.3,6.2,6.9,3.8,4.4,2.1,2.5,0.4]';
            % columns: alpha, ccc, lower, upper, C.b, s.shift, l.shift
            cases = {
              pefr1, pefr2, [0.05 0.942742431427 0.850491873169 0.978726279170 0.999430693136 0.972509121336 0.019030250092]
              pefr1, pefr2, [0.10 0.942742431427 0.871430224645 0.975028565697 0.999430693136 0.972509121336 0.019030250092]
              x, shiftY,    [0.05 0.849767338799 0.687155040861 0.931297961832 0.853375254703 1.077281825028 0.581455791345]
              x, scaleY,    [0.05 0.586563641274 0.337887103956 0.758688175399 0.593324553298 1.766634230252 1.018898443900]
              x, scaleY,    [0.01 0.586563641274 0.245794898094 0.798293457391 0.593324553298 1.766634230252 1.018898443900]
              x, negY,      [0.05 -0.954945774802 -0.998985850413 0.022917439803 0.989209141825 0.950401706261 -0.138667849864]
              };
            for i = 1:size(cases, 1)
                ref = cases{i, 3};
                res = linCCC(cases{i, 1}, cases{i, 2}, ref(1));
                testCase.verifyEqual( ...
                    [res.ccc res.LowerCI res.UpperCI res.Cb 1/res.v -res.u], ref(2:7), ...
                    "AbsTol", 1e-9, sprintf("DescTools reference case %d", i));
            end
        end

        function testIntervalCoverageBySimulation(testCase)
            % Known truth: bivariate normal pairs with analytic CCC. A nominal
            % 95% interval must cover it about 95% of the time at n = 30.
            % Monte Carlo SE at 4000 draws is about 0.0035.
            stream = RandStream("mt19937ar", "Seed", 20261130);
            n = 30; M = 4000;
            pars = [0.9 0 1; 0.9 0.5 1; 0.7 0.5 1.25; 0.5 1 1];   % rho, shift, sd2
            for k = 1:size(pars, 1)
                rho = pars(k, 1); mu = pars(k, 2); sd2 = pars(k, 3);
                truth = 2 * rho * sd2 / (1 + sd2^2 + mu^2);
                hit = false(M, 1);
                for m = 1:M
                    z = randn(stream, n, 2);
                    res = linCCC(z(:, 1), mu + sd2 * (rho * z(:, 1) + sqrt(1 - rho^2) * z(:, 2)));
                    hit(m) = res.LowerCI <= truth && truth <= res.UpperCI;
                end
                testCase.verifyGreaterThan(mean(hit), 0.92, sprintf("under-coverage, set %d", k));
                testCase.verifyLessThan(mean(hit), 0.97, sprintf("over-coverage, set %d", k));
            end
        end

        function testSymmetry(testCase)
            rng(7); a = randn(25, 1); b = 0.3 + 1.2 * a + 0.5 * randn(25, 1);
            ab = linCCC(a, b); ba = linCCC(b, a);
            testCase.verifyEqual([ab.ccc ab.LowerCI ab.UpperCI], ...
                [ba.ccc ba.LowerCI ba.UpperCI], "AbsTol", 1e-12);
            testCase.verifyEqual(ab.u, -ba.u, "AbsTol", 1e-12);
            testCase.verifyEqual(ab.v, 1 / ba.v, "AbsTol", 1e-12);
        end

        function testIdenticalVectorsGiveOneAndNoInterval(testCase)
            rng(8); a = randn(25, 1);
            res = linCCC(a, a);
            testCase.verifyEqual(res.ccc, 1, "AbsTol", 1e-12);
            testCase.verifyTrue(all(isnan([res.LowerCI res.UpperCI res.seZ])), ...
                "No asymptotic interval exists at |CCC| = 1");
        end

        function testClosedFormsAndDecomposition(testCase)
            x = [2 4 5 7 11 12 15]'; s = var(x, 1); m = mean(x);
            c = 1.7; k = 1.4;
            shifted = linCCC(x, x + c);
            testCase.verifyEqual(shifted.ccc, 2*s / (2*s + c^2), "AbsTol", 1e-12);
            testCase.verifyEqual(shifted.u, -c / sqrt(s), "AbsTol", 1e-12);
            testCase.verifyEqual(shifted.v, 1, "AbsTol", 1e-12);
            testCase.verifyEqual(shifted.r, 1, "AbsTol", 1e-12);
            scaled = linCCC(x, k * x);
            testCase.verifyEqual(scaled.ccc, 2*k*s / (s*(1 + k^2) + ((k - 1)*m)^2), "AbsTol", 1e-12);
            testCase.verifyEqual(scaled.v, 1 / k, "AbsTol", 1e-12);
            for res = [shifted scaled]
                testCase.verifyEqual(res.Cb * res.r, res.ccc, "AbsTol", 1e-12);
                testCase.verifyEqual(res.Cb, 2 / (res.v + 1/res.v + res.u^2), "AbsTol", 1e-12);
            end
        end

        function testZeroCorrelationGivesFiniteInterval(testCase)
            res = linCCC([-1; -1; 1; 1], [-1; 1; -1; 1]);
            testCase.verifyEqual(res.ccc, 0, "AbsTol", 1e-12);
            % limit of the variance at r = 0 with equal means and SDs: 1/(n-2)
            testCase.verifyEqual(res.seZ, sqrt(1/2), "AbsTol", 1e-12);
        end

        function testConstantInputErrors(testCase)
            x = (1:10)';
            testCase.verifyError(@() linCCC(0.1 * ones(10, 1), x), "linCCC:ConstantInput");
            testCase.verifyError(@() linCCC(x, ones(10, 1)), "linCCC:ConstantInput");
            testCase.verifyError(@() linCCC(ones(10, 1), ones(10, 1)), "linCCC:ConstantInput");
        end

        function testInfiniteInputErrors(testCase)
            x = (1:10)'; y = x; y(4) = Inf;
            testCase.verifyError(@() linCCC(x, y), "linCCC:NonFiniteInput");
            testCase.verifyError(@() linCCC(-y, x), "linCCC:NonFiniteInput");
        end
    end
end

function p = which_test_rscript()
%WHICH_TEST_RSCRIPT Local copy of linCCC's Rscript-detection logic, used
%   only to decide whether to run/skip R-dependent tests. Deliberately
%   duplicated rather than calling into linCCC's private local function
%   (not accessible from outside the file) -- keeps this test file
%   self-contained per the same self-containment discipline the toolbox
%   itself follows.
[status, out] = system('which Rscript 2>&1');
if status == 0 && ~isempty(strtrim(out))
    p = strtrim(out);
else
    p = '';
end
end
