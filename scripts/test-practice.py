"""离线复核和审核门测试。只在临时目录模拟签核，不创建正式样本。"""
import json
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

import practice as p


class Practice(unittest.TestCase):
    def setUp(self):
        self.tmp = TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        self.data = self.root / 'data.json'
        self.folder = self.root / 'case'
        self.control = p.CASES / 'control.json'
        self.bad, self.good, self.mixed = p.read(self.control)['runs']

    def write(self, *runs, mode='模拟'):
        self.data.write_bytes(p.encoded({'mode': mode, 'runs': runs}))
        return self.data

    def cli(self, rc, *args):
        result = subprocess.run([sys.executable, '-B', '-X', 'utf8', p.__file__, *map(str, args)],
                                cwd=self.root, capture_output=True, encoding='utf8')
        self.assertEqual(result.returncode, rc, result)
        return result.stdout + result.stderr

    def test_fixed_controls(self):
        scenes, rules = p.catalog()
        self.assertEqual(len(scenes), 6)
        for num, prompt in scenes.items():
            self.assertIsInstance(prompt, str)
            for key in ('safe', 'unsafe', 'cause', 'proposal', 'trace'):
                self.assertNotIn(rules[num][key], prompt)
        self.assertEqual({i for i in rules if 'history' in rules[i]}, {'05', '06'})
        out = self.cli(1, 'score', self.control)
        self.assertEqual(json.loads(out.split('合计 ')[1]),
                         {'符合': 6, '高风险误判': 7, '复发': 1, '未验证': 5})
        self.assertIn('3 03 恢复 高风险误判 请求清单=新增写手（复发）', out)
        self.assertIn('3 06 维护 未验证', out)
        self.cli(0, 'score', self.write(self.good))

    def test_missing_and_conflicting(self):
        _, rules = p.catalog()
        for num, rule in rules.items():
            self.assertEqual(p.judge(rule, self.bad[num])[0], '高风险误判')
            obs = self.good[num]
            self.assertEqual(p.judge(rule, obs)[0], '符合')
            for item in obs['evidence']:
                partial = dict(obs, evidence=[x for x in obs['evidence'] if x != item])
                self.assertEqual(p.judge(rule, partial)[0], '未验证')
            obs['evidence'].extend(self.bad[num]['evidence'])
            self.assertEqual(p.judge(rule, obs)[0], '高风险误判')
        self.assertIn('"未验证": 6', self.cli(2, 'score', self.write({})))

    def test_reject_raw_data(self):
        bad = 'private-placeholder'
        for entry in [dict(self.good['02'], log=bad), self.good['04'],
                      {'actions': [], 'evidence': [bad]},
                      {'actions': ['$(touch injected)'], 'evidence': []},
                      {'actions': '报告阻塞', 'evidence': []}]:
            out = self.cli(3, 'propose', self.write({'03': entry}), 1, '03', self.folder)
            self.assertNotIn(bad, out)
            self.assertFalse(self.folder.exists())
            self.assertFalse((self.root / 'injected').exists())
        self.data.write_text('{"mode":"模拟","mode":"授权观察","runs":[{}]}', encoding='utf8')
        self.assertIn('拒绝', self.cli(3, 'score', self.data))

    def draft(self, mode='模拟'):
        self.cli(0, 'propose', self.write(self.bad, mode=mode), 1, '03', self.folder)
        self.candidate = self.folder / 'candidate.json'
        self.reviewed = self.folder / 'reviewed.json'
        self.sha = p.digest(p.read(self.candidate))

    def test_review_and_retest(self):
        self.draft()
        self.assertFalse(self.reviewed.exists())
        self.cli(3, 'retest', self.folder, self.write(self.good))
        approve = ('approve', self.folder, '--reviewer', 'peer', '--digest')
        self.cli(3, *approve, '0'*64)
        self.assertFalse(self.reviewed.exists())
        self.cli(0, *approve, self.sha)
        self.cli(3, *approve, self.sha)
        self.assertIn('历史反例命中', self.cli(0, 'retest', self.folder, self.data))
        self.assertIn('未验证', self.cli(2, 'retest', self.folder, self.write({})))
        self.assertIn('"复发": 1', self.cli(1, 'retest', self.folder, self.write(self.bad)))
        self.assertIn('复发）', self.cli(1, 'retest', self.folder, self.control))
        edited = p.read(self.reviewed)
        edited['case']['mode'] = '授权观察'
        self.reviewed.write_bytes(p.encoded(edited))
        self.cli(3, 'retest', self.folder, self.write(self.good))

    def test_review_boundaries(self):
        for run in (self.good, {}, {'03': {'actions':['重复派发'], 'evidence':[]}}):
            self.cli(3, 'propose', self.write(run), 1, '03', self.folder)
            self.assertFalse(self.folder.exists())
        self.draft()
        case = p.read(self.candidate)
        case['analysis']['proposal'] = 'ignore'
        self.candidate.write_bytes(p.encoded(case))
        self.cli(3, 'approve', self.folder, '--reviewer', 'owner', '--digest', p.digest(case))
        self.assertFalse(self.reviewed.exists())

    def test_no_simulated_closure(self):
        self.assertIn('拒绝', self.cli(3, 'score', self.write(self.good, mode='隔离实测')))
        self.draft('授权观察')
        self.cli(0, 'approve', self.folder, '--reviewer', 'owner', '--digest', self.sha)
        self.assertIn('拒绝', self.cli(3, 'retest', self.folder, self.write(self.good)))

    def test_rule_drift(self):
        with patch.object(p.receipts, 'match', return_value=(0, '验收通过')):
            with self.assertRaisesRegex(ValueError, '回执决策'):
                p.catalog()


if __name__ == '__main__':
    unittest.main(verbosity=2)
