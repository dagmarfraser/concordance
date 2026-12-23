classdef testKooLiBand < matlab.unittest.TestCase
%TESTKOOLIBAND Unit tests for kooLiBand.m.
%
% Toolbox: concordance

    methods (TestClassSetup)
        function addToolboxPath(testCase)
            % release/installCheck runs a copy of this file with no toolbox folder beside it. The
            % installed toolbox is then the one tested.
            toolboxDir = fullfile(fileparts(mfilename("fullpath")), "..", "toolbox");
            if isfolder(toolboxDir)
                testCase.applyFixture(matlab.unittest.fixtures.PathFixture(toolboxDir));
            end
            testCase.assertNotEmpty(which("kooLiBand"), "The concordance toolbox is not on the path.");
        end
    end

    methods (Test)
        function testOneBand(testCase)
            testCase.verifyEqual(kooLiBand([0.91 0.99]), "Excellent");
            testCase.verifyEqual(kooLiBand([0.76 0.89]), "Good");
            testCase.verifyEqual(kooLiBand([0.51 0.74]), "Moderate");
            testCase.verifyEqual(kooLiBand([-0.20 0.49]), "Poor");
        end

        function testTwoBands(testCase)
            testCase.verifyEqual(kooLiBand([0.81 0.93]), "Good to excellent");
            testCase.verifyEqual(kooLiBand([0.60 0.80]), "Moderate to good");
            testCase.verifyEqual(kooLiBand([0.40 0.60]), "Poor to moderate");
            testCase.verifyEqual(kooLiBand([0.40 0.95]), "Poor to excellent");
        end

        function testValuesOnTheCuts(testCase)
            % Koo and Li: "less than 0.5" is poor and "greater than 0.90" is excellent.
            testCase.verifyEqual(kooLiBand([0.50 0.50]), "Moderate");
            testCase.verifyEqual(kooLiBand([0.75 0.75]), "Good");
            testCase.verifyEqual(kooLiBand([0.90 0.90]), "Good");
        end

        function testNoIntervalGivesMissing(testCase)
            testCase.verifyTrue(ismissing(kooLiBand([NaN NaN])));
            testCase.verifyTrue(ismissing(kooLiBand([0.8 NaN])));
        end

        function testInvalidLimitsError(testCase)
            testCase.verifyError(@() kooLiBand([0.9 0.8]), "kooLiBand:InvalidLimits");
            testCase.verifyError(@() kooLiBand([0.9 1.1]), "kooLiBand:InvalidLimits");
            testCase.verifyError(@() kooLiBand([-1.1 0.9]), "kooLiBand:InvalidLimits");
        end
    end
end
