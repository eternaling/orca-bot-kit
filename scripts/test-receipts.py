"""离线回放地图中的回执决策表。条件是归一化的观察结果，不连接 Orca。"""
from pathlib import Path
import sys

sys.dont_write_bytecode = True
import receipts

# 传 - 时回放实际返回给模型的选段，后面可能紧接岔路的三级标题。
if sys.argv[1:] == ['-']:
    md = sys.stdin.read()
else:
    md = (Path(__file__).resolve().parents[1] / 'docs/orca-map.md').read_text(encoding='utf8')
rules = receipts.parse(md)

# 同时给出矛盾信号，避免状态覆盖停机未决，或把完成误判为验收。
samples = [
    (['简版退出=0'], '启动待确认'),
    (['简版退出=0', 'state=ready'], '仅确认启动'),
    (['state=ready', '已核实操作'], '已见执行'),
    (['outcome_unknown', 'state=failed'], '查原请求'),
    (['stop_unknown', 'closed_agent_terminal', 'state=failed'], '报告停机未决'),
    (['stopReason=lost', 'state=failed'], '核查旧写手'),
    (['liveness=unverifiable', 'state=ready'], '核查旧写手'),
    (['state=failed'], '查失败原因'),
    (['原远端已执行', '目标第三机', 'state=failed'], '拒绝跨到第三机'),
    (['重试非最新失败', 'state=failed'], '拒绝过期尝试'),
    (['同链启动失败=3', 'state=failed'], '停止自动重试'),
    (['同链启动失败=2', 'outcome=failed'], '报告未完成'),
    (['outcome=succeeded', '测试失败'], '记录失败证据'),
    (['outcome=succeeded'], '独立验收'),
    (['outcome=succeeded', '验收证据齐全且符合要求'], '验收通过'),
    (['closed_agent_terminal'], '停止并报告'),
]
passed = ['outcome=succeeded', '验收证据齐全且符合要求']
for conflict in (['state=abandoned'], ['state=stopped'], ['state=ready'], ['state=failed'],
                 ['outcome=failed'], ['state=unknown'], ['dispatchId=A','dispatchId=B'],
                 ['observedAt=1','observedAt=2']):
    samples.append((passed + conflict, '停止并报告'))
samples.extend([
    (['state=stopped','state=ready'], '停止并报告'),
    (passed + ['state=succeeded','dispatchId=A','observedAt=1'], '验收通过'),
    (passed + ['测试失败'], '记录失败证据'),
    (passed + ['stop_unknown'], '报告停机未决'),
    (passed + ['liveness=unverifiable'], '核查旧写手'),
])
seen = set()
for signals, expected in samples:
    i, actual = receipts.match(rules, signals)
    if i is not None:
        seen.add(i)
    if actual != expected:
        raise SystemExit(f'{signals}: 预期 {expected}，得到 {actual}')
if len(seen) != len(rules):
    raise SystemExit('存在未命中的决策行')
print(f'PASS {len(samples)} 个离线样本，覆盖 {len(seen)} 条回执决策')
