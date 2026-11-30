function mutationCheck_v002()
%MUTATIONCHECK_V002 Mutate a temporary copy of the toolbox and run its tests.
%   The 12 mutations of v001 plus mutations of the warning and R-comparison
%   code. The repository is never modified. Legacy test left disabled.
root = fileparts(fileparts(mfilename("fullpath")));
setenv("CONCORDANCE_LEGACY_DIR", "");
tmp = string(tempname); mkdir(tmp);
clean = onCleanup(@() rmdir(tmp, "s"));
copyfile(fullfile(root,"toolbox"), fullfile(tmp,"toolbox"));
mkdir(fullfile(tmp,"tests")); copyfile(fullfile(root,"tests","testLinCCC.m"), fullfile(tmp,"tests"));
L = "linCCC.m"; F = "+concordance/+internal/findRscript.m";
C = "+concordance/+internal/rscriptCommand.m"; T = "+concordance/+internal/rscriptText.m";
mut = [ ...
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
 "fail = available",L, "struct(""available"", false, ""ccc"", NaN, ""gap""", "struct(""available"", true, ""ccc"", NaN, ""gap"""
 "silent failure",  L, "warning(id, ""%s"",", "disp("""" + "
 "DescTools code",  L, "if status == 3", "if status == 33"
 "no CCC check",    L, "if ~isfinite(values(1))", "if false"
 "R bounds swapped",L, """LowerCI"", values(2), ""UpperCI"", values(3)", """LowerCI"", values(3), ""UpperCI"", values(2)"
 "override falls back", F, "    return" + newline + "end" + newline + "if isWindows", "    if exe ~= """", return, end" + newline + "end" + newline + "if isWindows"
 "win separator",   F, "separator = "";""", "separator = "":"""
 "no Windows warn", "+concordance/+internal/warnIfUntestedPlatform.m", "if isWindows", "if false"
 "no call",         C, """call """"""", """"""""""
 "no unix escape",  C, "replace(s, ""'"", ""'\''"")", "s"
 "backslashes kept",T, "replace(f, ""\"", ""/"")", "f"
 "alpha not 1-a",   T, "conf.level = 1 - %.17g", "conf.level = 0.95 + 0*%.17g"];
addpath(fullfile(tmp,"toolbox")); back = onCleanup(@() rmpath(fullfile(tmp,"toolbox")));
survived = 0;
for i = 1:size(mut,1)
    file = fullfile(tmp, "toolbox", mut(i,2)); src = string(fileread(file));
    assert(contains(src, mut(i,3)), "mutation target missing: %s", mut(i,1));
    writelines(replace(src, mut(i,3), mut(i,4)), file); clear linCCC testLinCCC; clear functions; rehash
    evalc('R = runtests(fullfile(tmp,"tests","testLinCCC.m"));');
    writelines(src, file);
    n = sum([R.Failed]);
    if i == 1
        fprintf("%-20s failed %2d of %d (incomplete %d)\n", mut(i,1), n, numel(R), sum([R.Incomplete]));
    else
        if n == 0, st = "SURVIVED"; survived = survived + 1; else, st = "caught"; end
        fprintf("%-20s failed %2d : %s\n", mut(i,1), n, st);
    end
end
fprintf("MUTATION %d of %d survived (first 12 are the v001 set)\n", survived, size(mut,1)-1);
end
