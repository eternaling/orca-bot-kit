# 变异样本：只改 README「自测几题」那一行的题数（24 → 23），QUIZ 与判据册仍是 24。
# 守护：check.sh 第 2 项的「题数引用」自洽检查。
#
# 为什么要有：2026-11-30 对抗审计实测，第一版 check.sh 对这类漂移完全无感（rc=0），
# 而仓库历史上正是这个 bug 类翻过车（QUIZ 23 题、同目录 README 还写 20 题）。
#
# 注意：这套变异脚本的约定是「读不到目标就直接失败」——注入没成功时必须非 0 退出，
# 否则 test-check.sh 会把一次没注入的用例当成「检查器没抓到」。
import re
import sys


def main() -> int:
    p = "README.md"
    try:
        with open(p, encoding="utf-8") as fh:
            s = fh.read()
    except OSError as exc:
        print(f"quiz-count-ref: 读不到 {p}: {exc}")
        return 1

    m = re.search(r"\|\s*自测几题\s*\|\s*\*\*(\d+) 题\*\*（编号 1–\1 连续）", s)
    if not m:
        print("quiz-count-ref: README 里找不到「| 自测几题 | **N 题**（编号 1–N 连续）」这一行")
        return 1

    n = int(m.group(1))
    s = s[: m.start()] + m.group(0).replace(f"**{n} 题**", f"**{n - 1} 题**").replace(
        f"编号 1–{n} 连续", f"编号 1–{n - 1} 连续"
    ) + s[m.end() :]

    try:
        with open(p, "w", encoding="utf-8", newline="\n") as fh:
            fh.write(s)
    except OSError as exc:
        print(f"quiz-count-ref: 写不回 {p}: {exc}")
        return 1

    print(f"quiz-count-ref: 自测几题 {n} -> {n - 1}（QUIZ 与判据册仍为 {n}）")
    return 0


if __name__ == "__main__":
    sys.exit(main())
