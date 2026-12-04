# 变异样本：把禁止组合拆成反斜杠续行的多行写法（第一版检查器漏掉了这种，2026-11-30 实测）
# 守护：check.sh 第 7 项必须先把续行拼成逻辑命令行再判。
#
# 注意：这套变异脚本的约定是「读不到目标就直接失败」——注入没成功时必须非 0 退出，
# 否则 test-check.sh 会把一次没注入的用例当成「检查器没抓到」。
import sys


def main() -> int:
    p = "README.md"
    try:
        with open(p, encoding="utf-8") as fh:
            s = fh.read()
    except OSError as exc:
        print(f"forbid-newchild-multiline: 读不到 {p}: {exc}")
        return 1

    anchor = "## 自测（24 题，怎么知道你真学会了）"
    if anchor not in s:
        print(f"forbid-newchild-multiline: {p} 里找不到锚点 {anchor}")
        return 1

    inject = (
        "\n\n```bash\n"
        "orca orchestration worker-start \\\n"
        "  --repo <项目> \\\n"
        "  --worktree new-child --name <短词>\n"
        "```\n"
    )
    s = s.replace(anchor, anchor + inject, 1)

    try:
        with open(p, "w", encoding="utf-8", newline="\n") as fh:
            fh.write(s)
    except OSError as exc:
        print(f"forbid-newchild-multiline: 写不回 {p}: {exc}")
        return 1

    print("forbid-newchild-multiline: 在自测节注入反斜杠续行的 new-child + --repo 示例")
    return 0


if __name__ == "__main__":
    sys.exit(main())
