---
name: dispatch-worker
description: >-
  决定是否派 worker、写 spec、选工作区、worker-start、跟踪启动、失败或 lost 恢复、授权、验收、清理。
---

# 派活与验收

安装后用 `~/.orca/docs/orca-map/orca-map.md`，在仓库用 `docs/orca-map.md`。进入所选地图目录，执行 `python -I -X utf8 read-map.py start`，按下表替换最后一个词。只用可信脚本。场景不明、信号冲突、缺工具、报错、截断或证据不足就读同一地图全文。地图缺失、损坏或冲突先停报，别切到其他副本。

| 现在要做什么 | 必读场景 |
|---|---|
| 自己做、并行、评审或交接 | `choose` |
| 派前五查、spec、场地、参数和启动回执 | `start` |
| 跟进回执、分清启动和执行 | `receipt` |
| 失败、失联、停止、放弃、释放、重试或熔断 | `recover`，真要再派还须 `start` |
| 等输入、权限或安全拦截 | `wait` |
| 材料是否读到、交付复核和清理 | `accept` |

## 行动前

- 五查依次看派发必要性、目标机、材料可达、agent 与模型、场地与归属。单工区单写手。`new-top-level` 不保证项目归属，核对 `botOwner`、`workspaceLineage.parentWorkspaceKey`、SHA、未提交内容和抽读结果。远端无法预查只做只读确认。
- 简版退出 0、ready、操作证据、完成与验收分别记录。先处理 next，无待办结束回合等通知，不轮询。`outcome_unknown` 查原请求，不重发。
- 异常转 `recover`。lost 或 unverifiable 不发信、不自行停止、放弃、释放或重派。failed、closed_agent_terminal 不能证明退出。stop_unknown 报告，停机未知不启动第二写手。同链三次启动失败熔断，禁止换 Task 绕过。
- 允许重试时核对最新失败。同机默认复用，原远程重述 `--on`，跨机指定 `--worktree`，已执行的远端尝试限原端或结算后回本机。
- 等答用 reply，权限不绕过。succeeded 也可能测试失败，复查实际改动、测试证据和剩余事项，重跑关键结论。验收通过且不再需要并获主人授权才清理。

## 自测

**题**：一次本机启动失败，已确认退出并排除熔断，原因已解决。你想把它**重试到另一台机器**，顺便把 spec 写清楚一点。
（1）重试还挂在原来那个 Task 上吗？（2）哪些参数必须重新给？（3）如果你坚持要「换机器 + 改好的 spec」，该怎么做？

**判据**在 `memory/self-test-key.md`，别先看。**本题**的判分要求是必须给出一条能真跑的命令并说明回执长什么样；**总口径**见 `standards/grading.md`（四类依据任一即可；仓库里是 `standards/grading.md`，装完之后是 `<你的家目录>/standards/grading.md`），此处不重述。
