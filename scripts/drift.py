"""只读 CLI 对账。保留原文匹配，同时校验所属命令及完整限定语。"""
import argparse
import difflib
import json
from pathlib import Path
import re
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
# 清单标签首词 -> 地图定位词、入口场景、题目主题（不写死行号或题号）。
INDEX = {
    'item-on': ('item` 与 `--on` 互斥', 'flags', 'linking'),
    '远程禁用': ('Remote current', 'flags', 'placement'),
    '远程可用三选': ('exact remote selector', 'flags', 'placement access'),
    '承载形态（不能写没有终端）': ('Not every worker', 'rules', 'terminal resource'),
    '同机复用工作区、远程重述、跨机指定': ('复用原工作区', 'recover', 'retry'),
    '重试要配原': ('重试原 Task', 'recover', 'retry breaker'),
    '改': ('改了 spec', 'recover', 'breaker'),
    '创建类参数被拒': ('Creation flags', 'flags', 'creation'),
    'terminal': ('When reusing', 'flags', 'terminal placement'),
    'agent': ('--agent takes', 'flow', 'agent preflight'),
    'model': ('Pi takes', 'flags', 'agent retry'),
    'effort': ('xhigh', 'flags', 'agent retry'),
    'worktree': ('current|selector', 'flags', 'placement'),
    'Task': ('Valid --status', 'flow', 'states'),
    'send': ('选项原文为', 'mail', 'outcome handoff'),
    'worker_done': ('必须带 `--outcome', 'receipt', 'outcome'),
    'abandon': ('worker-abandon --dispatch', 'recover', 'stop'),
    'release': ('worker-release --dispatch', 'recover', 'stop progress'),
    'list': ('Without --run', 'flow', 'progress'),
    'Run': ('自己不调度', 'flow', 'run'),
    'worker-read': ('archive_unavailable', 'rules', 'terminal resource evidence'),
}


def read(path):
    return (ROOT / path).read_text('utf8')


def rules():
    rows = [line.split('|', 1) for line in read('scripts/drift-checks.txt').splitlines()
            if line and not line.startswith('#')]
    checks = {k.split()[0]: (k, v) for k, v in rows}
    if len(rows) != 21 or checks.keys() != INDEX.keys() or len({v for _, v in rows if v}) != 21:
        raise ValueError('21 条原文或映射缺失、重复')
    contexts = json.loads(read('scripts/cli-context.json'))
    pins = {}
    for cmd, templates in contexts.items():
        if cmd == 'supplement':
            continue
        for tpl in templates:
            line = tpl.format(**{k: v for k, (_, v) in checks.items()})
            for key in re.findall(r'{([^}]+)}', tpl):
                if key in pins:
                    raise ValueError('重复引用 ' + key)
                pins[key] = (cmd, line)
    pins['send'] = ('send', checks['send'][1])
    if pins.keys() != INDEX.keys():
        raise ValueError('上下文映射不全')
    return checks, pins


def locate(path, token):
    for num, line in enumerate(read(path).splitlines(), 1):
        if token in line:
            return f'{path}:{num}'
    raise ValueError(f'{path} 缺少定位词 {token}')


def impact(key):
    anchor, scene, topics = INDEX[key]
    skill = 'dispatch-worker' if scene in ('receipt', 'recover') else 'orca-map'
    locations = [locate('docs/orca-map.md', anchor), locate(f'skills/{skill}/SKILL.md', f'`{scene}`')]
    if scene in ('flow', 'flags'):
        locations.append(locate('skills/dispatch-worker/SKILL.md', '`start`'))
    if key in ('agent', 'send', 'Task'):
        locations.append(locate('README.md', {'agent': '### 支持矩阵', 'send': 'send --type', 'Task': 'Task 状态'}[key]))
    for topic in topics.split():
        tag = '<!-- topic:' + topic + ' -->'
        quiz = locate('docs/QUIZ.md', tag)
        num = read('docs/QUIZ.md').splitlines()[int(quiz.split(':')[-1])-1].split('.')[0]
        locations.append(f'第{num}题 {quiz} ' + locate('templates/self-test-key.md', tag))
    return '，'.join(locations)


def collect():
    output = {}
    for key, args in [('version', '--version'), ('schema', 'agent-context --json'),
                      ('skills', 'skills get orchestration'), ('send', 'orchestration send --help'),
                      ('start', 'orchestration worker-start --help')]:
        try:
            result = subprocess.run(['orca', *args.split()], capture_output=True, timeout=45, check=True)
            output[key] = result.stdout.decode('utf8').strip()
        except (OSError, UnicodeError, subprocess.SubprocessError) as exc:
            print(f'[无法核实] orca {args}：{exc}')
            output[key] = ''
    return output


def classify(key, expected, actual):
    if key == 'agent':
        prefix = expected.split('such as ')[0] + 'such as '
        if re.fullmatch(re.escape(prefix) + r'[a-z0-9-]+(?:, [a-z0-9-]+)*, or [a-z0-9-]+\.', actual):
            return '示例文案'
    if key == 'send' and ('default' in expected or 'default' in actual):
        if re.findall(r'\(.*?\)', expected) != re.findall(r'\(.*?\)', actual):
            return '语义风险'
    if key in ('send', 'Task', 'worktree', 'effort'):
        return '选项变化'
    return '语义风险'


def command_examples():
    """提取地图和安装矩阵的 fenced Bash/PowerShell 示例，只对照 schema，不执行。"""
    for path in ('docs/orca-map.md', 'README.md'):
        text = read(path)
        for block in re.finditer(r'(?ms)^```(?:bash|powershell)\n(.*?)^```', text):
            for line in re.finditer(r'(?m)^[ \t]*orca ([\w-]+ [\w-]+)\b(?:[^\n]*\\\n)*[^\n]*', block[1]):
                logical = re.split(r'\s+#', re.sub(r'\\\n', ' ', line[0]))[0]
                flags = set(re.findall(r'\s--([\w-]+)', logical))
                number = text.count('\n', 0, block.start(1) + line.start()) + 1
                yield path, number, line[1], flags


def review(src, verbose=False):
    checks, pins = rules()
    base = read('orca-baseline.txt').strip()
    version = src['version']
    print(f'Orca 对账版本 {base}，当前版本 {version or "未知"}')
    if not all(re.fullmatch(r'\d+\.\d+\.\d+', v) for v in (version, base)):
        raise ValueError('版本异常，核对 orca --version 与 orca-baseline.txt')
    schema = json.loads(src['schema'])
    commands = {c['command']: c for c in schema['commands']}
    if len(commands) != schema['commandCount'] or not commands:
        raise ValueError('agent-context --json 为空、重复或截断')
    unknown = False
    if not {'name: orchestration', '# Orca orchestration', '## Safety', '## References'} <= set(src['skills'].splitlines()):
        print('[无法核实] 重查 orca skills get orchestration，复核地图及 dispatch-worker 入口')
        unknown = True
    types = [' '.join(line.split()) for line in src['send'].splitlines() if line.split()[:1] == ['--type']]
    missing = risks = 0
    send_flags = commands.get('orchestration send', {}).get('flags')
    if not isinstance(send_flags, list) or not {'type','outcome','on','on-client','to'} <= set(send_flags):
        print('[无法核实] send 的 schema 选项缺失，' + impact('send'))
        unknown = True
    for key, expected in json.loads(read('scripts/cli-context.json'))['supplement'].items():
        notes = commands.get('orchestration worker-start', {}).get('notes', [])
        if expected not in notes or expected not in [s.strip() for s in src['start'].splitlines()]:
            risks += 1
            print('[待复核/语义风险] worker-start --help 与 schema 限定语：' + expected + '，' + impact(key))
    for key, (label, needle) in checks.items():
        command, expected = pins[key]
        cmd = commands.get('orchestration ' + command)
        candidates = [] if not cmd else [cmd['usage']] if key == 'worktree' else cmd['notes']
        if key == 'send':
            candidates = types if len(types) == 1 else []
            hit = candidates == [needle]
        else:
            hit = needle in src['schema'] or needle in src['skills']
        missing += int(not hit)
        if key == 'worker_done' and expected not in [s.strip() for s in src['send'].splitlines()]:
            candidates = []
        if command == 'worker-start':
            # 独立帮助与 schema 的限定语必须同时成立，避免旧示例掩盖变化。
            help_lines = [re.sub('^Usage: ', '', s.strip()) for s in src['start'].splitlines()]
            if expected in candidates and expected not in help_lines:
                candidates = help_lines if any(s.startswith('orca orchestration worker-start ') for s in help_lines) else []
        if hit and expected in candidates:
            if verbose:
                print(f'  ✓ {label} [{command}]')
            continue
        risks += 1
        near = difflib.get_close_matches(expected, candidates, n=1, cutoff=.35)
        actual = near[0] if near else ''
        kind = classify(key, expected, actual) if candidates else '无法核实'
        if not candidates:
            unknown = True
        print(f'[待复核/{kind}] {label}，重查 orca orchestration {command} --help')
        print('  原文：' + expected)
        print('  相近行（仅线索）：' + (actual or '未定位，核对完整帮助'))
        print('  影响：' + impact(key))
    print(f'检查 {len(checks)} 条，原文缺失 {missing} 条，待复核 {risks} 条')
    for path, number, command, flags in command_examples():
        info = commands.get(command)
        if info is None or not isinstance(info.get('flags'), list):
            print(f'[无法核实] {path}:{number} 重查 orca {command} --help 与 agent-context')
            unknown = True
        elif flags - set(info['flags']):
            print(f'[待复核/选项变化] {path}:{number} orca {command} --help 缺少 {sorted(flags-set(info["flags"]))}')
            risks += 1
    if risks or unknown or version != base:
        print('人工核对受影响规则、题目与技能入口，再同步 README 和生成页。'
              '另查 python scripts/providers.py --resources <Orca资源目录>。不自动修改基线。')
        if version != base:
            print('版本变化：复查未覆盖的 CLI 行为与实测记录，不据命中数推定全面核对。')
        return 1 if risks or unknown else 2
    print('所查 21 条及其限定语无漂移 ✓')
    return 0


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--verbose', action='store_true')
    args = parser.parse_args()
    try:
        sys.exit(review(collect(), args.verbose))
    except (OSError, ValueError, TypeError, IndexError, KeyError, AttributeError) as exc:
        sys.exit(f'[无法核实] {exc}。重查 orca agent-context --json 与 scripts/drift-checks.txt，禁止更新基线。')
