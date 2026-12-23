classdef testLinCCC < matlab.unittest.TestCase
%TESTLINCCC Unit tests for linCCC.m.
%
% Toolbox: concordance
% Covers: the canonical Bland-Altman (1986) PEFR dataset, arguments-block
% validation, error paths, and both CompareR branches (available and
% degraded-mode).

    methods (TestClassSetup)
        function addToolboxPath(testCase)
            % release/installCheck runs a copy of this file with no toolbox folder beside it. The
            % installed toolbox is then the one tested.
            toolboxDir = fullfile(fileparts(mfilename("fullpath")), "..", "toolbox");
            if isfolder(toolboxDir)
                testCase.applyFixture(matlab.unittest.fixtures.PathFixture(toolboxDir));
            end
            testCase.assertNotEmpty(which("linCCC"), "The concordance toolbox is not on the path.");
        end
    end

    methods (Test)
        function testPEFRCanonicalDataset(testCase)
            suppressSmallSample(testCase);
            % Bland-Altman (1986) PEFR data, also used in DescTools'/epiR's
            % own documentation. Known validated value from test_R_CCC.m.
            y1 = [494,395,516,434,476,557,413,442,650,433,417,656,267,478,178,423,427]';
            y2 = [512,430,520,428,500,600,364,380,658,445,432,626,260,477,259,350,451]';
            result = linCCC(y1, y2);
            testCase.verifyEqual(result.ccc, 0.942742, "AbsTol", 1e-6);
        end

        function testAlphaOutOfRangeErrors(testCase)
            y1 = randn(20, 1);
            y2 = y1 + randn(20, 1) * 0.1;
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
            y1 = randn(20, 1);
            y2 = y1 + randn(20, 1) * 0.1;
            result = linCCC(y1, y2);
            testCase.verifyFalse(result.rInfo.available);
            testCase.verifyEqual(result.rInfo.message, "CompareR not requested");
        end

        function testCompareRSuccessPathWhenAvailable(testCase)
            testCase.assumeTrue(concordance.internal.findRscript() ~= "", "Rscript not found.");
            rng(1);
            y1 = randn(50, 1) * 10 + 100;
            y2 = y1 + randn(50, 1) * 3;
            testCase.applyFixture(matlab.unittest.fixtures.SuppressedWarningsFixture( ...
                "linCCC:CompareRUntestedWindows"));
            result = testCase.verifyWarningFree(@() linCCC(y1, y2, 0.05, CompareR=true));
            testCase.verifyTrue(result.rInfo.available);
            testCase.verifyTrue(isfinite(result.rInfo.ccc));
            testCase.verifyEqual(result.ccc, result.rInfo.ccc, "AbsTol", 0.001, ...
                "MATLAB and R CCC should agree within the validated 0.001 threshold");
            testCase.verifyEqual(result.rInfo.message, "");
            testCase.verifyEqual(result.cccCI, ...
                result.rInfo.cccCI, "AbsTol", 1e-6, ...
                "Confidence bounds must agree with R, not only the point value");
        end

        function testCompareRIntervalWithShiftScaleAndAlpha(testCase)
            testCase.assumeTrue(concordance.internal.findRscript() ~= "", "Rscript not found.");
            rng(3);
            y1 = randn(25, 1);
            y2 = 0.8 + 1.4 * y1 + 0.6 * randn(25, 1);
            for a = [0.01 0.05 0.2]
                result = linCCC(y1, y2, a, CompareR=true);
                testCase.verifyEqual(result.cccCI, ...
                    result.rInfo.cccCI, "AbsTol", 1e-6);
            end
        end

        function testCompareRPEFRAgreesWithinValidatedThreshold(testCase)
            suppressSmallSample(testCase);
            testCase.assumeTrue(concordance.internal.findRscript() ~= "", "Rscript not found.");
            y1 = [494,395,516,434,476,557,413,442,650,433,417,656,267,478,178,423,427]';
            y2 = [512,430,520,428,500,600,364,380,658,445,432,626,260,477,259,350,451]';
            result = linCCC(y1, y2, 0.05, CompareR=true);
            testCase.verifyLessThan(result.rInfo.gap, 0.001);
        end

        function testCompareRDegradesGracefullyWhenRscriptUnavailable(testCase)
            % An override that names no file stands in for a machine without R.
            useRscript(testCase, "/nowhere/Rscript");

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
            suppressSmallSample(testCase);
            % Reference values: R DescTools 0.99.60, CCC(y1, y2,
            % ci="z-transform", conf.level), generated by
            % validation/descToolsReference.R (2026-11-30). No R needed.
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
              pefr1, pefr2, [0.05 0.942742431427 0.850491873169 0.978726279170 ...
                             0.999430693136 0.972509121336 0.019030250092]
              pefr1, pefr2, [0.10 0.942742431427 0.871430224645 0.975028565697 ...
                             0.999430693136 0.972509121336 0.019030250092]
              x, shiftY,    [0.05 0.849767338799 0.687155040861 0.931297961832 ...
                             0.853375254703 1.077281825028 0.581455791345]
              x, scaleY,    [0.05 0.586563641274 0.337887103956 0.758688175399 ...
                             0.593324553298 1.766634230252 1.018898443900]
              x, scaleY,    [0.01 0.586563641274 0.245794898094 0.798293457391 ...
                             0.593324553298 1.766634230252 1.018898443900]
              x, negY,      [0.05 -0.954945774802 -0.998985850413 0.022917439803 ...
                             0.989209141825 0.950401706261 -0.138667849864]
              };
            for i = 1:size(cases, 1)
                ref = cases{i, 3};
                res = linCCC(cases{i, 1}, cases{i, 2}, ref(1));
                testCase.verifyEqual( ...
                    [res.ccc res.cccCI res.Cb 1/res.v -res.u], ref(2:7), ...
                    "AbsTol", 1e-9, sprintf("DescTools reference case %d", i));
            end
        end

        function testIntervalCoverageBySimulation(testCase)
            % Known truth: bivariate normal pairs with analytic CCC. A nominal
            % 95% interval must cover it about 95% of the time at n = 30.
            % Monte Carlo SE at 4000 draws is about 0.0035.
            stream = RandStream("mt19937ar", "Seed", 20261130);
            n = 30;
            M = 4000;
            pars = [0.9 0 1; 0.9 0.5 1; 0.7 0.5 1.25; 0.5 1 1];   % rho, shift, sd2
            for k = 1:size(pars, 1)
                rho = pars(k, 1);
                mu = pars(k, 2);
                sd2 = pars(k, 3);
                truth = 2 * rho * sd2 / (1 + sd2^2 + mu^2);
                hit = false(M, 1);
                for m = 1:M
                    z = randn(stream, n, 2);
                    res = linCCC(z(:, 1), mu + sd2 * (rho * z(:, 1) + sqrt(1 - rho^2) * z(:, 2)));
                    hit(m) = res.cccCI(1) <= truth && truth <= res.cccCI(2);
                end
                testCase.verifyGreaterThan(mean(hit), 0.92, sprintf("under-coverage, set %d", k));
                testCase.verifyLessThan(mean(hit), 0.97, sprintf("over-coverage, set %d", k));
            end
        end

        function testSymmetry(testCase)
            rng(7);
            a = randn(25, 1);
            b = 0.3 + 1.2 * a + 0.5 * randn(25, 1);
            ab = linCCC(a, b);
            ba = linCCC(b, a);
            testCase.verifyEqual([ab.ccc ab.cccCI], ...
                [ba.ccc ba.cccCI], "AbsTol", 1e-12);
            testCase.verifyEqual(ab.u, -ba.u, "AbsTol", 1e-12);
            testCase.verifyEqual(ab.v, 1 / ba.v, "AbsTol", 1e-12);
        end

        function testIdenticalVectorsGiveOneAndNoInterval(testCase)
            rng(8);
            a = randn(25, 1);
            res = linCCC(a, a);
            testCase.verifyEqual(res.ccc, 1, "AbsTol", 1e-12);
            testCase.verifyTrue(all(isnan([res.cccCI res.seZ])), ...
                "No asymptotic interval exists at |CCC| = 1");
        end

        function testLabelIsForTheLowerOneSidedLimit(testCase)
            % Spread of the differences, and the band of the limit. In the 2nd, 4th
            % and 6th cases the CCC is in a higher band.
            cases = {0.02, "Almost perfect"; 0.03, "Substantial"; 0.05, "Substantial"; ...
                0.052, "Moderate"; 0.07, "Moderate"; 0.075, "Poor"};
            a = linspace(0, 1, 30)';
            for i = 1:size(cases, 1)
                [spread, want] = cases{i, :};
                b = a + spread * sqrt(2) * (-1).^(1:30)';
                limit = linCCC(a, b, 0.10).cccCI(1);
                for alpha = [0.05 0.20]   % the label does not depend on alpha
                    printed = string(evalc("linCCC(a, b, alpha);"));
                    testCase.verifySubstring(printed, "limit " + sprintf("%.4f", limit));
                    testCase.verifySubstring(printed, want + " agreement");
                end
            end
        end
        function testKooLiLabelIsForThe95PercentInterval(testCase)
            % Spread of the differences, and the bands of the two ends of the interval.
            cases = {0.02, "Excellent"; 0.11, "Good to excellent"; 0.12, "Good"; ...
                0.16, "Moderate to good"; 0.22, "Moderate"; 0.26, "Poor to moderate"; 0.60, "Poor"};
            a = linspace(0, 1, 200)';
            for i = 1:size(cases, 1)
                [spread, want] = cases{i, :};
                b = a + spread * sqrt(2) * (-1).^(1:200)';
                s = linCCC(a, b);
                for alpha = [0.05 0.20]   % the label does not depend on alpha
                    printed = string(evalc("linCCC(a, b, alpha);"));
                    testCase.verifySubstring(printed, ...
                        sprintf("95%% interval [%.4f, %.4f]:\n  %s reliability", s.cccCI, want));
                    testCase.verifyEqual(linCCC(a, b, alpha).kooLi, want);
                end
            end
        end
        function testNoLabelWithoutALimit(testCase)
            y = (1:25)';
            testCase.verifyTrue(ismissing(linCCC(y, y).kooLi));
            printed = string(evalc("linCCC(y, y);"));
            testCase.verifyEqual(count(printed, "No label"), 2);
            testCase.verifyFalse(contains(printed, ["agreement" "reliability"]));
        end
        function testClosedFormsAndDecomposition(testCase)
            suppressSmallSample(testCase);
            x = [2 4 5 7 11 12 15]';
            s = var(x, 1);
            m = mean(x);
            c = 1.7;
            k = 1.4;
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
            suppressSmallSample(testCase);
            res = linCCC([-1; -1; 1; 1], [-1; 1; -1; 1]);
            testCase.verifyEqual(res.ccc, 0, "AbsTol", 1e-12);
            % limit of the variance at r = 0 with equal means and SDs: 1/(n-2)
            testCase.verifyEqual(res.seZ, sqrt(1/2), "AbsTol", 1e-12);
        end

        function testConstantInputErrors(testCase)
            suppressSmallSample(testCase);
            x = (1:10)';
            testCase.verifyError(@() linCCC(0.1 * ones(10, 1), x), "linCCC:ConstantInput");
            testCase.verifyError(@() linCCC(x, ones(10, 1)), "linCCC:ConstantInput");
            testCase.verifyError(@() linCCC(ones(10, 1), ones(10, 1)), "linCCC:ConstantInput");
        end

        function testInfiniteInputErrors(testCase)
            suppressSmallSample(testCase);
            x = (1:10)';
            y = x;
            y(4) = Inf;
            testCase.verifyError(@() linCCC(x, y), "linCCC:NonFiniteInput");
            testCase.verifyError(@() linCCC(-y, x), "linCCC:NonFiniteInput");
        end

        function testSmallSampleWarnsBelowTwenty(testCase)
            % The limit of 20 is our own convention: see validation/coverageCheck.m.
            rng(9);
            a = randn(19, 1);
            b = a + 0.3 * randn(19, 1);
            testCase.verifyWarning(@() linCCC(a, b), "linCCC:SmallSample");
            testCase.verifyWarning(@() linCCC(a(1:3), b(1:3)), "linCCC:SmallSample");
        end

        function testNoSmallSampleWarningAtTwenty(testCase)
            rng(9);
            a = randn(20, 1);
            b = a + 0.3 * randn(20, 1);
            testCase.verifyWarningFree(@() linCCC(a, b));
        end

        function testSmallSampleCountsPairsAfterNaNRemoval(testCase)
            rng(9);
            a = randn(20, 1);
            b = a + 0.3 * randn(20, 1);
            a(4) = NaN;
            testCase.verifyWarning(@() linCCC(a, b), "linCCC:SmallSample");
        end

        function testBadRscriptPathIsReported(testCase)
            useRscript(testCase, fullfile(tempdir, "no_such_dir", "Rscript"));
            verifyUnavailable(testCase, "linCCC:NoR");
        end

        function testFailingRCallIsNotReportedAvailable(testCase)
            useRscript(testCase, fakeRscript(testCase, 1));
            verifyUnavailable(testCase, "linCCC:RFailed");
        end

        function testRSucceedingWithoutOutputIsNotAvailable(testCase)
            useRscript(testCase, fakeRscript(testCase, 0));
            verifyUnavailable(testCase, "linCCC:RFailed");
        end

        function testMissingDescToolsIsReported(testCase)
            useRscript(testCase, fakeRscript(testCase, 3));
            verifyUnavailable(testCase, "linCCC:NoDescTools");
        end

        function testCompareRWithUndefinedIntervalStaysNumeric(testCase)
            testCase.assumeTrue(concordance.internal.findRscript() ~= "", "Rscript not found.");
            rng(8);
            a = randn(25, 1);
            res = linCCC(a, a, 0.05, CompareR=true);
            testCase.verifyTrue(res.rInfo.available);
            testCase.verifySize(res.rInfo.cccCI, [1 2]);
            testCase.verifyClass(res.rInfo.cccCI, "double");
            testCase.verifyTrue(all(isnan(res.rInfo.cccCI)));
        end

        function testUnixCommandQuoting(testCase)
            cmd = concordance.internal.rscriptCommand("/a b/it's/Rscript", "/t m/s.R", false);
            testCase.verifyEqual(cmd, "'/a b/it'\''s/Rscript' '/t m/s.R' 2>&1");
        end

        function testWindowsCommandQuoting(testCase)
            % "call" keeps cmd.exe from stripping the outer quotes of a
            % command that begins with a quoted program path.
            cmd = concordance.internal.rscriptCommand( ...
                "C:\Program Files\R\R-4.4.1\bin\Rscript.exe", "C:\Temp dir\s.R", true);
            testCase.verifyEqual(cmd, ...
                "call ""C:\Program Files\R\R-4.4.1\bin\Rscript.exe"" ""C:\Temp dir\s.R"" 2>&1");
        end

        function testUnixCommandRunsWithSpacesAndApostrophe(testCase)
            testCase.assumeFalse(ispc, "Unix shell test.");
            exe = fakeRscript(testCase, 7, "a b's");
            status = system(char(concordance.internal.rscriptCommand(exe, "x.R", false)));
            testCase.verifyEqual(status, 7);
        end

        function testRScriptTextUsesForwardSlashes(testCase)
            txt = concordance.internal.rscriptText("C:\Temp\in.csv", "C:\Temp\out.csv", 0.05);
            testCase.verifySubstring(txt, "read.csv(""C:/Temp/in.csv""");
            testCase.verifySubstring(txt, "write.csv(result_df, ""C:/Temp/out.csv""");
            testCase.verifyFalse(contains(txt, "\"));
        end

        function testNonFiniteRResultIsNotAvailable(testCase)
            testCase.assumeFalse(ispc, "Unix shell stand-in.");
            d = tempFolder(testCase);
            exe = fullfile(d, "Rscript");
            % writes NA values to the result file named in the R script
            writelines(["#!/bin/sh"
                "out=$(sed -n 's/^write.csv(result_df, ""\([^""]*\)"".*/\1/p' ""$1"")"
                "printf 'ccc,lo,hi\nNA,NA,NA\n' > ""$out"""], exe);
            fileattrib(exe, "+x", "u");
            useRscript(testCase, exe);
            verifyUnavailable(testCase, "linCCC:RFailed");
            rng(4);
            a = randn(25, 1);
            res = testCase.verifyWarning(@() linCCC(a, a + randn(25, 1), 0.05, CompareR=true), "linCCC:RFailed");
            testCase.verifySubstring(res.rInfo.message, "no finite CCC");
        end

        function testMissingRBoundIsNotAvailable(testCase)
            testCase.assumeFalse(ispc, "Unix shell stand-in.");
            rng(4);
            a = randn(25, 1);
            b = a + randn(25, 1);
            for values = ["0.9,NA,0.95" "0.9,0.8,NA" "0.9,NA,NA"]
                exe = fullfile(tempFolder(testCase), "Rscript");
                writelines(["#!/bin/sh"
                    "out=$(sed -n 's/^write.csv(result_df, ""\([^""]*\)"".*/\1/p' ""$1"")"
                    "printf 'ccc,lo,hi\n" + values + "\n' > ""$out"""], exe);
                fileattrib(exe, "+x", "u");
                useRscript(testCase, exe);
                res = testCase.verifyWarning(@() linCCC(a, b, 0.05, CompareR=true), "linCCC:RFailed");
                testCase.verifyFalse(res.rInfo.available);
                testCase.verifySubstring(res.rInfo.message, "no finite confidence bound");
            end
            % With |ccc| = 1 linCCC has no bounds either, and nothing is wrong.
            res = testCase.verifyWarningFree(@() linCCC(a, a, 0.05, CompareR=true));
            testCase.verifyTrue(res.rInfo.available);
        end

        function testFindRscriptSplitsWindowsStylePath(testCase)
            root = tempFolder(testCase);
            touch(fullfile(root, "Rscript.exe"));
            testCase.verifyEqual(concordance.internal.findRscript(true, "C:\nowhere;" + root, ""), ...
                string(fullfile(root, "Rscript.exe")));
        end

        function testUntestedWindowsWarning(testCase)
            % The platform is passed in, so the path runs on any machine.
            testCase.verifyWarning(@() concordance.internal.warnIfUntestedPlatform(true), ...
                "linCCC:CompareRUntestedWindows");
            testCase.verifyWarningFree(@() concordance.internal.warnIfUntestedPlatform(false));
        end

        function testFindRscriptOnUnixSplitsPathAndHonoursOverride(testCase)
            root = tempFolder(testCase);
            touch(fullfile(root, "Rscript"));
            exe = string(fullfile(root, "Rscript"));
            testCase.verifyEqual(concordance.internal.findRscript(false, "/nowhere:" + root, ""), exe);
            testCase.verifyEqual(concordance.internal.findRscript(false, "/nowhere", exe), exe);
            testCase.verifyEqual(concordance.internal.findRscript(false, root, "/nowhere/Rscript"), "", ...
                "A set but wrong override must not silently fall back");
        end

        function testFindRscriptWithAnEmptyPathUsesTheStandardFolders(testCase)
            % MATLAB opened from the Dock may not see the shell's PATH.
            root = tempFolder(testCase);
            touch(fullfile(root, "Rscript"));
            exe = string(fullfile(root, "Rscript"));
            testCase.verifyEqual(concordance.internal.findRscript(false, "", "", ["/nowhere" root]), exe);
            testCase.verifyEqual(concordance.internal.findRscript(false, "", "", "/nowhere"), "");
            onPath = tempFolder(testCase);
            touch(fullfile(onPath, "Rscript"));
            testCase.verifyEqual(concordance.internal.findRscript(false, onPath, "", root), ...
                string(fullfile(onPath, "Rscript")), "The PATH comes first");
            testCase.verifyEqual(concordance.internal.findRscript(false, "", "/nowhere/Rscript", root), "", ...
                "A set but wrong override must not silently fall back");
            touch(fullfile(root, "Rscript.exe"));
            testCase.verifyEqual(concordance.internal.findRscript(true, "", "", root), "", ...
                "The standard folders are not for Windows");
        end

        function testFindRscriptWithAnEmptyPathFindsAnInstalledR(testCase)
            folders = ["/usr/local/bin" "/opt/homebrew/bin" "/Library/Frameworks/R.framework/Resources/bin" "/usr/bin"];
            installed = fullfile(folders, "Rscript");
            installed = installed(isfile(installed));
            testCase.assumeFalse(ispc || isempty(installed), "No Rscript in a standard folder.");
            testCase.verifyEqual(concordance.internal.findRscript(false, "", ""), installed(1));
        end
    end
end

function suppressSmallSample(testCase)
testCase.applyFixture(matlab.unittest.fixtures.SuppressedWarningsFixture("linCCC:SmallSample"));
end

function d = tempFolder(testCase)
f = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
d = string(f.Folder);
end

function touch(file)
fclose(fopen(file, "w"));
end

function exe = fakeRscript(testCase, exitCode, subfolder)
% A stand-in for Rscript that only returns the given exit code.
d = tempFolder(testCase);
if nargin > 2
    d = fullfile(d, subfolder);
    mkdir(d);
end
if ispc
    exe = fullfile(d, "Rscript.bat");
    writelines(["@echo off"; "exit /b " + exitCode], exe);
else
    exe = fullfile(d, "Rscript");
    writelines(["#!/bin/sh"; "exit " + exitCode], exe);
    fileattrib(exe, "+x", "u");
end
exe = string(exe);
end

function useRscript(testCase, exe)
old = getenv("CONCORDANCE_RSCRIPT");
setenv("CONCORDANCE_RSCRIPT", exe);
testCase.addTeardown(@() setenv("CONCORDANCE_RSCRIPT", old));
end

function verifyUnavailable(testCase, warningId)
rng(4);
a = randn(25, 1);
b = a + 0.2 * randn(25, 1);
res = testCase.verifyWarning(@() linCCC(a, b, 0.05, CompareR=true), warningId);
testCase.verifyFalse(res.rInfo.available);
testCase.verifyTrue(all(isnan([res.rInfo.ccc res.rInfo.gap res.rInfo.cccCI])));
testCase.verifyGreaterThan(strlength(res.rInfo.message), 0);
testCase.verifyTrue(isfinite(res.ccc));
end
