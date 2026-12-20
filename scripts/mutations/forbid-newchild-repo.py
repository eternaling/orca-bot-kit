# 变异样本：示例里又出现「--worktree new-child」与「--repo」同行（#2 的现场）。
# 守护：check.sh 第 7 项「示例与规则一致（禁止组合）」。
#
# 注意：这套变异脚本的约定是「读不到目标就直接失败」——注入没成功时必须非 0 退出，
# 否则 test-check.sh 会把一次没注入的用例当成「检查器没抓到」。
import sys


def main() -> int:
    p = "docs/orca-workflow.html"
    try:
        with open(p, encoding="utf-8") as fh:
            s = fh.read()
    except OSError as exc:
        print(f"forbid-newchild-repo: 读不到 {p}: {exc}")
        return 1

    old = "--worktree path:&lt;已核验工区&gt;"
    if old not in s:
        print(f"forbid-newchild-repo: {p} 里找不到 {old}")
        return 1

    s = s.replace(old, "--worktree new-child --repo &lt;项目&gt;", 1)

    try:
        with open(p, "w", encoding="utf-8", newline="\n") as fh:
            fh.write(s)
    except OSError as exc:
        print(f"forbid-newchild-repo: 写不回 {p}: {exc}")
        return 1

    print(f"forbid-newchild-repo: {old} -> --worktree new-child（同行注入 --repo）")
    return 0


if __name__ == "__main__":
    sys.exit(main())
