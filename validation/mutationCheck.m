function mutationCheck()
%MUTATIONCHECK Mutate a temporary copy of the toolbox and run its tests.
%   Each mutant is one deliberate error, run against the test file of the function
%   it is in. The repository is never modified.
%   Prints one line per mutant.
root = fileparts(fileparts(mfilename("fullpath")));
copyFolder = string(tempname);
mkdir(copyFolder);
removeCopy = onCleanup(@() rmdir(copyFolder, "s"));
copyfile(fullfile(root, "toolbox"), fullfile(copyFolder, "toolbox"));
mkdir(fullfile(copyFolder, "tests"));
for testFile = ["testLinCCC.m" "testKooLiBand.m" "testLimitsOfAgreement.m"]
    copyfile(fullfile(root, "tests", testFile), fullfile(copyFolder, "tests"));
end

L = "linCCC.m";
F = "+concordance/+internal/findRscript.m";
C = "+concordance/+internal/rscriptCommand.m";
T = "+concordance/+internal/rscriptText.m";
W = "+concordance/+internal/warnIfUntestedPlatform.m";
K = "kooLiBand.m";
A = "limitsOfAgreement.m";
% Each row: mutant name, file, the exact text replaced, the replacement. The first row changes nothing.
mutants = [ ...
 "none (control)",  L, "linCCC", "linCCC"
 "n-1 variances",   L, "var1 = var(y1, 1);", "var1 = var(y1, 0);"
 "cov n-1",         L, "(y2 - mu2)) / n;", "(y2 - mu2)) / (n - 1);"
 "drop mean term",  L, " + (mu1 - mu2)^2;", ";"
 "Cb wrong",        L, "(v + 1 / v + u^2)", "(v + 1 / v)"
 "u sign",          L, "u = (mu1 - mu2) /", "u = (mu2 - mu1) /"
 "v inverted",      L, "v = sigma1 / sigma2;", "v = sigma2 / sigma1;"
 "alpha ignored",   L, "norminv(1 - alpha / 2)", "1.959964"
 "one-sided z",     L, "norminv(1 - alpha / 2)", "norminv(1 - alpha)"
 "1/n for 1/(n-2)", L, "(1 / (n - 2))", "(1 / n)"
 "SE x3",           L, "seZ = sqrt(varZ);", "seZ = 3*sqrt(varZ);"
 "SE /5",           L, "seZ = sqrt(varZ);", "seZ = sqrt(varZ)/5;"
 "NaN y1 only",     L, "~isnan(y1) & ~isnan(y2)", "~isnan(y1)"
 "u4 term sign",    L, "- ccc^2 * Cb^2 * u^4", "+ ccc^2 * Cb^2 * u^4"
 "no const check",  L, "if all(y1 == y1(1)) || all(y2 == y2(1))", "if false"
 "no Inf check",    L, "if any(isinf(y1)) || any(isinf(y2))", "if false"
 "small n <= 20",   L, "if n < 20", "if n <= 20"
 "small n < 10",    L, "if n < 20", "if n < 10"
 "fail = available", L, ...
     "struct(""available"", false, ""ccc"", NaN, ""gap""", ...
     "struct(""available"", true, ""ccc"", NaN, ""gap"""
 "silent failure",  L, "warning(id, ""%s"",", "disp("""" + "
 "DescTools code",  L, "if status == 3", "if status == 33"
 "no CCC check",    L, "if ~isfinite(values(1))", "if false"
 "R bounds swapped", L, ...
     """cccCI"", values(2:3)", ...
     """cccCI"", values([3 2])"
 "override falls back", F, ...
     "    return" + newline + "end" + newline + "if isWindows", ...
     "    if exe ~= """", return, end" + newline + "end" + newline + "if isWindows"
 "no standard folders", F, "; extraFolders(:)]", "]"
 "standard folders first", F, "[strip(folders(folders ~= """"), """"""""); extraFolders(:)]", ...
     "[extraFolders(:); strip(folders(folders ~= """"), """""""")]"
 "standard on Windows", F, "extraFolders = strings(1, 0);", ""
 "one-sided pair",  L, "tanh(Z + zCrit * seZ * [-1 1])", "tanh(Z + zCrit * seZ * [0 1])"
 "pair reversed",   L, "tanh(Z + zCrit * seZ * [-1 1])", "tanh(Z + zCrit * seZ * [1 -1])"
 "win separator",   F, "separator = "";""", "separator = "":"""
 "no Windows warn", W, "if isWindows", "if false"
 "no call",         C, """call """"""", """"""""""
 "no unix escape",  C, "replace(s, ""'"", ""'\''"")", "s"
 "backslashes kept",T, "replace(f, ""\"", ""/"")", "f"
 "label from CCC",  L, "oneSidedLimit = tanh(Z - norminv(0.95) * seZ);", "oneSidedLimit = ccc;"
 "label two-sided", L, "oneSidedLimit = tanh(Z - norminv(0.95) * seZ);", "oneSidedLimit = cccCI(1);"
 "no label check",  L, "if isnan(oneSidedLimit)", "if false"
 "Koo-Li one-sided", L, "norminv(0.975) * seZ * [-1 1]", "norminv(0.95) * seZ * [-1 1]"
 "Koo-Li uses alpha", L, "norminv(0.975) * seZ * [-1 1]", "zCrit * seZ * [-1 1]"
 "Koo-Li no NaN print", L, "if ismissing(cccResults.kooLi)", "if false"
 "Koo-Li no NaN check", K, "if any(isnan(limits))", "if false"
 "Koo-Li one NaN",  K, "any(isnan(limits))", "all(isnan(limits))"
 "Koo-Li no order check", K, "limits(1) > limits(2) || ", ""
 "Koo-Li no range check", K, " || any(abs(limits) > 1)", ""
 "Koo-Li cut 0.50",  K, "(limits >= 0.50)", "(limits > 0.50)"
 "Koo-Li cut 0.75",  K, "(limits >= 0.75)", "(limits > 0.75)"
 "Koo-Li cut 0.90",  K, "(limits > 0.90)", "(limits >= 0.90)"
 "Koo-Li lower only", K, "if place(1) == place(2)", "if true"
 "limits: population SD", A, "std(difference)", "std(difference, 1)"
 "limits: 2 SD",    A, "bias - 1.96 * sd", "bias - 2 * sd"
 "limits: 2 SD up", A, "bias + 1.96 * sd", "bias + 2 * sd"
 "limits: 1986 as 1999", A, "sd * sqrt(3 / n)", "seLimit"
 "limits: 1986 n-1", A, "sqrt(3 / n)", "sqrt(3 / (n - 1))"
 "limits: 1986 CIs swapped", A, "upperLimitCI1986 = upperLimit +", "upperLimitCI1986 = lowerLimit +"
 "limits: 1986 SE", A, "sd * sqrt(1 / n + 1.96^2 / (2 * (n - 1)))", "sd * sqrt(3 / n)"
 "limits: SE n for n-1", A, "(2 * (n - 1))", "(2 * n)"
 "limits: SE of bias", A, "seBias = sd / sqrt(n)", "seBias = sd / sqrt(n - 1)"
 "limits: normal for t", A, "tinv(1 - alpha / 2, n - 1)", "norminv(1 - alpha / 2)"
 "limits: t on n",  A, "tinv(1 - alpha / 2, n - 1)", "tinv(1 - alpha / 2, n)"
 "limits: one-sided", A, "tinv(1 - alpha / 2, n - 1)", "tinv(1 - alpha, n - 1)"
 "limits: CIs swapped", A, "upperLimitCI = upperLimit +", "upperLimitCI = lowerLimit +"
 "limits: sign",    A, "difference = y1 - y2", "difference = y2 - y1"
 "limits: average", A, "(y1 + y2) / 2", "y1"
 "limits: NaN y1 only", A, "~isnan(y1) & ~isnan(y2)", "~isnan(y1)"
 "limits: NaN y2 only", A, "~isnan(y1) & ~isnan(y2)", "~isnan(y2)"
 "limits: 2 pairs", A, "if n < 3", "if n < 2"
 "limits: no Inf check", A, "if any(isinf(y1)) || any(isinf(y2))", "if false"
 "limits: print level", A, "100 * (1 - alpha)", "100 * alpha"
 "band 0.99",       L, "oneSidedLimit > 0.99", "oneSidedLimit > 0.98"
 "band 0.95",       L, "oneSidedLimit > 0.95", "oneSidedLimit > 0.94"
 "band 0.90",       L, "oneSidedLimit > 0.90", "oneSidedLimit > 0.89"
 "R bounds not checked", L, "elseif any(isfinite(ciMatlab) & ~isfinite(values(2:3)))", "elseif false"
 "R bounds: both only", L, "any(isfinite(ciMatlab) & ~isfinite(values(2:3)))", "all(isfinite(ciMatlab) & ~isfinite(values(2:3)))"
 "R bounds: ours ignored", L, "any(isfinite(ciMatlab) & ~isfinite(values(2:3)))", "any(~isfinite(values(2:3)))"
 "alpha not 1-a",   T, "conf.level = 1 - %.17g", "conf.level = 0.95 + 0*%.17g"];
addpath(fullfile(copyFolder, "toolbox"));
removePath = onCleanup(@() rmpath(fullfile(copyFolder, "toolbox")));
nSurvived = 0;
for i = 1:size(mutants, 1)
    [name, file, original, replacement] = deal(mutants(i, 1), mutants(i, 2), mutants(i, 3), mutants(i, 4));
    target = fullfile(copyFolder, "toolbox", file);
    src = string(fileread(target));
    assert(contains(src, original), "mutation target missing: %s", name);
    writelines(replace(src, original, replacement), target);
    % Clear cached functions so the tests load the mutant.
    clear functions %#ok<CLFUNC>
    rehash
    testFile = "testLinCCC.m";
    if file == K, testFile = "testKooLiBand.m"; end
    if file == A, testFile = "testLimitsOfAgreement.m"; end
    evalc('results = runtests(fullfile(copyFolder, "tests", testFile));');
    writelines(src, target);
    nFailed = sum([results.Failed]);
    if i == 1
        fprintf("%-22s failed %2d of %d (incomplete %d)\n", name, nFailed, numel(results), ...
            sum([results.Incomplete]));
    else
        if nFailed == 0
            state = "SURVIVED";
            nSurvived = nSurvived + 1;
        else
            state = "caught";
        end
        fprintf("%-22s failed %2d : %s\n", name, nFailed, state);
    end
end
fprintf("MUTATION %d of %d survived\n", nSurvived, size(mutants, 1) - 1);
end
