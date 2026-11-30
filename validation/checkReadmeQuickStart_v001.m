function checkReadmeQuickStart_v001()
%CHECKREADMEQUICKSTART_V001 Run the README quick start and the figures it quotes.
root = fileparts(fileparts(mfilename("fullpath"))); addpath(fullfile(root, "toolbox"));
rng(1);
methodA = randn(30, 1) * 10 + 100;
methodB = methodA + randn(30, 1) * 3;
result = linCCC(methodA, methodB);
fprintf('CCC = %.4f, 95%% CI [%.4f, %.4f]\n', result.ccc, result.LowerCI, result.UpperCI);
linCCC(methodA, methodB, 0.01)
linCCC(methodA, methodB);
q = linCCC(methodA, methodB, 0.05, CompareR=true); disp(q.rInfo)
end
