---
name: orca-map
description: >-
  核对 Orca 的 bot、chat、Run、Task、Dispatch、worker、agent、工作区、Item、automation、参数、消息、终端及技能安装和加载。
---

# 按问题查地图

仓库用 `docs/orca-map.md`，安装后用 `~/.orca/docs/orca-map/orca-map.md`。进入对应目录，运行 `python -I -X utf8 read-map.py flow`，按下表替换最后一个词。只运行可信脚本。场景不明、信号冲突、缺脚本或 Python、报错、截断或依据不足就读同一份 md 全文。损坏、缺失或冲突则停下报告，不借用其他副本。

| 问题 | 场景 |
|---|---|
| 概念、调度链与主路 | `flow` |
| 工作区、血缘、基线 | `workspace` |
| 八条口径、终端、硬限制 | `rules` |
| 启动参数取值与互斥 | `flags` |
| 发信、交接、类型与默认值 | `mail` |
| 技能发现与加载门槛 | `load` |
| 维护同步 | `maintain` |

派活、回执、异常、授权或验收先读 `dispatch-worker/SKILL.md`（同级技能目录），照它选场景。安装与更新在**可信仓库根目录**运行 `python -I -X utf8 docs/read-map.py install`，手装另读 `manual` 和 `matrix`，异常读仓库完整 README。自测读地图同目录的 `QUIZ.md`，先答完 24 题再看判据。

以 md 为准，给出 CLI 原文或可运行命令。瞬时值一律现查。HTML 示意图可能落后。
