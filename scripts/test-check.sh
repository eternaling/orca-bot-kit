#!/usr/bin/env bash
# 检查器自己的变异测试（meta-test）
#
# 为什么要有：check.sh 是手写逻辑，本身从来没被检查过。历史上它退化成
# 「关键词存在性检查」而给出假绿灯（v1.5.4 就是），假绿灯比没有检查更危险——
# 一旦绿灯，就没人会再人工看那三处了。
#
# 每个样本只在临时副本注入。反例要匹配指定诊断，已知缺口与正例均应放行。
#
# 用法：bash scripts/test-check.sh            跑全部
#       bash scripts/test-check.sh --list     只列样本
set -u
# 修 #7：Windows/GBK 控制台下 python 打印中文会乱码（显示成 ????），
# 强制 python 用 UTF-8 输出；这比 chcp 65001 干净，不改动用户控制台码页。
export PYTHONIOENCODING=utf-8
cd "$(dirname "$0")/.." || exit 1

listing=0
if [ "${1:-}" = "--list" ]; then
  listing=1
else
  bash scripts/check.sh >/dev/null || { echo "基线检查失败，停止变异测试"; exit 1; }
  TMP=$(mktemp -d 2>/dev/null || mktemp -d -t testcheck) || exit 1
  trap 'rm -rf "$TMP"' EXIT
fi

pass=0; failn=0; gaps=0; good=0
run_sample() {
  local kind="$1" name="$2" pattern="$3" rc
  shift 3
  if [ "$listing" = 1 ]; then printf '%s\t%s\n' "$kind" "$name"; return; fi
  local dir="$TMP/$name" log="$TMP/$name.log"
  mkdir -p "$dir" && cp -r README.md AGENTS.md ROADMAP.md CHANGELOG.md VERSION orca-baseline.txt docs skills scripts standards templates "$dir/" || exit 1
  ( cd "$dir" && "$@" ) || { echo "[FAIL] $name 注入脚本失败"; failn=$((failn+1)); return; }
  ( cd "$dir" && bash scripts/check.sh ) > "$log" 2>&1
  rc=$?
  if [ "$kind" = BAD ] && [ "$rc" = 1 ] && grep -Eq "$pattern" "$log"; then
    echo "[OK] $name"; pass=$((pass+1))
  elif [ "$kind" = GAP ] && [ "$rc" = 0 ]; then
    echo "[GAP] $name"; gaps=$((gaps+1))
  elif [ "$kind" = GOOD ] && [ "$rc" = 0 ]; then
    echo "[GOOD] $name"; good=$((good+1))
  else
    echo "[FAIL] $name 预期 $kind $pattern，退出 $rc"; cat "$log"; failn=$((failn+1))
  fi
}
run_case() { run_sample BAD "$@"; }
run_case_gap() { run_sample GAP "$1" '' "${@:2}"; }
run_case_good() { run_sample GOOD "$1" '' "${@:2}"; }

# 块外语义由复核者判断。正例证明四选一仍可接受。
run_case_gap old-literal python scripts/mutations/grading-outside.py old-literal
run_case_gap paraphrase python scripts/mutations/grading-outside.py paraphrase
run_case_gap negation python scripts/mutations/grading-outside.py negation
# 标记块内的要素被削弱
run_case drop-elements 'README.md.*与 standards' python scripts/mutations/drop-elements.py

# 标记块内的要素被改成空话
run_case wrong-section 'README.md.*与 standards' python scripts/mutations/wrong-section.py

# 题目文件塞答案
run_case quiz-leak '泄漏=是' bash -c '
python - <<PY
import re
k=open("templates/self-test-key.md",encoding="utf-8").read()
part=re.split(r"^# 第二部分",k,flags=re.M)[0]
a=[re.sub(r"^\d+\.\s*","",l.strip()).replace("**","")
   for l in part.split("\n") if re.match(r"^\d+\.\s",l.strip())][0]
p="docs/QUIZ.md"; q=open(p,encoding="utf-8").read()
open(p,"w",encoding="utf-8").write(q+"\n"+a+"\n")
PY'

# 标题题数改错
run_case quiz-header '标题=99' bash -c '
python - <<PY
p="docs/QUIZ.md"; s=open(p,encoding="utf-8").read()
assert "24 问" in s
open(p,"w",encoding="utf-8").write(s.replace("24 问","99 问",1))
PY'

# 版本不同步
run_case version 'CHANGELOG首节=.*不一致' bash -c 'printf "9.9.9\n" > VERSION'

# md 改了不重新生成
run_case html-sync 'orca-map.html 与.*不同步' bash -c 'printf "\n<!-- mutated -->\n" >> docs/orca-map.md'

# 用独立注入脚本（避免 shell 转义问题）
run_case_gap paraphrase-v2 python scripts/mutations/grading-outside.py paraphrase-v2
run_case_good negation-v2 python scripts/mutations/grading-outside.py negation-v2
run_case key-part2 'self-test-key.md.*与 standards'       python scripts/mutations/key-part2.py
run_case rename-section '判据分区标题'  python scripts/mutations/rename-section.py

# 削弱数据源（删一类）后同步 —— 「逐字一致」不保证正确性
run_case weaken-source '数据源被削弱' python scripts/mutations/weaken-source.py

# 追加第二个标记块 —— 两个事实源并存
run_case dup-block '标记不成对' python scripts/mutations/dup-block.py

# 把标记块挪出指定小节 —— 6a 只看内容、6b 剥掉块后小节为空，都会放过
run_case move-block '标记块不在' python scripts/mutations/move-block.py


# 星号残留（原 #3 并入 #1 后新覆盖的方向）
run_case star-residue '星号=1' python scripts/mutations/star-residue.py

# 版本不同步（原 #4 一直没有样本）
run_case version-bump 'CHANGELOG首节=.*不一致' python scripts/mutations/version-bump.py

# 用例数与实际 run_case 数不一致（原 #7 的目标：防止这个数字自己漂）
run_case case-count '与实际 run_case' python scripts/mutations/case-count.py

# README 页头/关键数字表的包版本与 VERSION 不一致（VERSION 与 CHANGELOG 仍一致）
#    —— 4.3.0 与 4.4.0 各漏过一次：只核 VERSION/CHANGELOG 时，README 写旧版本号照样全绿
run_case readme-version 'README 页头=.*不一致' python scripts/mutations/readme-version.py

# 只改 README 的题数引用（24→23），QUIZ 与判据册仍 24
#    —— 2026-11-30 对抗审计发现第一版抓不到这类漂移（历史 bug 类）
run_case quiz-count-ref '题数引用与实际题数' python scripts/mutations/quiz-count-ref.py

# 同一条命令拆成反斜杠续行，两个词不在同一物理行（第一版检查器漏这种）
run_case forbid-newchild-multiline '同一命令行' python scripts/mutations/forbid-newchild-multiline.py

# 示例里又把 `--worktree new-child` 与 `--repo` 写回同一行（#2 的现场）
#    —— 7/7 这道检查就是为了拽住它；本样本证明它真能拽住
run_case forbid-newchild-repo '同一命令行' python scripts/mutations/forbid-newchild-repo.py

# 端到端核对原文、生成网页和维护检查，不能只测参数拆分。
launch_example() {
  printf '\n```bash\norca orchestration worker-start %s\n```\n' "$1" >> docs/orca-map.md &&
    node scripts/build-html.js >/dev/null
}
run_case_good launch-spec launch_example '--environment local --agent pi --spec "line with --repo" --worktree new-child'
run_case_good launch-remote launch_example '--on=host --agent pi --spec hi --worktree="new-child" --repo=id:R'
run_case launch-local '同一命令行' launch_example '--environment local --agent pi --spec "line with --repo" --worktree="new-child" --repo=id:R'
run_case launch-no-repo '远端创建缺少' launch_example '--on host --agent pi --spec "line with --repo" --worktree new-child'

run_case dispatch-botowner '缺 botOwner' bash -c '
python - <<PY
p="skills/dispatch-worker/SKILL.md"; s=open(p,encoding="utf-8").read()
assert "botOwner" in s
open(p,"w",encoding="utf-8").write(s.replace("botOwner", ""))
PY'

# 题号区间上限不等于实际题数必须被抓到（批次区间不受影响）
run_case quiz-range-upper '题数引用与实际题数' bash -c '
python - <<PY
p="docs/QUIZ.md"; s=open(p,encoding="utf-8").read()
old="编号是连续的 1–24"
assert old in s
open(p,"w",encoding="utf-8").write(s.replace(old,"编号是连续的 1–23",1))
PY'

run_case quiz-indent '题目编号须' python scripts/mutations/quiz-order.py indent
run_case quiz-tail '泄漏=是' python scripts/mutations/quiz-order.py leak-tail
run_case quiz-bad-range '题数引用与实际题数' python scripts/mutations/quiz-order.py bad-range
run_case_good quiz-batch python scripts/mutations/quiz-order.py batch
run_case quiz-total '题数引用与实际题数' python scripts/mutations/quiz-order.py total
run_case_good quiz-intro python scripts/mutations/quiz-order.py intro
run_case_good quiz-decimal python scripts/mutations/quiz-order.py decimal
run_case_good quiz-process python scripts/mutations/quiz-order.py process
run_case missing-tool '缺少交付文件.*read-map.py' python -c "from pathlib import Path; Path('docs/read-map.py').unlink()"
run_case quiz-missing '题目编号须' python scripts/mutations/quiz-order.py missing
run_case quiz-duplicate '题目编号须' python scripts/mutations/quiz-order.py duplicate
run_case quiz-reorder '题目编号须' python scripts/mutations/quiz-order.py reorder
run_case quiz-range-lower '题数引用与实际题数' python scripts/mutations/quiz-order.py lower
run_case key-duplicate '判据编号须' python scripts/mutations/quiz-order.py key-duplicate
run_case key-shift '主题缺失、重复或错位' python scripts/mutations/quiz-order.py key-shift

if [ "$listing" = 1 ]; then exit 0; fi
echo "反例命中 $pass，已知缺口 $gaps，正例通过 $good，异常 $failn"
[ "$failn" -eq 0 ]
