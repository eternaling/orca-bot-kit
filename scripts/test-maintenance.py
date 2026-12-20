"""离线复现第三批的漏检。只改内存输入和临时副本。"""
import contextlib
from io import StringIO
import json
import shutil
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

import drift
import maintenance
import providers


def fixture():
    rules, pins = drift.rules()
    commands = {}
    for key, (cmd, line) in pins.items():
        if key == 'send':
            continue
        row = commands.setdefault('orchestration ' + cmd, {'command': 'orchestration ' + cmd, 'notes': [], 'usage': ''})
        if key == 'worktree':
            row['usage'] = line
        elif line not in row['notes']:
            row['notes'].append(line)
    for path, number, cmd, flags in drift.command_examples():
        row = commands.setdefault(cmd, {'command': cmd})
        row.setdefault('flags', []).extend(sorted(flags))
    commands['orchestration send']['flags'] = ['type','outcome','on','on-client','to']
    start = commands['orchestration worker-start']
    start['notes'].extend(json.loads(drift.read('scripts/cli-context.json'))['supplement'].values())
    return {
        'schema': json.dumps({'commandCount': len(commands), 'commands': list(commands.values())}),
        'start': '\n'.join(['Usage: ' + start['usage']] + start['notes']),
        'skills': '---\nname: orchestration\n---\n# Orca orchestration\n## Safety\n## References',
        'send': pins['worker_done'][1] + '\n  ' + rules['send'][1].replace('> ', '>          ', 1),
        'version': drift.read('orca-baseline.txt').strip(),
    }


class Drift(unittest.TestCase):
    def run_case(self, status, *expected, **changes):
        with contextlib.redirect_stdout(StringIO()) as out:
            actual = drift.review(dict(fixture(), **changes))
        self.assertEqual(actual, status, out.getvalue())
        for item in expected:
            self.assertIn(item, out.getvalue())

    def test_clean_and_version(self):
        self.run_case(0, '检查 21 条')
        self.run_case(2, '版本变化', version='999.1.1')

    def test_each_pin(self):
        checks, pins = drift.rules()
        for key, (label, needle) in checks.items():
            with self.subTest(key=key):
                src = fixture()
                # 保留其他来源的旧引文，单独破坏所属命令。
                if key == 'send':
                    src['send'] += ', heartbeat'
                else:
                    src['schema'] = src['schema'].replace(needle, 'changed')
                src['skills'] += '\n' + needle
                self.run_case(1, label, 'docs/orca-map.md:', 'skills/', 'docs/QUIZ.md:',
                              'templates/self-test-key.md:', **src)

    def test_example_and_semantics(self):
        start = fixture()['start']
        self.run_case(1, '示例文案', '第11题', 'README.md:', start=start.replace('or opencode2.', 'or next.'))
        self.run_case(1, '语义风险', '第11题', start=start.replace('such as', 'only'))
        self.run_case(1, '语义风险', '第14题', start=start.replace("can't be combined", "can be combined"))
        self.run_case(1, '选项变化', '第13题', start=start.replace('|selector|', '|other|'))
        schema = fixture()['schema'].replace('every Run when there is no binding', 'no Run when unbound')
        self.run_case(1, '语义风险', '原文缺失 0 条', '第10题', schema=schema)

    def test_send(self):
        send = fixture()['send']
        self.run_case(1, '选项变化', '第22题', send=send + ', heartbeat\nExample ' + send.splitlines()[-1])
        self.run_case(1, '语义风险', send=send.replace('default', 'never'))
        self.run_case(1, '无法核实', send=send + '\n' + send)

    def test_help_boundaries(self):
        src = fixture()
        self.run_case(1, '无法核实', skills='---\nname: orchestration\n---\nx')
        self.run_case(1, '无法核实', send=src['send'].replace('worker_done requires', 'changed'))
        self.run_case(1, '无法核实', schema=src['schema'].replace('"on-client"', '"other"'))
        for key in ('schema', 'start'):
            for phrase in ('keeps only --agent', 'exits 0 for ready'):
                self.run_case(1, '语义风险', **{key: src[key].replace(phrase, 'changed')})

    def test_commands(self):
        schema = fixture()['schema']
        self.assertIn('"parent-worktree"', schema)
        self.run_case(1, '选项变化', 'worktree create --help', schema=schema.replace('"parent-worktree"', '"old"'))

    def test_missing(self):
        for name in ('skills', 'send', 'start'):
            self.run_case(1, '无法核实', **{name: ''})
        for bad in ('{', '{}', '{"commands": [], "commandCount":0}'):
            with self.assertRaises((KeyError, ValueError)):
                self.run_case(1, schema=bad)


class Sync(unittest.TestCase):
    def test_muse(self):
        js = (',l=e.pathApi?t.join(n,`.config`,`muse`,`skills`):'
              '(0,j.join)(O.rl({XDG_CONFIG_HOME:process.env.XDG_CONFIG_HOME},n,`muse`),`skills`),'
              'u=[q(`home-muse`,`Muse home`,l,`home`,[`agent-skills`],`muse`)]')
        self.assertEqual(providers.muse_root(js), '.config/muse/skills')
        for bad in (js.replace(',l,', ',c,'), js.replace('XDG_CONFIG_HOME', 'OTHER'), js + js):
            with self.assertRaisesRegex(ValueError, 'Muse'):
                providers.muse_root(bad)
        with self.assertRaisesRegex(ValueError, '用户扫描根'):
            providers.outputs({'muse': {'scanHome': '.wrong/skills'}})

    def test_launch(self):
        usage = drift.rules()[1]['worktree'][1]
        def check(flags):
            maintenance.examples('orca orchestration worker-start ' + flags, usage)
        for flags in ('--task T --retry-of D --worktree path:old',
                      '--on host --repo id:R --worktree "new-child" --agent pi --spec hi',
                      "--on=host --repo=id:R --worktree='new-top-level' --agent pi --spec hi",
                      '--environment local --agent pi --spec "line with --repo" --worktree new-child'):
            check(flags)
        for flags in ('--task T --worktree path:old', '--retry-of D --spec hi',
                      '--on host --worktree new-top-level --spec hi --agent pi',
                      '--on host --worktree=new-child --spec hi --agent pi',
                      "--worktree 'new-child' --repo id:R --agent pi --spec hi",
                      '--worktree="new-child" \\\n --repo=id:R --agent pi --spec hi',
                      '--on host --repo --worktree=new-child --spec hi --agent pi'):
            with self.subTest(flags=flags), self.assertRaises(ValueError):
                check(flags)

    def test_codebuddy_registry(self):
        row = json.loads(drift.read('scripts/providers.json'))['codebuddy']
        with tempfile.TemporaryDirectory() as temp, patch.object(providers, 'scan_roots', return_value=({}, {})):
            resources = Path(temp)
            shared = resources / 'app.asar.unpacked/out/shared'
            install = shared / 'skills/installation'
            catalog = shared / 'agent-launch/catalog'
            for folder in (install, catalog):
                folder.mkdir(parents=True)
            (catalog / 'tui-agent-selection.js').write_text(
                "exports.TUI_AGENT_AUTO_PICK_ORDER = ['codebuddy'];", 'utf8')
            (install / 'skills-cli-agent-keys.js').write_text("    codebuddy: 'codebuddy'", 'utf8')
            registry = install / 'skill-install-providers.js'
            source = """exports.SKILL_INSTALL_PROVIDERS = Object.freeze([{
                id: 'codebuddy', displayName: 'CodeBuddy',
                workspaceSegments: ['.codebuddy', 'skills'],
                globalSegments: ['.codebuddy', 'skills'],
                homeEnv: 'CODEBUDDY_CONFIG_DIR'
            }]);"""
            registry.write_text(source, 'utf8')
            with contextlib.redirect_stdout(StringIO()):
                providers.audit(resources, {'codebuddy': row})
                with patch.object(providers, 'scan_roots', return_value=({}, {'codebuddy': '.config/right/skills'})):
                    with self.assertRaisesRegex(ValueError, '用户扫描根'):
                        providers.audit(resources, {'codebuddy': dict(row, scanHome='.wrong/skills')})
                for old, new in [("homeEnv: 'CODEBUDDY_CONFIG_DIR'", ''),
                                 ('CODEBUDDY_CONFIG_DIR', 'OTHER_HOME'),
                                 ("workspaceSegments: ['.codebuddy', 'skills']", 'workspaceSegments: null')]:
                    with self.subTest(change=old), self.assertRaisesRegex(ValueError, 'codebuddy registry'):
                        registry.write_text(source.replace(old, new), 'utf8')
                        providers.audit(resources, {'codebuddy': row})

    def test_mutations(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            for name in ('scripts', 'docs', 'templates', 'skills'):
                shutil.copytree(drift.ROOT / name, root / name)
            for name in ('README.md', 'orca-baseline.txt'):
                shutil.copyfile(drift.ROOT / name, root / name)
            with patch.object(drift, 'ROOT', root), patch.object(providers, 'ROOT', root):
                maintenance.check()
                for path, before, after, error in [
                    ('README.md', '项目级 20 个', '项目级 99 个', 'providers.json'),
                    ('docs/orca-workflow.html', 'xhigh/max', 'xhigh', '深度不同步'),
                    ('scripts/install.ps1', "Ws=@('.omp/skills')", 'Ws=@()', 'providers.json'),
                    ('scripts/install.ps1', "Ws=@('.codebuddy/skills'); Gl=@()",
                     "Ws=@(); Gl=@('.codebuddy/skills')", 'providers.json'),
                    ('scripts/providers.json', 'CODEBUDDY_CONFIG_DIR', 'OTHER_HOME', 'providers.json'),
                    ('scripts/providers.json', '".dsh/skills"', '"../escape/skills"', 'escape'),
                    ('README.md', '判据核对基准 Orca `', '判据核对基准 Orca `9', '版本'),
                    ('orca-baseline.txt', '.', '.9', '版本'),
                    ('docs/orca-map.md', 'or opencode2.', 'or other.', '引文'),
                    ('docs/orca-map.md', '| `merge_ready`', '| `heartbeat`', '枚举'),
                    ('docs/orca-map.md', '--agent pi --spec-file', '--on=host --agent pi --spec-file', '互斥'),
                    ('docs/orca-map.md', '--agent pi --spec-file', '--wrong pi --spec-file', '未知'),
                    ('scripts/drift-checks.txt', 'item-on 互斥', '# item-on 互斥', '21 条'),
                ]:
                    with self.subTest(path=path, mutation=after):
                        p = root / path
                        old = p.read_bytes()
                        self.assertIn(before.encode(), old)
                        try:
                            p.write_bytes(old.replace(before.encode(), after.encode(), 1))
                            with self.assertRaisesRegex(ValueError, error):
                                maintenance.check()
                        finally:
                            p.write_bytes(old)


if __name__ == '__main__':
    unittest.main(verbosity=2)
