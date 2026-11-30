function mutationCheck_v001(ref)
%MUTATIONCHECK_V001 Mutate a temporary copy of linCCC and run its tests.
%   mutationCheck_v001()          working-tree code and tests
%   mutationCheck_v001("ce2f616") code and tests at that commit
%   The repository is never modified. The legacy test is left disabled.
arguments, ref (1,1) string = "worktree", end
root = fileparts(fileparts(mfilename("fullpath")));
setenv("CONCORDANCE_LEGACY_DIR", "");
tmp = string(tempname); mkdir(fullfile(tmp,"toolbox")); mkdir(fullfile(tmp,"tests"));
clean = onCleanup(@() rmdir(tmp, "s"));
for f = ["toolbox/linCCC.m" "tests/testLinCCC.m"]
    if ref == "worktree"
        copyfile(fullfile(root,f), fullfile(tmp,f));
    else
        [st,out] = system(sprintf('git -C "%s" show %s:%s > "%s"', root, ref, f, fullfile(tmp,f))); assert(st==0, "%s", out);
    end
end
codeFile = fullfile(tmp,"toolbox","linCCC.m"); src = string(fileread(codeFile));
mut = [ ...
 "none (control)",  "linCCC", "linCCC"
 "n-1 variances",   "var1 = var(y1, 1);", "var1 = var(y1, 0);"
 "cov n-1",         "(y2 - mu2)) / n;", "(y2 - mu2)) / (n - 1);"
 "drop mean term",  " + (mu1 - mu2)^2;", ";"
 "Cb wrong",        "(v + 1 / v + u^2)", "(v + 1 / v)"
 "u sign",          "u = (mu1 - mu2) /", "u = (mu2 - mu1) /"
 "v inverted",      "v = sigma1 / sigma2;", "v = sigma2 / sigma1;"
 "alpha ignored",   "norminv(1 - alpha / 2)", "1.959964"
 "one-sided z",     "norminv(1 - alpha / 2)", "norminv(1 - alpha)"
 "1/n for 1/(n-2)", "(1 / (n - 2))", "(1 / n)"
 "SE x3",           "seZ = sqrt(varZ);", "seZ = 3*sqrt(varZ);"
 "SE /5",           "seZ = sqrt(varZ);", "seZ = sqrt(varZ)/5;"
 "NaN y1 only",     "~isnan(y1) & ~isnan(y2)", "~isnan(y1)"];
fprintf("ref %s\n", ref); survived = 0;
addpath(fullfile(tmp,"toolbox")); back = onCleanup(@() rmpath(fullfile(tmp,"toolbox")));
for i = 1:size(mut,1)
    assert(contains(src, mut(i,2)), "mutation target missing: %s", mut(i,1));
    writelines(replace(src, mut(i,2), mut(i,3)), codeFile); clear linCCC testLinCCC; rehash
    evalc('R = runtests(fullfile(tmp,"tests","testLinCCC.m"));');
    n = sum([R.Failed]);
    if i == 1, fprintf("%-16s failed %2d of %d (incomplete %d)\n", mut(i,1), n, numel(R), sum([R.Incomplete]));
    else
        if n == 0, st = "SURVIVED"; survived = survived + 1; else, st = "caught"; end
        fprintf("%-16s failed %2d : %s\n", mut(i,1), n, st);
    end
end
fprintf("MUTATION %d of %d survived\n", survived, size(mut,1)-1);
end
