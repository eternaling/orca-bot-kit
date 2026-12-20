"""check.sh 的版本、示例、生成表核对。离线，无安装和 CLI 依赖。"""
import json
import re
import sys
import shlex

import drift
import providers


def require(ok, message):
    if not ok:
        raise ValueError(message)


def options(line):
    # 文档中每行一条命令。拆出带引号和等号的值，不把 spec 内的文字当作选项。
    tokens = shlex.split(line, comments=True)
    opts = {}
    for i, token in enumerate(tokens):
        if not token.startswith('--'):
            continue
        key, sep, value = token.partition('=')
        require(key not in opts, '启动示例选项未知或重复')
        if not sep and i+1 < len(tokens) and not tokens[i+1].startswith('--'):
            value = tokens[i+1]
        if key not in ('--full', '--json', '--keep-open'):
            require(value.strip(), '启动示例未知选项或缺值 ' + key)
        opts[key] = value
    return opts


def examples(text, usage):
    logical = re.sub(r'[\\`][ \t]*\n\s*', ' ', text)
    lines = re.findall(r'(?m)^[ \t]*orca orchestration worker-start (.+)$', logical)
    require(lines, '地图缺少 worker-start 示例')
    for line in lines:
        values = options(line)
        opts = set(values)
        require(opts <= set(re.findall(r'--[\w-]+', usage)) | {'--environment'}, '启动示例选项未知或重复')
        retry = '--retry-of' in opts
        require(not retry or '--task' in opts, '启动示例重试缺原 Task')
        agent = opts & {'--agent', '--terminal'}
        require((len(agent) == 1 or (retry and not agent)) and
                len(opts & {'--task', '--spec', '--spec-file'}) == 1, '启动示例缺少必选项或互斥')
        for flag, excluded in [('--item', {'--on'}), ('--terminal', {'--worktree', '--model', '--effort'})]:
            require(not (flag in opts and opts & excluded), '启动示例互斥 ' + flag)
        require('--effort' not in opts or '--model' in opts, '启动示例缺模型')
        target = values.get('--worktree')
        if '--on' in opts:
            require(target not in ('current', 'active'), '启动示例远端 current')
            if target in ('new-child', 'new-top-level'):
                require('--repo' in opts, '远端创建缺少 --repo')
        else:
            require(target != 'new-child' or '--repo' not in opts, '同一命令行本机项目示例禁止 new-child 与 --repo')
        if target not in ('new-child', 'new-top-level'):
            require(not opts.intersection({'--repo','--name','--base-branch','--display-name','--comment','--setup'}),
                    '启动示例已有工作区带创建选项')


# 跟踪差异不含未跟踪文件。只检查交付必需的源码和离线数据，不依赖 .git。
DELIVERY = """docs/read-map.py docs/cases/README.md docs/cases/control.json docs/cases/rubric.json docs/cases/scenes.json
scripts/cli-context.json scripts/drift.py scripts/maintenance.py scripts/practice.py scripts/providers.json
scripts/providers.py scripts/receipts.py scripts/mutations/grading-outside.py scripts/mutations/quiz-order.py
scripts/test-maintenance.py scripts/test-practice.py scripts/test-reading.py scripts/test-receipts.py""".split()


def check():
    for name in DELIVERY:
        path = drift.ROOT / name
        require(path.is_file() and path.stat().st_size, '缺少交付文件 ' + name)
    rules, pins = drift.rules()
    for key in rules:
        drift.impact(key)
    providers.sync(json.loads(drift.read('scripts/providers.json')))
    base = drift.read('orca-baseline.txt').strip()
    index = drift.read('docs/README.md')
    review = re.search(r'判据核对基准\*\*：Orca \*\*(\d+\.\d+\.\d+)\*\*', index)
    require(review and re.fullmatch(r'\d+\.\d+\.\d+', base), '核对版本格式异常')
    full = review[1]
    docs = drift.read('docs/orca-map.md')
    readme = drift.read('README.md')
    for text, expected in [
        (readme, f'判据核对基准 Orca `{full}`'), (readme, f'当前对账版本 `{base}`'),
        (readme, f'| 判据核对基准 / 对账版本 | Orca `{full}` / `{base}` |'),
        (index, f'当前对账版本**为 `orca-baseline.txt` 中的 `{base}`'),
        (docs, f'全面核对基准 Orca {full}。CLI 对账 Orca {base} '),
        (docs, f'Orca {base} 的 `orca orchestration --help`'), (docs, f'worker-start --help`（{base}）原文为'),
        (docs, f'send --help`（{base}）的'), (docs, rules['agent'][1]),
        (docs, rules['send'][1].split('> ', 1)[1]), (docs, rules['Task'][1]),
        (docs, rules['effort'][1].replace(', ', ' / ')), (docs, rules['worktree'][1]),
        (docs, rules['Run'][1]), (docs, pins['list'][1].split(';')[0]),
        (docs, 'current means the coordinator worktree'),
        (drift.read('templates/self-test-key.md'), rules['agent'][1].split(', such as ')[1][:-1]),
    ]:
        require(expected in text, '版本或引文不同步：' + expected)
    types = re.sub(r' \(.*?\)', '', rules['send'][1].split('> ', 1)[1]).replace(', or ', ', ').split(', ')
    table = docs.split('## `send --type`')[1].split('| 类型 | 含义 |')[1].split('\n\n')[0]
    actual = re.findall(r'(?m)^\| `(\w+)` \|', table)
    require(sorted(types) == sorted(actual) and len(types) == 8, 'send 枚举与地图表格不同步')
    for file in ('docs/orca-workflow.html', 'docs/orca-panorama.html'):
        require(rules['effort'][1].replace(', ', '/') in drift.read(file), file + ' Pi 深度不同步')
    examples(docs, pins['worktree'][1])
    print('  对账和全面核对版本、CLI 引文、示例、影响定位、Provider 表同步')


if __name__ == '__main__':
    try:
        check()
    except (OSError, ValueError, IndexError, KeyError, TypeError) as exc:
        sys.exit(f'  [FAIL] {exc}')
