# docs/ — 定版地图

这个目录是 Orca 结构的**事实所在**。仓库根目录的 `README.md` 是这个包的使用说明，本文件是这份地图自己的清单。

| 文件 | 是什么 | 冲突时 |
| --- | --- | --- |
| `orca-map.md` | **唯一事实来源**：四组全景 + 术语表 + 主路 8 步 + 三条岔路 + 8 条已核口径 + 三条硬限制 + 参数取值 + 命令面 + 维护段 | 以它为准 |
| `read-map.py` | 场景提取工具，随地图安装。安装说明从仓库根 README 提取 | 结构异常读完整原文 |
| `orca-map.html` | **由 md 自动生成**的完整网页（`node scripts/build-html.js`），带版本与指纹，勿手改 | 与 md 必然同步 |
| `orca-panorama.html` | 全景**示意图**（手工）：身份与对话 / 协调与调度 / 文件与场地 / 跟踪 / 术语表 / 已核口径 | 仅表结构，**可能落后** |
| `orca-workflow.html` | 流转**示意图**（手工）：主路 8 步 + 三条岔路 + 要不要开 worker | 同上 |
| `QUIZ.md` | 24 道自测题（**只有题目**）；判据在仓库根目录 `templates/self-test-key.md` | — |
| `cases/` | 脱敏案例与评分对照，仅在仓库使用 | 见案例说明 |
| `reviews/` | 三轮独立评审 + 两轮自查的过程记录，回答「为什么是现在这个说法」 | 只作参考，不作依据 |

## 定版信息

- 包版本：见仓库根目录 `VERSION`
- 定版日期：2026-11-29
- **判据核对基准**：Orca **1.4.282**——判据最后一次逐条核过 Orca 的版本（`orca bot list` / `orca repo list` / `orca automations list` / `orca orchestration worker-show` / `agent-context --json` 实测）
- **当前对账版本**为 `orca-baseline.txt` 中的 `1.4.315`。`scripts/drift.sh` 用它跟 `orca --version` 比，仅覆盖 21 条 CLI 原文、所选上下文与示例选项名。另核对了编排帮助和 CodeBuddy 技能目录，见仓库 README「支持矩阵」。其他实测记录保留各自的版本。
- 升级或判据变更的经过见仓库根目录 `CHANGELOG.md`
- **瞬时值不写进文档**（bot 个数、项目数、automation 数、工作区根目录）：一律现查

## 三类 HTML 怎么管

- **`orca-map.html`（生成，勿手改）**：改完 `orca-map.md` 跑 `node scripts/build-html.js`。
  `check.sh` 会重新生成一遍逐字比对，不同步直接失败。这就是「内容漏抄」的防法。
- **`orca-panorama.html` / `orca-workflow.html`（手工示意图）**：只有在**结构关系**变了才需要动。
  它们带「可能落后」声明，不承担事实准确性的责任；`check.sh` 会校验该声明存在。
  结构也靠同一套机械检查兜底：标签配对、`var()` 有无 fallback、`100vh`、Markdown 星号残留。

## 本文件不随安装复制

`docs/README.md` 是**仓库里的目录索引**，安装时**刻意不拷到目标目录**（v1.11.0 的决定，理由：拷过去就会变成一份没人校验、会静默过期的副本，而 `check.sh` 在仓库中核对其版本说明）。
看到安装清单里没有它，是故意的，不要“修”。装完之后的定版信息以 `orca-map.md` 为准。

## 改之前

读 **`docs/orca-map.md` 的「维护」一节**。同步清单**只存一份**，就在 md 维护段那一句里——这里不拄第二份，也不要各自枚举（历史上就是拄成两份后漂移的）。
