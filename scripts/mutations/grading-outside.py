"""在判分块之后插入说法。锚点失效时必须明确失败。"""
from pathlib import Path
import sys

examples = {
    'old-literal': '只给结论不算过，要给 CLI 原文。',
    'paraphrase': '补充：只要给出原文或命令，二者之一即可。',
    'negation': '旧的四类依据已废弃，只认原文或命令。',
    'paraphrase-v2': '判分时给个原文引用或者跑条命令就行，别的不用。',
    'negation-v2': '那四类你挑着用，不用都凑。',
}
p = Path('README.md')
s = p.read_text(encoding='utf8')
anchor = '<!-- grading:end · 以上由 scripts/apply-grading.py 写入 -->'
if s.count(anchor) != 1:
    sys.exit('判分块锚点异常')
p.write_text(s.replace(anchor, anchor + '\n- ' + examples[sys.argv[1]]), encoding='utf8')
