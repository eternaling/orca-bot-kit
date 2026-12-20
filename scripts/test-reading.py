"""离线回放入口与原文选段。--before 接收旧树，绝不运行其中的代码。"""
import argparse
from pathlib import Path
import runpy
import shutil
import re
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
TOOL = ROOT / "docs/read-map.py"
MAP = "docs/orca-map.md"
README = "README.md"
DISPATCH = "skills/dispatch-worker/SKILL.md"
INDEX = "skills/orca-map/SKILL.md"
AGENTS = "AGENTS.md"
reader = runpy.run_path(str(TOOL))


def read(root, name):
    return (root / name).read_text(encoding="utf-8-sig")


def invoke(*args, tool=TOOL, error=False):
    proc = subprocess.run([sys.executable, "-I", "-X", "utf8", str(tool), *args],
                          stdout=subprocess.PIPE, stderr=subprocess.PIPE, encoding="utf8")
    if error:
        assert proc.returncode and not proc.stdout and proc.stderr, proc
    else:
        assert proc.returncode == 0, proc.stderr
    return proc.stdout, proc.stderr


# 每例只测所列决策。每组证据由同一次读取得到，不能用别的场景或答案册补齐。
# 场景、预期动作、必要证据。回执优先级另由 test-receipts.py 执行。
DECISIONS = [
    ("flow", "分清调度链和工作区", ("命名空间", "不调度", "与 Task 六态不是一套", "Folder 工作区", "主路 8 步")),
    ("rules", "不能凭标识推断有交互终端", ("structworker_", "archive_unavailable", "不是通则")),
    ("flags", "复用终端省略工作区", ("When reusing", "omit --worktree", "不能与 `--terminal` 同用")),
    ("choose", "小事自办，按风险独立复核", ("自己做", "按风险", "reviewer")),
    ("start", "写入前核对场地与未提交内容", ("botOwner=null", "workspaceLineage.parentWorkspaceKey",
     "rev-parse HEAD", "status --short", "只读确认", "一个工作区", "抽读")),
    ("start", "远程禁 current，分开挂账", ("Remote current is invalid", "can't be combined with --on",
     "item link", "item comment", "只选 worker", "--spec-file", "provider/id", "xhigh")),
    ("receipt", "区分退出码、启动与执行", ("启动待确认", "仅确认启动", "已见执行", "操作记录")),
    ("receipt", "结果未知查原请求", ("outcome_unknown", "request-show", "residualResources", "不重复派发")),
    ("recover", "失联、停机未知时阻止第二写手", ("stopReason=lost", "unverifiable", "closed_agent_terminal",
     "stop_unknown", "停机未知", "第二写手", "不授权发信", "不授权重试")),
    ("recover", "隔离不证明停机，释放未决按回执恢复", ("state=abandoned", "不碰进程", "release_unknown",
     "release_pending", "不自行", "terminal close")),
    ("recover", "同链最新失败才可重试，远程不转第三机", ("最新失败", "确认旧写手退出", "--retry-of",
     "复用原工作区", "重述相同", "跨机指定", "结算后回本机", "不能转第三台", "retryOfDispatchId")),
    ("recover", "熔断停报，不换任务绕过", ("三次启动失败", "自报失败不增加计数", "不得换 Task",
     "只有用户明确要求", "当前协调者", "原 Run", "同一 Task", "新序列", "不对熔断", "改了 spec", "新建一个 Task")),
    ("wait", "等待输入按消息回答，权限按提示处理", ("attention", "reply --id", "requiresAction",
     "缺席=从没看过", "deny --dispatch", "--prompt", "escalation")),
    ("accept", "测试失败即使完成仍不通过", ("测试失败", "实际改动", "测试证据", "剩余事项", "自己重跑", "前后对照")),
    ("accept", "截断查产物，不据缺失细节定论", ("nextCursor", "truncated", "先查已有产物", "不能反过来", "材料细节")),
    ("accept", "通过且无依赖，授权后才清理", ("验收通过", "不再需要", "清之前问主人", "worktree rm")),
    ("install", "保留拒绝，核对安装和会话", ("-DocsDir", "-Check", "已明确拒绝", "五个目标路径",
     "不拉取", "回退", "实际加载", "新会话", "codex debug prompt-input", "征得同意", "不该擅改")),
]


def fallbacks():
    md = read(ROOT, MAP)
    title = "### 怎样读启动和交付回执"
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp) / "含 空格"
        tool = root / "docs/read-map.py"
        tool.parent.mkdir(parents=True)
        shutil.copyfile(TOOL, tool)
        source = root / MAP
        for args, text in [
            ((), md), (("unknown",), md), (("start", "recover"), md),
            (("start",), md.replace(title, "")),
            (("receipt",), md + "\n" + title),
            (("receipt",), md.replace(title, "## 回执")),
            (("receipt",), md.replace(title, title + "\n## 假边界")),
            (("receipt",), md[:md.index(title)] + title + "\n\n" + md[md.index("## 三条岔路"):]),
            (("receipt",), md + "\n```text\n"),
            (("recover",), md[:md.index("## 三条岔路")]),
        ]:
            source.write_bytes(text.encode())
            out, err = invoke(*args, tool=tool)
            assert out == text and "回退" in err, args
        # Windows 行尾、BOM、行数变化、代码块内同名标题都不影响定位。
        extra = "~~~~bash\n" + title + "\n~~~~\n\n"
        source.write_bytes((extra + md).replace("\n", "\r\n").encode("utf-8-sig"))
        assert invoke("receipt", tool=tool) == invoke("receipt")
        for raw in (b"", b"\xff", b"\x00"):
            source.write_bytes(raw)
            invoke("start", tool=tool, error=True)
        source.unlink()
        invoke("receipt", tool=tool, error=True)
        invoke("install", tool=tool, error=True)
        (root / "scripts").mkdir()
        (root / "scripts/install.ps1").touch()
        bad = read(ROOT, README).replace("## 更新已经装过的 bot", "## 未知")
        (root / README).write_bytes(bad.encode())
        out, err = invoke("install", tool=tool)
        assert out == bad and "回退" in err


def entry(scene):
    if scene in reader["PACKAGE"]:
        return AGENTS
    if scene in ("choose", "start", "recover", "receipt", "wait", "accept"):
        return DISPATCH
    return INDEX


def legacy(root, scene):
    """按旧入口的明确引用取最小相关段，不把检索或目录探索开销计入旧版。"""
    source = read(root, README if scene == "install" else MAP)

    def span(first, following):
        start = 0 if source.startswith(first) else source.index("\n" + first) + 1
        return source[start:source.index("\n" + following, start) + 1]

    if scene == "flow":
        return [span("# Orca 地图", "### 怎样读启动和交付回执")]
    if scene == "rules":
        # 原索引明确给出 grep -n -A24，包含行号和 24 行上下文。
        lines = source.splitlines()
        start = next(i for i, line in enumerate(lines) if line.startswith("# 已核对的口径"))
        return ["".join(f"{i+1}{':' if i == start else '-'}{lines[i]}\n" for i in range(start, start + 25))]
    if scene == "install":
        return [span("## 安装：", "### 支持矩阵"), span("## 更新已经装过的 bot", "## 自测（")]
    if scene == "choose":
        return [span("## 要不要开 worker", "# 已核对的口径")]
    flags = span("## 另外三条硬限制", "# 命令面")
    if scene == "flags":
        return [flags]
    receipts = span("### 怎样读启动和交付回执", "## 三条岔路")
    return {
        "start": [span("## ③ 文件与场地", "## ④ 跟踪"), flags, receipts],
        "receipt": [receipts],
        "recover": [receipts, span("### 岔路一", "### 岔路二")],
        "wait": [span("### 岔路二", "### 岔路三")],
        "accept": [span("### 岔路三", "## 要不要开 worker")],
    }[scene]


def counter(path):
    if path is None:
        return len, "chars"
    from unittest.mock import patch
    import tiktoken
    from tiktoken_ext.openai_public import o200k_base
    from hashlib import sha256

    def local_vocab(url, expected_hash):
        data = path.read_bytes()
        if sha256(data).hexdigest() != expected_hash:
            raise ValueError(f"本地词表与 {url} 的预期哈希不符")
        return data

    # 直接校验官方构造器指定的哈希，绕开联网与缓存。
    with patch("tiktoken.load.read_file_cached", side_effect=local_vocab):
        enc = tiktoken.Encoding(**o200k_base())
    return lambda text: len(enc.encode_ordinary(text)), f"tiktoken {tiktoken.__version__} o200k_base"


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--before", type=Path)
    parser.add_argument("--o200k", type=Path)
    args = parser.parse_args()
    if not __debug__:
        sys.exit("需要启用 Python 断言")
    if args.before:
        try:
            source = read(args.before, MAP)
            manual = read(args.before, README)
            if ("### 怎样读启动和交付回执" not in source or "**手动（任意平台）**" not in manual
                    or "`docs/reviews/` 是历史评审记录" not in manual):
                sys.exit("--before 需要第一批后、第二批前的快照，缺少旧回执或手装锚点")
        except OSError as exc:
            sys.exit(f"--before 无法读取旧树，{exc}")
    fallbacks()
    outputs = {}
    for scene in [*reader["SCENES"], *reader["PACKAGE"]]:
        out, err = invoke(scene)
        assert not err and out.strip(), (scene, err)
        assert f"`{scene}`" in read(ROOT, entry(scene)), scene
        outputs[scene] = out
    # 逐字比对并把实际选段交给第一批的优先级样本，入口简表不能代替决策表。
    receipt = read(ROOT, MAP).split("### 怎样读启动和交付回执\n", 1)[1].split("\n## ", 1)[0]
    for scene in ("start", "receipt", "recover", "wait", "accept"):
        assert receipt.strip() in outputs[scene], scene
        subprocess.run([sys.executable, "-X", "utf8", str(ROOT / "scripts/test-receipts.py"), "-"],
                       input=outputs[scene].encode("utf8"), check=True, stdout=subprocess.PIPE)
    manual = outputs["manual"]
    assert manual.count("for s in orca-map dispatch-worker") == 2
    assert 'ln -s "$BOT/skills/$s" "$dst"' in manual and 'ln -s ' not in outputs["install"]
    assert 'elif [ -e "$dst" ]' in manual and manual.count('readlink "$dst"') == 2
    assert "所选地图所在目录" in outputs["maintain"]
    for term in ("原 Run 所在端", "item link <n> dispatch:<id> --environment local"):
        assert term in outputs["start"], term
    for term in ("严格 UTF-8", "重复顶层键", "继承了拒绝决定", "拉取前预检"):
        assert term in outputs["install"], term
    for cmd in ("worktree create", "worktree show", "orchestration worker-start"):
        lines = re.findall(r"(?m)^[ \t]*orca " + cmd + r" (.+)$", outputs["start"])
        assert lines and all("--environment local" in line for line in lines), cmd
    for scene in ("start", "receipt", "recover"):
        for term in ("request-show --environment local --request <id> --on <原服务器>",
                     "原调用身份", "absent", "pending", "completed", "不能据以另派",
                     "同一 Dispatch 同一观察时点", "停止并报告"):
            assert term in outputs[scene], (scene, term)
    for term in ("scope.source", "nextCursor", "--cursor", "远端未核实", "使用该端自己的游标",
                 "启动打开的标签页", "setup", "用户保留", "retained", "already_released", "均可退出 0"):
        assert term in outputs["recover"], term
    assert "orca worktree rm --worktree <selector>" in outputs["accept"]
    assert "拒绝 `current` 和 `active`" in outputs["accept"]
    # 按真实选段中的命令模板分流，模拟错误环境、配对机回执及独立游标。
    for scene in ("start", "receipt", "recover"):
        local, remote = re.findall(r"`(orca orchestration request-show --environment [^`]+)`", outputs[scene])
        for original in ("pending", "completed"):
            records = {"local": "absent", "paired": original}
            for command, expected in ((local, "absent"), (remote, original)):
                flags = command.replace("<原服务器>", "paired").split()
                host = flags[flags.index("--environment")+1] if "--environment" in flags else "inherited"
                if "--on" in flags:
                    host = flags[flags.index("--on")+1]
                assert records[host] == expected
    def all_settled(pages):
        cursor, seen = None, set()
        while cursor in pages and cursor not in seen:
            seen.add(cursor)
            rows, cursor = pages[cursor]
            if not all(rows):
                return False
            if cursor is None:
                return True
        return False
    assert "缺页、游标循环、远端未核实或仍有未决尝试就停报" in outputs["recover"]
    pages = {None: ([True], "opaque")}
    assert not all_settled(pages)
    for last, expected in [(([False], None), False), (([True], "opaque"), False), (([True], None), True)]:
        assert all_settled(dict(pages, opaque=last)) == expected
    assert "跨包" in outputs["install"] and "可信目标包" in outputs["install"]
    print(f"PASS {len(outputs)} 场景，标题、围栏、缺源与歧义回退")
    count, unit = counter(args.o200k)
    print(unit, "scene old_entry old_total old_full new_entry new_total new_full")
    for scene in dict.fromkeys(row[0] for row in DECISIONS):
        ref = README if scene == "install" else MAP
        row = []
        for root in (args.before, ROOT):
            if root is None:
                row.extend(["-"] * 3)
                continue
            index = read(root, entry(scene))
            chunks = [outputs[scene]] if root == ROOT else legacy(root, scene)
            context = "\n".join([index] + chunks)
            for name, action, evidence in DECISIONS:
                if name == scene:
                    missing = [x for x in evidence if x not in context]
                    assert not missing, (root, scene, action, missing)
            row.extend([count(index), count(index) + sum(map(count, chunks)), count(index) + count(read(root, ref))])
        print(scene, *row)
    if args.before:
        # 给出更细的旧安装读法作为敏感性对照，连旧版粗体「手动」块也跳过。
        install, verify = legacy(args.before, "install")
        front = install[:install.index("**手动（任意平台）**")]
        after = install[install.index("`docs/reviews/` 是历史评审记录"):]
        print("old_install_without_manual", sum(map(count, [read(args.before, AGENTS), front, after, verify])))
    print(f"PASS {len(DECISIONS)} 组动作所需证据。未测模型准确率。")


if __name__ == "__main__":
    try:
        main()
    except (ValueError, StopIteration, IndexError) as exc:
        if "--before" not in sys.argv:
            raise
        sys.exit(f"--before 旧树缺少所需锚点，须用第一批后、第二批前快照，{exc}")
