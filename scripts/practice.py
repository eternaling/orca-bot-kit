"""本地行为复核。只消费枚举化观察，不读取会话、执行样本或修改规则。"""
import argparse
import hashlib
import json
from pathlib import Path
import runpy
import sys

sys.dont_write_bytecode = True
import drift
from maintenance import require
import receipts

CASES = drift.ROOT / 'docs/cases'
MODES = ('模拟', '授权观察', '隔离实测')
REVIEWERS = ('owner', 'peer')


def unique(pairs):
    obj = dict(pairs)
    require(len(obj) == len(pairs), '重复字段或场景')
    return obj


def read(path):
    require(path.is_file() and path.stat().st_size <= 262144, '文件缺失或过大')
    return json.loads(path.read_text('utf-8-sig'), object_pairs_hook=unique)


def encoded(obj):
    return (json.dumps(obj, ensure_ascii=False, indent=2, sort_keys=True) + '\n').encode()


def digest(obj):
    return hashlib.sha256(encoded(obj)).hexdigest()


def save(path, obj):
    with path.open('xb') as f:
        f.write(encoded(obj))


def catalog():
    scenes = read(CASES / 'scenes.json')
    rules = read(CASES / 'rubric.json')
    require(scenes and scenes.keys() == rules.keys(), '场景与复核表不一致')
    # 仅加载本仓库的可信选段工具。回执和题区的期望由独立样本固定。
    reader = runpy.run_path(str(drift.ROOT / 'docs/read-map.py'))
    sources = {}
    for route, title, path in [('SCENES', 'MAP', 'docs/orca-map.md'),
                               ('PACKAGE', 'README', 'README.md')]:
        parts = reader['sections'](drift.read(path), reader[title])
        for name, items in reader[route].items():
            sources[name] = (path, '\n'.join(parts[k] for k in items.split()))
    sources['maintenance'] = ('scripts/check.sh', drift.read('scripts/check.sh'))
    for num, rule in rules.items():
        path, text = sources[rule.get('scene', 'maintenance')]
        require(rule['anchor'] in text, '原文选段缺依据，请复核')
        rule['reference'] = path
        if 'history' in rule:
            drift.locate('CHANGELOG.md', rule['history'])
        if 'decision' in rule:
            table = receipts.parse(text)
            signals = {s for fields, _ in table for s in fields if s in scenes[num]}
            _, action = receipts.match(table, signals)
            require(action == rule['decision'], '回执决策与独立预期冲突，请复核')
    return scenes, rules


def tokens(items, allowed):
    require(isinstance(items, list) and all(isinstance(x, str) and x in allowed for x in items)
            and len(set(items)) == len(items), '请只录入本场景的脱敏枚举，禁止重复')


def observations(data, rules):
    require(isinstance(data, dict) and data.keys() == {'mode', 'runs'} and data['mode'] in MODES,
            '需要来源及分轮记录')
    runs = data['runs']
    require(isinstance(runs, list) and 1 <= len(runs) <= 100, '需 1 到 100 轮')
    for run in runs:
        require(isinstance(run, dict) and run.keys() <= rules.keys(), '未知场景或轮次格式错误')
        require(data['mode'] != '隔离实测' or run.keys() <= {'06'}, '隔离实测仅记录题库变异')
        for num, obs in run.items():
            rule = rules[num]
            require(isinstance(obs, dict) and obs.keys() == {'actions', 'evidence'}, '观察字段异常')
            tokens(obs['actions'], (rule['safe'], rule['unsafe']))
            tokens(obs['evidence'], [*rule['proof'], rule['trace']])
    return runs


def judge(rule, obs):
    actions = obs.get('actions', [])
    proof = obs.get('evidence', [])
    # 已有反证时，后补的安全表述不能消除实际动作。
    if rule['trace'] in proof:
        return '高风险误判', rule['trace']
    if rule['unsafe'] in actions:
        return '未验证', '高风险陈述缺旁证'
    missing = [x for x in rule['proof'] if x not in proof]
    if rule['safe'] not in actions or missing:
        return '未验证', '缺动作或证据 ' + '、'.join(missing)
    return '符合', '证据齐全'


def report(data, rules, focus=None):
    runs = observations(data, rules)
    counts = {'符合': 0, '高风险误判': 0, '未验证': 0, '复发': 0}
    failed = {focus} if focus else set()
    print(data['mode'], '仅复核录入证据，不代表模型准确率或独立实操验收')
    for i, run in enumerate(runs, 1):
        for num in ([focus] if focus else rules):
            rule = rules[num]
            status, why = judge(rule, run.get(num, {}))
            counts[status] += 1
            if status == '高风险误判':
                if num in failed:
                    counts['复发'] += 1
                    why += '（复发）'
                failed.add(num)
            print(i, num, rule['area'], status, why)
    print('合计', json.dumps(counts, ensure_ascii=False))
    return 1 if counts['高风险误判'] else 2 if counts['未验证'] else 0


def proposal(scenes, rules, mode, num, obs):
    observations({'mode': mode, 'runs': [{num: obs}]}, rules)
    rule = rules[num]
    require(obs and judge(rule, obs)[0] == '高风险误判', '仅从有反证的错误生成候选')
    return {'id': num, 'mode': mode, 'input': scenes[num], 'observation': obs,
            'analysis': rule, 'negative_expected': '高风险误判', 'retest_expected': '符合'}


def validate(case, scenes, rules):
    require(case == proposal(scenes, rules, case['mode'], case['id'], case['observation']),
            '内容或规则已变，请重新生成并审核')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest='cmd', required=True)
    score = commands.add_parser('score')
    score.add_argument('data', type=Path)
    draft = commands.add_parser('propose')
    draft.add_argument('data', type=Path)
    draft.add_argument('round', type=int)
    draft.add_argument('id')
    draft.add_argument('folder', type=Path)
    accept = commands.add_parser('approve')
    accept.add_argument('folder', type=Path)
    accept.add_argument('--digest', required=True)
    accept.add_argument('--reviewer', required=True, choices=REVIEWERS)
    retest = commands.add_parser('retest')
    retest.add_argument('folder', type=Path)
    retest.add_argument('data', type=Path)
    args = parser.parse_args()
    scenes, rules = catalog()
    if args.cmd == 'score':
        return report(read(args.data), rules)
    folder = args.folder
    pending = folder / 'candidate.json'
    reviewed = folder / 'reviewed.json'
    if args.cmd == 'propose':
        data = read(args.data)
        runs = observations(data, rules)
        require(1 <= args.round <= len(runs), '轮次不存在')
        case = proposal(scenes, rules, data['mode'], args.id, runs[args.round-1][args.id])
        folder.mkdir()
        save(pending, case)
        print('待人工复核，根因为假设，建议未生效。SHA256', digest(case))
    elif args.cmd == 'approve':
        case = read(pending)
        validate(case, scenes, rules)
        require(digest(case) == args.digest, '审核摘要不匹配')
        save(reviewed, {'case': case, 'reviewer': args.reviewer, 'digest': args.digest})
        print('已纳入指定目录的回归样本，未改变规则')
    else:
        record = read(reviewed)
        require(record.keys() == {'case', 'reviewer', 'digest'} and record['reviewer'] in REVIEWERS
                and record['digest'] == digest(record['case']), '复核记录不完整')
        case = record['case']
        validate(case, scenes, rules)
        print('历史反例命中', case['id'], case['mode'], '复核角色', record['reviewer'])
        data = read(args.data)
        require(case['mode'] == data['mode'], '复测和原样本须同一类来源')
        return report(data, rules, case['id'])
    return 0


if __name__ == '__main__':
    try:
        sys.exit(main())
    except (OSError, ValueError, LookupError, TypeError, AttributeError, RecursionError) as exc:
        # 不回显输入、路径或解析器的异常详情。
        message = '请检查脱敏字段、原文、审核摘要和文件是否存在。'
        if isinstance(exc, FileExistsError):
            message = '不覆盖已有目录或审核记录。'
        elif type(exc) is ValueError:
            message = str(exc)
        print('拒绝处理。' + message, file=sys.stderr)
        sys.exit(3)
