"""读取本机静态清单或校验安装表投影。绝不执行 Orca 包内 JS。"""
import argparse
import ast
import json
from pathlib import Path
import re
import struct
import sys

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / 'scripts/providers.json'


def read_registry(shared):
    text = (shared / 'skills/installation/skill-install-providers.js').read_text('utf8')
    body = text.split('exports.SKILL_INSTALL_PROVIDERS = Object.freeze([', 1)[1].split(']);', 1)[0]
    body = re.sub(r'(?m)^\s*//.*$', '', body)
    # 仅接受当前构建的字面量，变换打包格式后须人工检查。
    rows = ast.literal_eval('[' + re.sub(r'\b(\w+): ', r"'\1': ", body.replace('null', 'None')) + ']')
    found = {}
    for r in rows:
        name = r.pop('id')
        r.pop('displayName')
        if name in found or set(r) - {'globalSegments', 'workspaceSegments', 'homeEnv'}:
            raise ValueError(name)
        fields = {}
        for src, key in [('workspaceSegments', 'workspace'), ('globalSegments', 'global')]:
            if r[src] is not None:
                fields[key] = '/'.join(r[src])
        if 'homeEnv' in r:
            fields['env'] = r['homeEnv']
        found[name] = fields
    if not found:
        raise ValueError('空 registry')
    return found


def scan_roots(archive):
    # Electron ASAR 的头部是两个 Pickle（长度与 JSON 索引）。
    with archive.open('rb') as f:
        _, size, _, length = struct.unpack('<4I', f.read(16))
        idx = json.loads(f.read(length))
        for key in ['out', 'main', 'chunks']:
            idx = idx['files'][key]
        chunk, = [v for k, v in idx['files'].items() if re.fullmatch('packed-backend-deferred-.*[.]js', k)]
        f.seek(8 + size + int(chunk['offset']))
        js = f.read(chunk['size']).decode('utf8')
    # 只取 repo 扫描的额外路径。home 与 repo 不互推。
    table, = re.findall(r'(\[\[`codex`,`\.codex`,.*?\]\]\]);function \w+\(', js)
    roots = {key: path + '/skills' for key, path, _ in json.loads(table.replace('`', '"'))}
    return roots, {'muse': muse_root(js)}


def muse_root(js):
    # 将 home-muse 实际引用的变量和同一函数中两个路径分支对应起来。
    pattern = (r',(\w+)=\w+\.pathApi\?\w+\.join\((\w+),`(\.[\w-]+)`,`([\w-]+)`,`skills`\)'
               r':\(0,\w+\.join\)\(\w+\.\w+\(\{XDG_CONFIG_HOME:process\.env\.XDG_CONFIG_HOME\},\2,`\4`\),`skills`\)'
               r'[^;]*?\(`home-muse`,`Muse home`,\1,`home`,\[`agent-skills`\],`muse`\)')
    matches = re.findall(pattern, js)
    if len(matches) != 1 or js.count('`home-muse`') != 1:
        raise ValueError('Muse 扫描根待复核')
    _, _, config, directory = matches[0]
    return f'{config}/{directory}/skills'


def audit(resources, data):
    shared = resources / 'app.asar.unpacked/out/shared'
    reg = read_registry(shared)
    order = (shared / 'agent-launch/catalog/tui-agent-selection.js').read_text('utf8')
    agents = ast.literal_eval('[' + order.split('exports.TUI_AGENT_AUTO_PICK_ORDER = [')[1].split('];')[0] + ']')
    keys = (shared / 'skills/installation/skills-cli-agent-keys.js').read_text('utf8')
    mapping = dict(re.findall(r"(?m)^    '?([\w-]+)'?: ('[^']+'|null)", keys))
    roots, homes = scan_roots(resources / 'app.asar')
    print(f'Provider {len(reg)}，启动目录 {len(agents)}，仅启动目录 {sorted(set(agents)-set(reg))}')
    print('额外项目扫描根', roots)
    bad = []
    for name in sorted(set(data) | set(reg) | set(mapping) | set(agents) | set(roots) | set(homes)):
        if name not in data:
            bad.append(f'{name} 新条目，禁止自动推断目录')
            continue
        row = data[name]
        expected = {k: row[k] for k in ('workspace', 'global', 'env') if k in row}
        if (None if row.get('launchOnly') else expected) != reg.get(name):
            bad.append(f'{name} registry 现值 {reg.get(name)}')
        if name not in agents or mapping.get(name) != ('null' if row['cli'] is None else repr(row['cli'])):
            bad.append(f'{name} 启动目录或社区 CLI 键 {mapping.get(name)}')
        if homes.get(name) != row.get('scanHome'):
            bad.append(f'{name} 用户扫描根 {homes.get(name)}')
        if roots.get(name) != row.get('scan'):
            bad.append(f'{name} 项目扫描根 {roots.get(name)}')
    if bad:
        raise ValueError('\n'.join(bad))
    print('Provider 字段、启动 ID、社区 CLI 键与扫描补充路径相符。未测会话加载。')


def outputs(data):
    plans = ['# providers:begin 由 scripts/providers.py --write 生成', '$Plans = @{}']
    matrix = ['<!-- providers:begin -->', '| Agent | registry 项目 / 用户 | 社区 CLI 键 | 本包目标 | 加载证据 |',
              '|---|---|---|---|---|']
    counts = [0, 0, 0]
    for name, r in data.items():
        if not re.fullmatch('[a-z0-9-]+', name):
            raise ValueError(name)
        if r.get('scanHome') and (name != 'muse' or r['scanHome'] != '.config/muse/skills'):
            raise ValueError(f'{name} 未核定的用户扫描根')
        ws = r.get('workspace') or r.get('scan') or r.get('probePath')
        gl = None if ws else r.get('global') or r.get('scanHome')
        for path in filter(None, [ws, gl]):
            if not re.fullmatch(r'\.[a-z0-9-]+(?:/[a-z0-9-]+)*/skills', path):
                raise ValueError(path)
        if gl and r.get('env'):
            raise ValueError('未实现自定义用户根，禁止推断')
        evidence = '实测' if r.get('probe') else '未核' if ws or gl else '无'
        gate = 'pi-trust' if name == 'pi' else 'none' if r.get('probe') else 'unknown'
        detail = r.get('probe') or r.get('note') or ('项目扫描根' if r.get('scan') else 'registry' if ws or gl else '无已核定目标')
        target = f'项目 `{ws}`' if ws else f'仅全局 `~/{gl}`' if gl else '无目标'
        raw = ' / '.join('`' + r[k] + '`' if k in r else '—' for k in ('workspace','global'))
        if r.get('env'):
            raw += ' (`' + r['env'] + '`)'
        if r.get('launchOnly'):
            raw = '不在 registry'
        cli = '`' + r['cli'] + '`' if r['cli'] else '—'
        matrix.append(f'| `{name}` | {raw} | {cli} | {target} | {evidence} · {detail} |')
        if not r.get('launchOnly'):
            counts[0 if ws else 1 if gl else 2] += 1
            project, user = (repr(p) if p else '' for p in (ws, gl))
            note = detail.replace("'", "''")
            plans.append(f"$Plans['{name}'] = @{{ Ws=@({project}); Gl=@({user}); Gate='{gate}'; Evidence='{evidence}'; Note='{note}' }}")
    plans.append('# providers:end')
    matrix.insert(1, f'\n{sum(counts)} 个 Provider 中，项目级 {counts[0]} 个，仅全局 {counts[1]} 个，无目标 {counts[2]} 个。末尾另列 {len(data)-sum(counts)} 个仅在启动目录的 ID，安装器拒绝这些 ID。\n')
    matrix.append('<!-- providers:end -->')
    return {'README.md': matrix, 'scripts/install.ps1': plans}


def sync(data, write=False):
    for file, lines in outputs(data).items():
        p = ROOT / file
        src = p.read_text('utf8')
        a, b = lines[0].split('providers:begin')[0] + 'providers:begin', lines[-1]
        if src.count(a) != 1 or src.count(b) != 1:
            raise ValueError(file + ' 清单边界异常')
        out = src[:src.index(a)] + '\n'.join(lines) + src[src.index(b)+len(b):]
        if out != src:
            if not write:
                raise ValueError(file + ' 与 providers.json 不同步，请复核后运行 python scripts/providers.py --write')
            p.write_bytes((out.replace('\n', '\r\n') if file.endswith('.ps1') else out).encode('utf8'))


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument('--resources', type=Path)
    mode.add_argument('--write', action='store_true')
    opts = parser.parse_args()
    try:
        catalog = json.loads(DATA.read_text('utf8'))
        if opts.resources:
            audit(opts.resources, catalog)
        sync(catalog, opts.write)
    except (OSError, UnicodeError, ValueError, KeyError, IndexError, SyntaxError, TypeError, struct.error) as exc:
        sys.exit(f'无法核实或存在差异，复核 scripts/providers.json、安装表与 README 支持矩阵：{exc}')
