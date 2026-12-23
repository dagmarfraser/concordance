function checkReadmeQuickStart()
%CHECKREADMEQUICKSTART Run the README quick start and the figures it quotes.
root = fileparts(fileparts(mfilename("fullpath")));
addpath(fullfile(root, "toolbox"));
% The README quick start uses rng(1); a single fixed seed is enough for a documentation example.
rng(1);
methodA = randn(30, 1) * 10 + 100;
methodB = methodA + randn(30, 1) * 3;
result = linCCC(methodA, methodB);
fprintf('CCC = %.4f, 95%% CI [%.4f, %.4f]\n', result.ccc, result.LowerCI, result.UpperCI);
linCCC(methodA, methodB, 0.01)
linCCC(methodA, methodB);
limitsOfAgreement(methodA, methodB);
kooLiBand([0.81 0.93])
a = limitsOfAgreement(methodA, methodB);
fprintf('bias %.2f, limits %.2f to %.2f\n', a.bias, a.lowerLimit, a.upperLimit);
q = linCCC(methodA, methodB, 0.05, CompareR=true);
disp(q.rInfo)
end
