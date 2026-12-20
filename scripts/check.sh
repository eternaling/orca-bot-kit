#!/usr/bin/env bash
# 机械检查：两份 HTML 的结构 + QUIZ 数量自洽 + Markdown 星号残留
# 用法：在仓库根目录跑 bash scripts/check.sh   退出码 0 = 全过
set -u
# 修 #7：Windows/GBK 控制台下 python 打印中文会乱码（显示成 ????），
# 强制 python 用 UTF-8 输出；这比 chcp 65001 干净，不改动用户控制台码页。
export PYTHONIOENCODING=utf-8
cd "$(dirname "$0")/.." || exit 1
fail=0
# 缺运行时也必须阻止升级，避免漏验后仍以 0 退出。
for runtime in python node; do
  command -v "$runtime" >/dev/null 2>&1 || { echo "[FAIL] 缺少 $runtime，无法完整预检"; exit 2; }
done

echo "== 1/7 两份 HTML 结构 =="
for f in docs/orca-panorama.html docs/orca-workflow.html; do
  python - "$f" <<'PY'
import re,sys
p=sys.argv[1]
s=open(p,encoding='utf-8').read()
bad=[(t,len(re.findall(r'<%s[ >]'%t,s)),s.count('</%s>'%t)) for t in
     ['div','table','thead','tbody','tr','p','ul','ol','li','style','span','b','code']
     if len(re.findall(r'<%s[ >]'%t,s))!=s.count('</%s>'%t)]
nofb=len(re.findall(r'var\(--[a-z0-9-]+\)',s))
star=re.findall(r'\*\*[^*<]{1,25}\*\*',s)
ok = (not bad) and nofb==0 and ('100vh' not in s) and (not star)
print(f"  {p}: tags={'OK' if not bad else bad} var无fallback={nofb} 100vh={'100vh' in s} 星号={len(star)} -> {'OK' if ok else '失败'}")
sys.exit(0 if ok else 1)
PY
  [ $? -ne 0 ] && fail=1
  # 星号残留并入本项（原 #3）：HTML 里出现 ** 会被当文字显示
  if grep -n '\*\*[^*<]\{1,25\}\*\*' "$f" >/dev/null 2>&1; then
    echo "  [FAIL] $f 里有 ** 残留（会被当文字渲染）"; fail=1
  fi
done

echo "== 2/7 QUIZ 与判据数量自洽 =="
python - <<'PY'
import os,re,sys
q=open('docs/QUIZ.md',encoding='utf-8').read()
k=open('templates/self-test-key.md',encoding='utf-8').read()
m=re.search(r'地图\s*(\d+)\s*问',q)
title=int(m.group(1)) if m else -1
# 只取正式题区和判据第一部分。编号必须逐项相等，禁止跳过重复编号。
questions=re.split(r'^## 题[ \t]*$', q, flags=re.M)
part=re.split(r'^# 第二部分', k, flags=re.M)
answers=re.split(r'^# 第一部分.*$', part[0], flags=re.M)
if any(len(sections)!=2 for sections in (questions,part,answers)):
    sys.exit('[FAIL] 题区或判据分区标题缺失或重复')
def entries(section):
    # Markdown 顶层有序项可缩进最多三格。保留下一项前的续行。
    matches=list(re.finditer(r'^ {0,3}([0-9]+)[.)](?:[ \t]+|$)(.*)$',section,re.M))
    return [(m[1],m[2],section[m.end():n.start() if n else None])
            for m,n in zip(matches,matches[1:]+[None])]
qs,keys=entries(questions[1]),entries(answers[1])
nq,na=len(qs),len(keys)
expected=[str(i) for i in range(1,25)]
for label,items in [('题目',qs),('判据',keys)]:
    if [n for n,_,_ in items]!=expected or any(not re.sub(r'<!-- topic:[a-z-]+ -->$', '', body).strip() for _,body,_ in items):
        sys.exit(f'[FAIL] {label}编号须按顺序连续 1–24，且正文非空，实际 {[n for n,_,_ in items]}')
# 题与答案的主题标识随正文移动，能抓住重排后重编号。语义仍需独立复核。
def topics(items):
    return [re.search(r' <!-- topic:([a-z-]+) -->$',body) for _,body,_ in items]
qtags,atags=topics(qs),topics(keys)
if not all(qtags+atags) or len({m[1] for m in qtags})!=nq or [m[1] for m in qtags]!=[m[1] for m in atags]:
    sys.exit('[FAIL] 题目与判据主题缺失、重复或错位')

# 泄漏比对要排除 grading 标记块：那里面是判分标准的示例原文，不是某道题的答案
_B="<!-- grading:begin · 本块由 standards/grading.md 生成，勿手改；要改先改数据源再跑 scripts/apply-grading.py -->"; _E="<!-- grading:end · 以上由 scripts/apply-grading.py 写入 -->"
_q=re.sub(re.escape(_B)+r'.*?'+re.escape(_E), '', q, flags=re.S)

# 泄漏检测（三道，每道都能单独抓到一类）
# ① 标题级：题目文件不得出现「答案/判据/参考/解答」类小标题
head_leak = re.findall(r'^#{1,6}\s*.*(?:答案|判据|参考|解答|key|answer)', _q, re.M | re.I)

# ② 滑动窗口指纹：对每条答案取所有 24 字窗口（步长 8），任一命中即泄漏。
#    为什么不用「首 24 字」——改写开头、后面照抄就全躲过了（v1.5.1 的实际漏检）。
bodies = []
for (_,body,tail),tag in zip(keys,atags):
    lines=[body[:tag.start()], *tail.splitlines()]
    for line in [*lines, ' '.join(s.strip() for s in lines)]:
        b=line.strip().replace('**','')
        if len(b)>=24:
            bodies.append(b)
win_hits = []
for b in bodies:
    for i in range(0, max(1, len(b) - 24 + 1), 8):
        w = b[i:i+24]
        if len(w) >= 24 and w in _q:
            win_hits.append(w)
            break

# ③ 相似度兜底：题目文件里任意 200 字段落，与某条答案去标点后的相似度 > 0.85 也算泄漏
def norm(t):
    return re.sub(r'[\s\W_]+', '', t)
qn = norm(_q)
sim_hits = []
for b in bodies:
    bn = norm(b)
    if len(bn) < 60:
        continue
    step = 100
    for i in range(0, max(1, len(bn) - 200 + 1), step):
        seg = bn[i:i+200]
        if len(seg) < 200:
            break
        if seg in qn:
            sim_hits.append(b[:24])
            break
        # 允许少量差异：逐 20 字切片命中率 > 85%
        pieces = [seg[j:j+20] for j in range(0, 200, 20)]
        found = sum(1 for pc in pieces if pc in qn)
        if found / len(pieces) > 0.85:
            sim_hits.append(b[:24])
            break

hits = win_hits or sim_hits
leak = bool(head_leak) or bool(hits)
ok = title==nq==na and title>0 and not leak
why = head_leak or win_hits or sim_hits
print(f"  标题={title} 题目={nq} 判据答案={na} 泄漏={'是 -> ' + str(why[:2]) if leak else '否'} -> {'OK' if ok else '失败'}")

# 题数的「引用」也要自洽：凡写「N 题 / N 道自测题 / N 问」都必须等于实际题数。
# 起因：2026-11-30 对抗审计实测，只把 README「自测几题 24 题（编号 1–24）」改成 23，
#      本项仍 rc=0 —— 而历史上正是这个 bug 类（QUIZ 23 题、同目录 README 写 20 题）。
# 不算的三类（都是「题号/批次/历史叙事」，不是「当前题数」）：
#   ① 「第 N 题」——题目编号；② 「每答 N 题」——分批做法；③ 「审 N 题」——历史轶事。
import glob as _glob
ref_files=['README.md','AGENTS.md','ROADMAP.md','docs/QUIZ.md','docs/README.md',
           'scripts/install.ps1','templates/self-test-key.md']
ref_files+=sorted(_glob.glob('skills/*/SKILL.md'))
NOT_COUNT=(re.compile(r'第\s*$'), re.compile(r'每答\s*$'), re.compile(r'审\s*$'))
REF=re.compile(r'(?<![\d–/-])(\d+)\s*(?:道\s*(?:自测)?题|道(?=\s*(?:[，。；、：！？）]|$))|题|问)')
ref_bad=[]
for f in ref_files:
    if not os.path.exists(f):
        continue
    for i,l in enumerate(open(f,encoding='utf-8',errors='replace'),1):
        for m in REF.finditer(l):
            pre=l[:m.start()]
            if any(p.search(pre) for p in NOT_COUNT):
                continue
            n=int(m.group(1))
            if n!=nq:
                ref_bad.append((f,i,n,l.strip()[:70]))
# 题号区间只认明确声明编号连续/题号区间的语境；批次区间（如「1–10 基础」）不匹配。
RANGE=re.compile(r'(\d+)\s*[–-]\s*(\d+)')
DECL=r'(?:(?:编号|题号)(?:是|为|应|应当)?(?:连续|区间)|(?:连续|区间)(?:的)?(?:编号|题号))'
for i,l in enumerate(open('docs/QUIZ.md',encoding='utf-8',errors='replace'),1):
    for m in RANGE.finditer(l):
        left,right=l[:m.start()],l[m.end():]
        # 「第 1–10 题编号连续，属于基础题」只限定一批题。
        if (re.search(r'第\s*$',left) and
                re.match(r'\s*题\s*'+DECL+r'\s*[，,]\s*属于(?:基础题|加分题|第\s*\d+\s*批)',right)):
            continue
        if not (re.search(DECL+r'[的为是：: \t*`]*$',left)
                or re.match(r'[ \t*`]*(?:题\s*)?'+DECL,right)
                or (re.search(r'(?:题号|编号)\s*$',left) and re.match(r'\s*连续',right))):
            continue
        if int(m.group(1)) != 1 or int(m.group(2)) != nq:
            ref_bad.append(('docs/QUIZ.md',i,m.group(0),l.strip()[:70]))
if ref_bad:
    print(f'  [FAIL] 题数引用与实际题数（{nq}）不一致：')
    for f,i,n,snip in ref_bad:
        print(f'    {f}:{i} 写的是 {n} 题 —— {snip}')
    ok=False
elif ok:
    print(f'  题数引用全部为 {nq} -> OK')
sys.exit(0 if ok else 1)
PY
[ $? -ne 0 ] && fail=1

echo "== 3/7 版本一致性 =="
python - <<'PY'
import re,sys
v=open('VERSION',encoding='utf-8').read().strip()
s=open('CHANGELOG.md',encoding='utf-8').read()
m=re.search(r'^##\s*v(\d+\.\d+\.\d+)',s,re.M)
top=m.group(1) if m else None
ok = bool(re.fullmatch(r'\d+\.\d+\.\d+',v)) and v==top

# README 里有两处写死包版本：页头「**包版本 `x.y.z`**」与「关键数字」表的「| 包版本 | `x.y.z` |」。
# 只核 VERSION 与 CHANGELOG 时，这两处写旧版本号照样全绿 —— 4.3.0/4.4.0 各漏过一次。
r=open('README.md',encoding='utf-8').read()
head=re.search(r'\*\*包版本 `([0-9]+\.[0-9]+\.[0-9]+)`\*\*', r)
tab=re.search(r'\|\s*包版本\s*\|\s*`([0-9]+\.[0-9]+\.[0-9]+)`\s*\|', r)
hv = head.group(1) if head else None
tv = tab.group(1) if tab else None
ok2 = hv == v and tv == v

print(f"  VERSION={v!r} CHANGELOG首节={top!r} -> {'OK' if ok else '不一致（改版本时要同时改两处）'}")
if hv is None:
    print("  [FAIL] README 页头找不到「**包版本 `x.y.z`**」")
elif tv is None:
    print("  [FAIL] README「关键数字」表找不到「| 包版本 | `x.y.z` |」")
else:
    print(f"  README 页头={hv!r} 关键数字表={tv!r} -> {'OK' if ok2 else '不一致（改版本时要同时改这三处）'}")
sys.exit(0 if ok and ok2 else 1)
PY
[ $? -ne 0 ] && fail=1

python -B scripts/maintenance.py || fail=1

echo "== 4/7 生成物与示意图 =="
# 内容型 HTML 必须与 md 完全同步（真漂移检测：重新生成一遍比对）
node scripts/build-html.js --check || { echo "  ✗ orca-map.html 与 md 不同步（跑 node scripts/build-html.js）"; fail=1; }

# 两份手工示意图必须带「可能落后」的声明，否则会被误当成权威内容
for f in docs/orca-panorama.html docs/orca-workflow.html; do
  if grep -q "手工绘制的结构示意图" "$f"; then
    echo "  ✓ $f 已声明是示意图"
  else
    echo "  ✗ $f 缺「手工示意图」声明（会被误当权威内容）"; fail=1
  fi
done

echo "== 5/7 判分标准三处一致（逐字比对数据源） =="
# 5a 数据源自检：四类必须都在。没有这一条，「逐字一致」只保证同步、不保证正确性
python - <<'PYD'
import sys
s=open('standards/grading.md',encoding='utf-8').read()
need={'原文片段':'原文片段|逐字原文','能跑的命令':'能跑的命令|能运行的命令','字段名':'字段名|参数名','枚举值':'枚举值'}
miss=[k for k in need if k not in s]
if miss:
    print('  [FAIL] standards/grading.md 缺四类中的:', miss, '（数据源被削弱了）')
    sys.exit(1)
print('  数据源四类齐全 -> OK')
PYD
[ $? -ne 0 ] && fail=1

# 5b 三处标记块必须逐字等于数据源
python scripts/apply-grading.py --check
[ $? -ne 0 ] && fail=1

# 5c 结构断言：标记必须各恰好一次，且块必须落在指定小节内
python - <<'PYE'
import sys
B="<!-- grading:begin · 本块由 standards/grading.md 生成，勿手改；要改先改数据源再跑 scripts/apply-grading.py -->"; E="<!-- grading:end · 以上由 scripts/apply-grading.py 写入 -->"
# 每个文件里，块必须落在哪个小节区间
SPEC={
 'README.md': ('## 自测', ['## 内容分成','## 版本与迭代']),
 'docs/QUIZ.md': ('# 考 bot', ['## 题']),
 'templates/self-test-key.md': ('# 第二部分', ['# 第三部分']),
}
bad=[]
for f,(anchor,stops) in SPEC.items():
    t=open(f,encoding='utf-8').read()
    nb, ne = t.count(B), t.count(E)
    if nb!=1 or ne!=1:
        bad.append(f'{f}: 标记不成对/重复（begin={nb}, end={ne}）'); continue
    i=t.find(anchor)
    if i<0:
        bad.append(f'{f}: 找不到小节标题「{anchor}」'); continue
    j=len(t)
    for st in stops:
        k=t.find(st, i+len(anchor))
        if k>=0: j=min(j,k)
    if not (i < t.find(B) < t.find(E) < j):
        bad.append(f'{f}: 标记块不在「{anchor}」小节内')
if bad:
    for b in bad: print('  [FAIL]', b)
    sys.exit(1)
print('  三处标记各 1 对且都在指定小节内 -> OK')
PYE
[ $? -ne 0 ] && fail=1

echo "== 6/7 变异用例数 =="
python - <<'PY7'
import re,sys
t=open('scripts/test-check.sh',encoding='utf-8').read()
actual=len([l for l in t.splitlines() if l.startswith(('run_case ', 'run_case_gap ', 'run_case_good '))])
r=open('README.md',encoding='utf-8').read()
nums=set()
for m in re.finditer(r'(\d+)\s*个(?:坏样本|用例)', r):
    nums.add(int(m.group(1)))
bad=[n for n in nums if n!=actual]
if bad:
    print(f'  [FAIL] README 写的用例数 {sorted(nums)} 与实际 run_case={actual} 不一致')
    sys.exit(1)
if not nums:
    print('  [FAIL] README 里找不到「N 个用例/坏样本」的说法'); sys.exit(1)
print(f'  用例数一致：{actual} -> OK')
sys.exit(0)
PY7
[ $? -ne 0 ] && fail=1

echo "== 7/7 示例与规则一致（禁止组合） =="
# 起因：#2 里同一份文件「规则表说项目活要 new-top-level」而「示例写 --worktree new-child --repo」，
# 两处互相矛盾，且没有任何检查能拦住它（#4 修完后补上这道）。
# 本机项目示例禁配 new-child 与 --repo，远端创建则必须有 --repo。
python -B - <<'PY8'
import html,os,re,sys
sys.path.insert(0, 'scripts')
from maintenance import options
bad=[]
skip={'CHANGELOG.md'}
WRAP=re.compile(r'[\\`]\s*$')
NEWCHILD=re.compile(r"""--worktree(?:\s+|=)['"]?new-child\b""")
for dp,dn,fn in os.walk('.'):
    dn[:] = [d for d in dn if d not in ('.git','node_modules')]
    rel=os.path.relpath(dp).replace('\\','/')      # '.', 'docs', 'docs/reviews'
    if rel == 'docs/reviews' or rel.startswith('docs/reviews/'):
        continue
    for f in fn:
        if not f.endswith(('.md','.html')):
            continue
        p=os.path.join(rel,f) if rel != '.' else f
        if os.path.basename(p) in skip:
            continue
        lines=open(p,encoding='utf-8',errors='replace').read().splitlines()
        i=0
        while i < len(lines):
            start=i+1
            buf=lines[i]
            # 沿反斜杠续行往下拼（最多 15 行，防止怪文件吃光）
            n=0
            while WRAP.search(buf) and i+1 < len(lines) and n < 15:
                buf=WRAP.sub(' ',buf)+lines[i+1]
                i+=1; n+=1
            buf=html.unescape(buf)
            if NEWCHILD.search(buf) and '--repo' in buf:
                # 只为完整的单条命令区分参数与 spec 正文。碎片、歧义和解析失败仍拦截。
                cmd=re.fullmatch(r'\s*(?:<pre[^>]*><code>)?orca orchestration worker-start\s+([^;|&]+?)(?:</code></pre>)?\s*',buf)
                try:
                    opts=options(cmd[1]) if cmd else {}
                except ValueError:
                    opts={}
                remote=opts.get('--on') and opts.get('--repo')
                quoted='--repo' not in opts and '--repo' in opts.get('--spec','')
                if not (opts.get('--worktree')=='new-child' and (remote or quoted)):
                    bad.append((p,start))
            i+=1
if bad:
    for p,i in bad:
        print(f'  [FAIL] {p}:{i} 同一命令行里又出现 `--worktree new-child` 与 `--repo`（本包的项目示例应派进已核实双归属的工区）')
    sys.exit(1)
print('  本机项目示例无「--worktree new-child + --repo」同行（已拼续行、含等号写法）-> OK')
skill_path='skills/dispatch-worker/SKILL.md'
skill_text=open(skill_path,encoding='utf-8').read()
if 'new-top-level' in skill_text and 'botOwner' not in skill_text:
    print(f'  [FAIL] {skill_path} 提到 new-top-level 但缺 botOwner 归属判据')
    sys.exit(1)
print(f'  {skill_path} 的 new-top-level 归属说明含 botOwner -> OK')
PY8
[ $? -ne 0 ] && fail=1

echo
if [ $fail -eq 0 ]; then
  echo "全部通过 ✓"
else echo "有失败项 ✗"; fi
exit $fail
