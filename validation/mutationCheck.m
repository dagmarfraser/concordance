function mutationCheck()
%MUTATIONCHECK Mutate a temporary copy of the toolbox and run its tests.
%   The 12 mutations of the first check plus mutations of the warning and
%   R-comparison code. The repository is never modified. The legacy test
%   stays disabled. Prints one line per mutant.
root = fileparts(fileparts(mfilename("fullpath")));
setenv("CONCORDANCE_LEGACY_DIR", "");
copyFolder = string(tempname);
mkdir(copyFolder);
removeCopy = onCleanup(@() rmdir(copyFolder, "s"));
copyfile(fullfile(root, "toolbox"), fullfile(copyFolder, "toolbox"));
mkdir(fullfile(copyFolder, "tests"));
copyfile(fullfile(root, "tests", "testLinCCC.m"), fullfile(copyFolder, "tests"));

L = "linCCC.m";
F = "+concordance/+internal/findRscript.m";
C = "+concordance/+internal/rscriptCommand.m";
T = "+concordance/+internal/rscriptText.m";
W = "+concordance/+internal/warnIfUntestedPlatform.m";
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
     """LowerCI"", values(2), ""UpperCI"", values(3)", ...
     """LowerCI"", values(3), ""UpperCI"", values(2)"
 "override falls back", F, ...
     "    return" + newline + "end" + newline + "if isWindows", ...
     "    if exe ~= """", return, end" + newline + "end" + newline + "if isWindows"
 "win separator",   F, "separator = "";""", "separator = "":"""
 "no Windows warn", W, "if isWindows", "if false"
 "no call",         C, """call """"""", """"""""""
 "no unix escape",  C, "replace(s, ""'"", ""'\''"")", "s"
 "backslashes kept",T, "replace(f, ""\"", ""/"")", "f"
 "label from CCC",  L, "oneSidedLimit = tanh(Z - norminv(0.95) * seZ);", "oneSidedLimit = ccc;"
 "label two-sided", L, "oneSidedLimit = tanh(Z - norminv(0.95) * seZ);", "oneSidedLimit = LowerCI;"
 "no label check",  L, "if isnan(oneSidedLimit)", "if false"
 "band 0.99",       L, "oneSidedLimit > 0.99", "oneSidedLimit > 0.98"
 "band 0.95",       L, "oneSidedLimit > 0.95", "oneSidedLimit > 0.94"
 "band 0.90",       L, "oneSidedLimit > 0.90", "oneSidedLimit > 0.89"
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
    clear linCCC testLinCCC
    clear functions %#ok<CLFUNC>
    rehash
    evalc('results = runtests(fullfile(copyFolder, "tests", "testLinCCC.m"));');
    writelines(src, target);
    nFailed = sum([results.Failed]);
    if i == 1
        fprintf("%-20s failed %2d of %d (incomplete %d)\n", name, nFailed, numel(results), ...
            sum([results.Incomplete]));
    else
        if nFailed == 0
            state = "SURVIVED";
            nSurvived = nSurvived + 1;
        else
            state = "caught";
        end
        fprintf("%-20s failed %2d : %s\n", name, nFailed, state);
    end
end
fprintf("MUTATION %d of %d survived (first 12 are the v001 set)\n", nSurvived, size(mutants, 1) - 1);
end
