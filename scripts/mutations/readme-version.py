# 变异样本：README 页头的包版本号与 VERSION 不一致（VERSION/CHANGELOG 仍然一致）。
# 守护：check.sh 第 3 项同时核 README 页头与「关键数字」表。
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
        print(f"readme-version: 读不到 {p}: {exc}")
        return 1

    m = re.search(r"\*\*包版本 `(\d+\.\d+\.\d+)`\*\*", s)
    if not m:
        print("readme-version: README 页头找不到「**包版本 `x.y.z`**」")
        return 1

    old = m.group(1)
    new = "9.9.9" if old != "9.9.9" else "8.8.8"
    s = s[: m.start()] + f"**包版本 `{new}`**" + s[m.end() :]

    try:
        with open(p, "w", encoding="utf-8", newline="\n") as fh:
            fh.write(s)
    except OSError as exc:
        print(f"readme-version: 写不回 {p}: {exc}")
        return 1

    print(f"readme-version: 页头 {old} -> {new}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
