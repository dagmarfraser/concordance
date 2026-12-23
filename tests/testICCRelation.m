classdef testICCRelation < matlab.unittest.TestCase
%TESTICCRELATION Checks the README section "Relation to the intraclass correlation".
%
% Toolbox: concordance
% The ICC forms are computed here from the two-way ANOVA mean squares
% (McGraw and Wong, 1996), so the toolbox itself is not changed. Each test
% checks one sentence of the README.

    properties (Constant)
        Pefr1 = [494,395,516,434,476,557,413,442,650,433,417,656,267,478,178,423,427]';
        Pefr2 = [512,430,520,428,500,600,364,380,658,445,432,626,260,477,259,350,451]';
    end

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
        function testCCCIsRTimesCb(testCase)
            s = linCCC(testCase.Pefr1, testCase.Pefr2);
            testCase.verifyEqual(s.ccc, s.r * s.Cb, "RelTol", 1e-12);
        end

        function testICCAFromCCC(testCase)
            s = linCCC(testCase.Pefr1, testCase.Pefr2);
            n = numel(testCase.Pefr1);
            m = iccForms(testCase.Pefr1, testCase.Pefr2);
            testCase.verifyEqual(m.iccA, s.ccc / (1 - (1 - s.ccc) / n), "RelTol", 1e-12);
        end

        function testICCAFromCCCOnRandomSmallSamples(testCase)
            % The relation is exact at any n, with any shift and any difference in scale.
            warningState = warning("off", "linCCC:SmallSample");
            testCase.addTeardown(@() warning(warningState));
            rng(20261223);
            for i = 1:2000
                n = randi([5 40]);
                y1 = randn(n, 1);
                y2 = 2*rand*y1 + rand*randn(n, 1) + randn;
                ccc = linCCC(y1, y2).ccc;
                testCase.verifyEqual(iccForms(y1, y2).iccA, ccc / (1 - (1 - ccc) / n), "AbsTol", 1e-12);
            end
        end

        function testVisitShiftLowersCCCButNotConsistencyICC(testCase)
            y1 = testCase.Pefr1;
            y2 = testCase.Pefr2;
            before = iccForms(y1, y2);
            after = iccForms(y1, y2 + 50);
            testCase.verifyEqual(after.iccC, before.iccC, "RelTol", 1e-12);
            testCase.verifyLessThan(after.iccA, before.iccA - 0.05);
            sBefore = linCCC(y1, y2);
            sAfter = linCCC(y1, y2 + 50);
            testCase.verifyLessThan(sAfter.ccc, sBefore.ccc - 0.05);
            testCase.verifyEqual(sAfter.r, sBefore.r, "RelTol", 1e-12);
        end

        function testConsistencyICCIsCCCWhenVisitMeansEqual(testCase)
            y1 = testCase.Pefr1;
            y2 = testCase.Pefr2 - mean(testCase.Pefr2) + mean(y1);
            m = iccForms(y1, y2);
            s = linCCC(y1, y2);
            testCase.verifyEqual(m.iccC, s.ccc, "RelTol", 1e-12);
            testCase.verifyEqual(m.iccC, s.r * s.Cb, "RelTol", 1e-12);
            % ...but not when they differ (the original PEFR data).
            m0 = iccForms(testCase.Pefr1, testCase.Pefr2);
            s0 = linCCC(testCase.Pefr1, testCase.Pefr2);
            testCase.verifyGreaterThan(m0.iccC, s0.ccc);
        end

        function testSEMFromICCEqualsVarianceComponentRoute(testCase)
            % A visit shift of 30 L/min (SD of the differences is about 38).
            m = iccForms(testCase.Pefr1, testCase.Pefr2 + 30);
            % Consistency form: visit bias is outside the SEM.
            testCase.verifyEqual(m.sdC * sqrt(1 - m.iccC), sqrt(m.varError), "RelTol", 1e-12);
            % Absolute-agreement form: visit bias is inside the SEM.
            testCase.verifyEqual(m.sdA * sqrt(1 - m.iccA), ...
                sqrt(m.varVisit + m.varError), "RelTol", 1e-12);
            testCase.verifyGreaterThan(m.sdA * sqrt(1 - m.iccA), m.sdC * sqrt(1 - m.iccC));
            % The bias-in route is Weir's (2005) 1-way SEM, sqrt of the within-subjects mean square.
            testCase.verifyEqual(sqrt(m.varVisit + m.varError), sqrt(m.msW), "RelTol", 1e-12);
        end

        function testRepeatedMeasuresANOVALinks(testCase)
            % Two visits: SEM = sqrt(MS_error) = SD of the differences / sqrt(2),
            % and the visits F test is the paired t-test squared.
            y1 = testCase.Pefr1;
            y2 = testCase.Pefr2 + 30;
            m = iccForms(y1, y2);
            d = y2 - y1;
            testCase.verifyEqual(sqrt(m.varError), std(d) / sqrt(2), "RelTol", 1e-12);
            t = mean(d) / (std(d) / sqrt(numel(d)));
            testCase.verifyEqual(m.fVisits, t^2, "RelTol", 1e-12);
        end

        function testMDCFromSEM(testCase)
            % Exact: with two visits, 1.96 x sqrt(2) x SEM = 1.96 x SD of the differences.
            m = iccForms(testCase.Pefr1, testCase.Pefr2);
            d = testCase.Pefr2 - testCase.Pefr1;
            mdc = 1.96 * sqrt(2) * sqrt(m.varError);
            testCase.verifyEqual(mdc, 1.96 * std(d), "RelTol", 1e-12);
            % Simulation: with no real change, about 5% of people exceed the MDC.
            rng(20261210);
            n = 2e5;
            sem = 0.7;
            t = 10 * randn(n, 1);
            y1 = t + sem * randn(n, 1);
            y2 = t + sem * randn(n, 1);
            testCase.verifyEqual(mean(abs(y2 - y1) > 1.96 * sqrt(2) * sem), 0.05, "AbsTol", 0.003);
        end

        function testAttenuationOfGroupEffectBySqrtICC(testCase)
            % Simulation: true effect size 0.5, reliability 0.6.
            rng(20261208);
            n = 2e5;
            icc = 0.6;
            dTrue = 0.5;
            sdErr = sqrt((1 - icc) / icc);           % true-score SD is 1
            a = randn(n, 1) + sdErr * randn(n, 1);
            b = dTrue + randn(n, 1) + sdErr * randn(n, 1);
            dObs = (mean(b) - mean(a)) / sqrt((var(a) + var(b)) / 2);
            testCase.verifyEqual(dObs, dTrue * sqrt(icc), "AbsTol", 0.01);
        end

        function testANCOVASlopeAndResidualSD(testCase)
            % Simulation: two visits with equal spread, reliability 0.7.
            rng(20261209);
            n = 2e5;
            icc = 0.7;
            sdErr = sqrt((1 - icc) / icc);
            t = randn(n, 1);
            y1 = t + sdErr * randn(n, 1);
            y2 = 3 + t + sdErr * randn(n, 1);       % a visit shift does not matter here
            beta = [ones(n, 1) y1] \ y2;
            resid = y2 - [ones(n, 1) y1] * beta;
            m = iccForms(y1, y2);
            sdAll = sqrt((var(y1) + var(y2)) / 2);
            testCase.verifyEqual(beta(2), m.iccC, "AbsTol", 0.005);
            testCase.verifyEqual(std(resid), sdAll * sqrt(1 - m.iccC^2), "RelTol", 0.005);
        end

        function testMixedModelGivesICCAndSEM(testCase)
            % Balanced data with subject variance above error: REML equals the ANOVA estimates.
            testCase.assumeTrue(exist("fitlme", "file") == 2, ...
                "Statistics and Machine Learning Toolbox not available.");
            y1 = testCase.Pefr1;
            y2 = testCase.Pefr2 + 30;
            n = numel(y1);
            tbl = table([y1; y2], categorical([ones(n,1); 2*ones(n,1)]), ...
                categorical([(1:n)'; (1:n)']), 'VariableNames', {'y', 'visit', 'subject'});
            lme = fitlme(tbl, 'y ~ visit + (1|subject)', 'FitMethod', 'REML');
            [psi, mse] = covarianceParameters(lme);
            m = iccForms(y1, y2);
            testCase.verifyEqual(sqrt(mse), sqrt(m.varError), "RelTol", 1e-6);
            testCase.verifyEqual(psi{1} / (psi{1} + mse), m.iccC, "RelTol", 1e-6);
        end
    end
end

function m = iccForms(y1, y2)
% Two-way ANOVA, n subjects by k = 2 visits, one value per cell.
Y = [y1(:) y2(:)];
[n, k] = size(Y);
g = mean(Y, "all");
ssRows = k * sum((mean(Y, 2) - g).^2);
ssCols = n * sum((mean(Y, 1) - g).^2);
ssErr = sum((Y - g).^2, "all") - ssRows - ssCols;
msR = ssRows / (n - 1);
msC = ssCols / (k - 1);
msE = ssErr / ((n - 1) * (k - 1));
m.iccC = (msR - msE) / (msR + (k - 1) * msE);                      % ICC(C,1) = ICC(3,1)
m.iccA = (msR - msE) / (msR + (k - 1) * msE + k * (msC - msE) / n); % ICC(A,1)
varSubject = (msR - msE) / k;
m.varVisit = (msC - msE) / n;
m.varError = msE;
m.fVisits = msC / msE;                                          % visits F test
m.msW = (ssCols + ssErr) / (n * (k - 1));                       % 1-way within-subjects MS
m.sdC = sqrt(varSubject + m.varError);              % total SD the C form refers to
m.sdA = sqrt(varSubject + m.varVisit + m.varError); % total SD the A form refers to
end
