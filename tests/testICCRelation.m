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
            toolboxDir = fullfile(fileparts(mfilename("fullpath")), "..", "toolbox");
            addpath(toolboxDir);
            testCase.addTeardown(@() rmpath(toolboxDir));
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

        function testVisitShiftLowersCCCButNotConsistencyICC(testCase)
            y1 = testCase.Pefr1; y2 = testCase.Pefr2;
            before = iccForms(y1, y2);
            after = iccForms(y1, y2 + 50);
            testCase.verifyEqual(after.iccC, before.iccC, "RelTol", 1e-12);
            testCase.verifyLessThan(after.iccA, before.iccA - 0.05);
            sBefore = linCCC(y1, y2); sAfter = linCCC(y1, y2 + 50);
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
            y1 = testCase.Pefr1; y2 = testCase.Pefr2 + 30;
            m = iccForms(y1, y2);
            d = y2 - y1;
            testCase.verifyEqual(sqrt(m.varError), std(d) / sqrt(2), "RelTol", 1e-12);
            t = mean(d) / (std(d) / sqrt(numel(d)));
            testCase.verifyEqual(m.fVisits, t^2, "RelTol", 1e-12);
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
