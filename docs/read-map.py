"""只向调用者返回场景原文。安装后与 orca-map.md 同目录，独立于 cwd。"""
from pathlib import Path
import re
import sys

# 只存标题和选段关系。严格对照整份目录，避免边界缺失时截错正文。
MAP = {
    "intro": "# Orca 地图（Markdown 版 · 定版 2026-11-29）",
    "panorama": "# 第一部分：全景（有哪些东西）",
    "identity": "## ① 身份与对话",
    "chain": "## ② 协调与调度（一条调度链）",
    "workspace": "## ③ 文件与场地",
    "tracking": "## ④ 跟踪",
    "terms": "## ⑤ 术语一句话对照",
    "route": "# 第二部分：流转（活怎么走）",
    "main": "## 主路 8 步",
    "receipt": "### 怎样读启动和交付回执",
    "forks": "## 三条岔路",
    "recover": "### 岔路一：失败 / 卡死",
    "wait": "### 岔路二：等你确认 / 要授权",
    "evidence": "### 岔路三：能力不符",
    "spec": "## 派前核对与 spec",
    "accept": "## 验收与收尾",
    "choose": "## 要不要开 worker（不绝对，看这几种情形）",
    "rules": "# 已核对的口径（别再说错）",
    "limits": "## 另外三条硬限制（不计入上面 8 条）",
    "flags": "## 参数取值（全文档唯一一份；会随版本变，引用前 `orca orchestration worker-start --help` 重验）",
    "commands": "# 命令面",
    "common": "## 你日常用的（十一个）",
    "rare": "## 容易漏掉的（存在但常被忘记）",
    "mail": "## `send --type` 有八种（不是三种）",
    "scope": "## 两个容易误会的 scope",
    "load": "## `.agents/skills` 是跨 agent 的通用技能目录（不是某个 agent 专用）",
    "retired": "## 两个已退役的命令",
    "maintain": "# 维护",
}

README = {
    "title": "# orca-bot-kit",
    "guide": "## 60 秒路线：这是什么 / 怎么装 / 怎么验 / 怎么维护",
    "figures": "## 关键数字与枚举（每条都能当场核）",
    "basics": "## 60 秒速记（不安装也够用；详文只在 md，这里不抄正文）",
    "reading": "## 按需读取",
    "install": "## 安装：四样一起装",
    "manual": "### 手动安装（任意平台）",
    "after": "### 安装后续",
    "matrix": "### 支持矩阵：每个 agent 的技能装到哪",
    "update": "## 更新已经装过的 bot",
    "verify": "## 装好了吗？一句话验（推荐）",
    "fresh": "### 先做一步：新开一个会话",
    "loaded": "### 第二步（每个 bot 都要做）：技能真的加载了吗",
    "prompt": "### 验证口令",
    "judge": "### 一眼判",
    "debug": "### 没装好怎么查",
    "quiz": "## 自测（24 题，怎么知道你真学会了）",
    "grade": "### 自测分数的边界",
    "self": "## 把仓库丢给 bot，让它自己装（推荐用法）",
    "tree": "## 仓库里有什么",
    "version": "## 版本与迭代",
    "drift": "### 怎么知道该重核了：`drift.sh`",
    "maintain": "## 维护",
    "health": "### 体检一个装好的 kit：8 项清单",
    "sources": "## 这些结论哪来的",
    "license": "## License",
}

SCENES = {
    "flow": "intro identity chain workspace tracking terms main",
    "workspace": "workspace",
    "rules": "rules limits",
    "flags": "limits flags",
    "mail": "identity mail",
    "load": "load",
    "maintain": "maintain",
    "choose": "choose",
    "start": "workspace spec limits flags receipt",
    "receipt": "receipt",
    "recover": "receipt recover scope",
    "wait": "receipt wait",
    "accept": "receipt evidence accept rules",
}
PACKAGE = {
    "install": "install after update verify fresh loaded prompt judge debug",
    "manual": "manual",
    "matrix": "matrix",
}


def sections(text, titles):
    """识别包内使用的 ATX 标题，跳过围栏代码中的注释和伪标题。"""
    offsets = []
    fence = None
    for match in re.finditer(r"(?m)^.*$", text):
        line = match[0]
        if fence:
            if fence.fullmatch(line):
                fence = None
            continue
        opener = re.match(r" {0,3}(`{3,}|~{3,})", line)
        if opener:
            mark = opener[1]
            fence = re.compile(r" {0,3}" + mark + mark[0] + r"*[ \t]*")
        elif re.match(r" {0,3}#{1,6}(?:\s|$)", line):
            offsets.append((line.strip(), match.start()))
    if fence or [h for h, _ in offsets] != list(titles.values()):
        raise ValueError("标题缺失、重复、顺序异常或代码围栏不完整")
    starts = [pos for _, pos in offsets] + [len(text)]
    return {key: text[starts[i]:starts[i + 1]] for i, key in enumerate(titles)}


def main(args):
    here = Path(__file__).resolve().parent
    package = any(arg in PACKAGE for arg in args)
    if package and (here.name != "docs" or not (here.parent / "scripts/install.ps1").is_file()):
        sys.exit("安装说明须从可信仓库运行，请读仓库根目录完整 README.md。")
    path = here.parent / "README.md" if package else here / "orca-map.md"
    try:
        text = path.read_text(encoding="utf-8-sig")
        if not text.strip() or "\0" in text:
            raise ValueError("内容为空或包含空字节")
    except (OSError, UnicodeError, ValueError) as exc:
        sys.exit(f"停止操作，无法读取完整参考 {path}，{exc}")

    try:
        routes, titles = (PACKAGE, README) if package else (SCENES, MAP)
        if len(args) != 1 or args[0] not in routes:
            raise ValueError("须指定一个明确的场景")
        parts = sections(text, titles)
        selected = [parts[key] for key in routes[args[0]].split()]
        if any(not part.partition("\n")[2].strip(" \r\n-") for part in selected):
            raise ValueError("场景正文缺失")
        result = "\n\n".join(part.rstrip() for part in selected) + "\n"
    except (KeyError, ValueError) as exc:
        print(f"回退 {path.name} 全文，{exc}。核实前请勿操作。", file=sys.stderr)
        result = text
    sys.stdout.buffer.write(result.encode("utf-8"))


if __name__ == "__main__":
    main(sys.argv[1:])
