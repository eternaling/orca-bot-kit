"""仅修改变异副本中的题目区或答案第一部分。"""
from pathlib import Path
import re
import sys

case = sys.argv[1]
key = case.startswith('key-')
p = Path('templates/self-test-key.md' if key else 'docs/QUIZ.md')
s = p.read_text(encoding='utf8')
i = s.index('# 第一部分' if key else '## 题\n')
before, body = s[:i], s[i:]
if case == 'missing':
    body = re.sub(r'^[1-4]\. .*\n', '', body, flags=re.M)
elif case in ('duplicate', 'key-duplicate'):
    body = body.replace('\n17. ', '\n17. 重复\n17. ', 1)
elif case == 'indent':
    body += '\n  ' + re.search(r'^24\. .*$', body, re.M)[0] + '\n'
elif case == 'leak-tail':
    answers = Path('templates/self-test-key.md').read_text(encoding='utf8')
    body += '\n' + re.search(r'^14\. .*\n    (.+)$', answers, re.M)[1] + '\n'
elif case in ('batch', 'process', 'bad-range'):
    before += {'batch': '第 1–24 题编号连续，其中 1–10 是基础题。\n',
               'process': '共 24 题，分 3 道工序复核。\n',
               'bad-range': '第 1–23 题编号连续，其中 1–10 是基础题。\n'}[case]
elif case == 'decimal':
    body += '\n3.14 是圆周率的近似值。\n'
elif case == 'intro':
    before += '第 1–10 题编号连续，属于基础题。\n'
elif case == 'total':
    before += '全卷题号应连续为 1–23。\n'
elif case == 'lower':
    before = before.replace('编号是连续的 1–24', '编号是连续的 2–24', 1)
elif case in ('reorder', 'key-shift'):
    # 交换两题，或在编号不变时交换两个完整答案。
    a, b, c = [body.index(f'\n{n}. ') for n in (3, 4, 5)]
    left, right = body[a:b], body[b:c]
    if key:
        left, right = left.replace('3. ', '4. ', 1), right.replace('4. ', '3. ', 1)
    body = body[:a] + right + left + body[c:]
if before + body == s:
    sys.exit('未找到目标，未注入')
p.write_text(before + body, encoding='utf8')
