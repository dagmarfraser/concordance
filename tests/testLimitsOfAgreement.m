classdef testLimitsOfAgreement < matlab.unittest.TestCase
%TESTLIMITSOFAGREEMENT Unit tests for limitsOfAgreement.m.
%
% Toolbox: concordance
% Covers: the worked examples of Bland and Altman (1986, 1999), closed forms,
% symmetry, input checks and the printed summary.

    methods (TestClassSetup)
        function addToolboxPath(testCase)
            % release/installCheck runs a copy of this file with no toolbox folder beside it. The
            % installed toolbox is then the one tested.
            toolboxDir = fullfile(fileparts(mfilename("fullpath")), "..", "toolbox");
            if isfolder(toolboxDir)
                testCase.applyFixture(matlab.unittest.fixtures.PathFixture(toolboxDir));
            end
            testCase.assertNotEmpty(which("limitsOfAgreement"), "The concordance toolbox is not on the path.");
        end
    end

    methods (Test)
        function testPeakFlowExampleOf1986(testCase)
            [wright, miniWright] = peakFlow();
            a = limitsOfAgreement(wright, miniWright);
            testCase.verifyEqual([a.bias a.sd], [-2.1 38.8], "AbsTol", 0.05);
            testCase.verifyEqual(a.seBias, 9.4, "AbsTol", 0.05);
            testCase.verifyEqual(a.biasCI, [-22.0 17.8], "AbsTol", 0.1);
            % The paper uses 2 SD here, and rounds the bias and the SD first.
            testCase.verifyEqual(a.bias + 2 * a.sd * [-1 1], [-79.7 75.5], "AbsTol", 0.1);
            % Its intervals are for the 2 SD limits, so compare the standard error and the half-width.
            testCase.verifyEqual(a.seLimit1986, 16.3, "AbsTol", 0.05);
            testCase.verifyEqual(diff(a.lowerLimitCI1986) / 2, (114.3 - 45.1) / 2, "AbsTol", 0.1);
            testCase.verifyEqual(diff(a.upperLimitCI1986) / 2, (110.1 - 40.9) / 2, "AbsTol", 0.1);
        end

        function testBloodPressureExampleOf1999(testCase)
            [observer, machine] = bloodPressure();
            a = limitsOfAgreement(observer, machine);
            testCase.verifyEqual([a.bias a.sd], [-16.29 19.61], "AbsTol", 0.005);
            testCase.verifyEqual([a.lowerLimit a.upperLimit], [-54.7 22.1], "AbsTol", 0.05);
            testCase.verifyEqual(a.seBias, 2.13, "AbsTol", 0.005);
            testCase.verifyEqual(a.biasCI, [-20.5 -12.1], "AbsTol", 0.05);
            % The paper takes the standard error of a limit as 1.71 times that of the bias.
            testCase.verifyEqual(a.seLimit, 3.64, "AbsTol", 0.02);
            testCase.verifyEqual(a.lowerLimitCI, [-61.9 -47.5], "AbsTol", 0.1);
            testCase.verifyEqual(a.upperLimitCI, [14.9 29.3], "AbsTol", 0.15);
        end

        function testBloodPressureWithoutTwoOutliersOf1999(testCase)
            [observer, machine] = bloodPressure();
            observer([78 80]) = NaN;
            a = limitsOfAgreement(observer, machine);
            testCase.verifyEqual(a.n, 83);
            % The paper prints the bias as -14.9, but the middle of its own limits is -14.3.
            testCase.verifyEqual([a.lowerLimit a.upperLimit], [-43.6 15.0], "AbsTol", 0.05);
            testCase.verifyEqual(a.bias, -14.3, "AbsTol", 0.05);
        end

        function testMatchesStoredBlandAltmanLeh(testCase)
            % R BlandAltmanLeh 0.3.1, from validation/blandAltmanReference.R: bias, SD, limits, bias interval,
            % and the 1986 intervals of the limits.
            [wright, miniWright] = peakFlow();
            [observer, machine] = bloodPressure();
            verifyMatchesR(testCase, wright, miniWright, [-2.117647058824 38.765129873607 -78.097301611094 ...
                73.862007493447 -22.048837696645 17.813543578998 ...
                -112.619136451142 -43.575466771046 39.340172653399 108.383842333495]);
            verifyMatchesR(testCase, observer, machine, [-16.294117647059 19.610992744238 -54.731663425766 ...
                22.143428131648 -20.524110780758 -12.064124513360 ...
                -62.058226449000 -47.405100402531 14.816865108414 29.469991154883]);
        end

        function testMatchesLiveBlandAltmanLeh(testCase)
            exe = concordance.internal.findRscript();
            testCase.assumeTrue(exe ~= "", "Rscript not found.");
            [status, ~] = system(char("""" + exe + """ -e ""library(BlandAltmanLeh)"""));
            testCase.assumeEqual(status, 0, "R package BlandAltmanLeh not installed.");
            script = fullfile(fileparts(mfilename("fullpath")), "..", "validation", "blandAltmanReference.R");
            testCase.assumeTrue(isfile(script), "validation/ is not here (installed copy).");
            [status, output] = system(char(concordance.internal.rscriptCommand(exe, script)));
            testCase.assertEqual(status, 0, output);
            values = @(name) sscanf(extractBetween(string(output), name + " ", newline), "%f").';
            [wright, miniWright] = peakFlow();
            [observer, machine] = bloodPressure();
            verifyMatchesR(testCase, wright, miniWright, values("peakFlow"));
            verifyMatchesR(testCase, observer, machine, values("bloodPressure"));
        end

        function testStandardErrorOfALimit(testCase)
            % Differences -1, 0, 1 have SD 1, so the variance is 1/3 + 1.96^2 / 4.
            a = limitsOfAgreement([-1; 0; 1], [0; 0; 0]);
            testCase.verifyEqual(a.seLimit, sqrt(1/3 + 1.96^2 / 4), "AbsTol", 1e-12);
            testCase.verifyEqual(a.seLimit1986, 1, "AbsTol", 1e-12);   % 3/n = 1 at n = 3
        end

        function testAlphaChangesTheIntervalsOnly(testCase)
            [wright, miniWright] = peakFlow();
            a = limitsOfAgreement(wright, miniWright);
            b = limitsOfAgreement(wright, miniWright, 0.10);
            testCase.verifyEqual([b.lowerLimit b.upperLimit], [a.lowerLimit a.upperLimit]);
            t = 1.745883676276249;   % upper 5% point of Student's t, 16 degrees of freedom
            testCase.verifyEqual(b.biasCI, b.bias + t * b.seBias * [-1 1], "AbsTol", 1e-9);
            testCase.verifyEqual(b.lowerLimitCI, b.lowerLimit + t * b.seLimit * [-1 1], "AbsTol", 1e-9);
            testCase.verifyEqual(b.upperLimitCI, b.upperLimit + t * b.seLimit * [-1 1], "AbsTol", 1e-9);
            testCase.verifyEqual(b.lowerLimitCI1986, b.lowerLimit + t * b.seLimit1986 * [-1 1], "AbsTol", 1e-9);
            testCase.verifyEqual(b.upperLimitCI1986, b.upperLimit + t * b.seLimit1986 * [-1 1], "AbsTol", 1e-9);
            testCase.verifyEqual(b.alpha, 0.10);
        end

        function testSwappingTheInputsMirrorsTheLimits(testCase)
            [wright, miniWright] = peakFlow();
            a = limitsOfAgreement(wright, miniWright);
            b = limitsOfAgreement(miniWright, wright);
            testCase.verifyEqual(b.bias, -a.bias, "AbsTol", 1e-12);
            testCase.verifyEqual([b.lowerLimit b.upperLimit], -[a.upperLimit a.lowerLimit], "AbsTol", 1e-12);
            testCase.verifyEqual(b.lowerLimitCI, -fliplr(a.upperLimitCI), "AbsTol", 1e-12);
        end

        function testLogsGiveLimitsForTheRatio(testCase)
            [~, y] = bloodPressure();
            a = limitsOfAgreement(log(1.25 * y), log(y));
            testCase.verifyEqual(exp([a.bias a.lowerLimit a.upperLimit]), [1.25 1.25 1.25], "AbsTol", 1e-12);
        end

        function testDifferenceAndAverageAreReturnedForAPlot(testCase)
            a = limitsOfAgreement([10; NaN; 30; 50], [12; 20; 20; 40]);
            testCase.verifyEqual(a.difference, [-2; 10; 10]);
            testCase.verifyEqual(a.average, [11; 25; 45]);
            testCase.verifyEqual(a.n, 3);
        end

        function testNaNInTheSecondInputRemovesThePair(testCase)
            a = limitsOfAgreement([10; 5; 30; 50], [12; NaN; 20; 40]);
            testCase.verifyEqual(a.difference, [-2; 10; 10]);
        end

        function testIdenticalInputsAgreeExactly(testCase)
            a = limitsOfAgreement((1:10)', (1:10)');
            testCase.verifyEqual([a.bias a.sd a.lowerLimit a.upperLimit a.seLimit], zeros(1, 5));
        end

        function testRowInputsAreAccepted(testCase)
            [wright, miniWright] = peakFlow();
            testCase.verifyEqual(limitsOfAgreement(wright', miniWright'), limitsOfAgreement(wright, miniWright));
        end

        function testInputErrors(testCase)
            x = (1:10)';
            testCase.verifyError(@() limitsOfAgreement(x, x(1:9)), "limitsOfAgreement:UnequalLength");
            testCase.verifyError(@() limitsOfAgreement([1; 2; NaN], [1; 2; 3]), "limitsOfAgreement:InsufficientData");
            testCase.verifyError(@() limitsOfAgreement([x; Inf], [x; 1]), "limitsOfAgreement:NonFiniteInput");
            testCase.verifyError(@() limitsOfAgreement([x; 1], [x; -Inf]), "limitsOfAgreement:NonFiniteInput");
            testCase.verifyError(@() limitsOfAgreement(x, x, 0), "MATLAB:validators:mustBeInRange");
            testCase.verifyError(@() limitsOfAgreement(x, x, 1), "MATLAB:validators:mustBeInRange");
        end

        function testPrintedSummary(testCase)
            [observer, machine] = bloodPressure();
            printed = string(evalc("limitsOfAgreement(observer, machine, 0.10);"));
            a = limitsOfAgreement(observer, machine, 0.10);
            testCase.verifySubstring(printed, "90% confidence interval");
            testCase.verifySubstring(printed, sprintf("-16.29   [%.4g, %.4g]", a.biasCI));
            testCase.verifySubstring(printed, sprintf("-54.73   [%.4g, %.4g]", a.lowerLimitCI));
            testCase.verifySubstring(printed, sprintf("22.14   [%.4g, %.4g]", a.upperLimitCI));
            testCase.verifySubstring(printed, sprintf("-54.73   [%.4g, %.4g]", a.lowerLimitCI1986));
            testCase.verifySubstring(printed, sprintf("22.14   [%.4g, %.4g]", a.upperLimitCI1986));
            testCase.verifySubstring(printed, "N = 85");
        end
    end
end

function verifyMatchesR(testCase, y1, y2, fromR)
a = limitsOfAgreement(y1, y2);
testCase.verifyEqual([a.bias a.sd a.lowerLimit a.upperLimit a.biasCI a.lowerLimitCI1986 a.upperLimitCI1986], ...
    fromR, "AbsTol", 1e-9);
end

function [wright, miniWright] = peakFlow()
% Bland and Altman (1986): first reading of 17 people with each meter, l/min.
wright = [494 395 516 434 476 557 413 442 650 433 417 656 267 478 178 423 427]';
miniWright = [512 430 520 428 500 600 364 380 658 445 432 626 260 477 259 350 451]';
end

function [observer, machine] = bloodPressure()
% Bland and Altman (1999, Table 1): first systolic reading of 85 people by
% observer J and by machine S, mmHg.
observer = [100 108  76 108 124 122 116 114 100 108 100 108 112 104 106 122 100 ...
            118 140 150 166 148 174 174 140 128 146 146 220 208  94 114 126 124 ...
            110  90 106 218 130 136 100 100 124 164 100 136 114 148 160  84 156 ...
            110 100 100  86 106 108 168 166 146 204  96 134 138 134 156 124 114 ...
            112 112 202 132 158  88 170 182 112 120 110 112 154 116 108 106 122]';
machine  = [122 121  95 127 140 139 122 130 119 126 107 123 131 123 127 142 104 ...
            117 139 143 181 149 173 160 158 139 153 138 228 190 103 131 131 126 ...
            121  97 116 215 141 153 113 109 145 192 112 152 141 206 151 112 162 ...
            117 119 136 112 120 117 194 167 173 228  77 154 154 145 200 188 149 ...
            136 128 204 184 163  93 178 202 162 227 133 202 158 124 114 137 121]';
end
