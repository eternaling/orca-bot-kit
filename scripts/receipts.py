"""从地图原文或选段解析回执表，按表中顺序裁决。"""
import re


def parse(md):
    section = re.split(r'\n#{1,3} ', md.split('### 怎样读启动和交付回执\n', 1)[1], maxsplit=1)[0]
    rules = []
    for line in section.splitlines():
        if line.startswith('| `'):
            _, fields, action, evidence, _ = line.split('|')
            fields = fields.strip().split(' + ')
            if not all(re.fullmatch(r'`[^`]+`', f) for f in fields) or not evidence.strip():
                raise ValueError(line)
            rules.append(({f[1:-1] for f in fields}, action.strip()))
    return rules


def match(rules, signals):
    # 一次输入只表示同一 Dispatch、同一时点。不要用表中较晚的成功信号掩盖冲突。
    signals = set(signals)
    for prefix in ('state=', 'outcome=', 'dispatchId=', 'observedAt=', '同链启动失败='):
        if len({s for s in signals if s.startswith(prefix)}) > 1:
            return None, '停止并报告'
    states = {s for s in signals if s.startswith('state=')}
    outcomes = {s for s in signals if s.startswith('outcome=')}
    if (states - {'state=ready', 'state=failed', 'state=succeeded'}
            or outcomes - {'outcome=failed', 'outcome=succeeded'}
            or (states and outcomes and len({s.split('=')[1] for s in states | outcomes}) > 1)):
        return None, '停止并报告'
    for i, (required, action) in enumerate(rules):
        if required.issubset(signals):
            return i, action
    return None, '停止并报告'
