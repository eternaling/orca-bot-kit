# docs/ — 定版地图

查 Orca 的结构与行为，以[地图原文](orca-map.md)为准。安装、升级和验证请从[仓库使用说明](../README.md)进入。从 v4.5.0 或未打标签的 4.6.0 迁移到 5.0.1 前，先按[升级说明](../README.md#更新已经装过的-bot)核对提取工具、共享目录和 omp 入口。

- **按需查阅**　在可信仓库根目录执行 `python -I -X utf8 docs/read-map.py start`。更多场景见[读取入口](../README.md#按需读取)，依据不足时读同一份完整原文。
- **安装与更新**　先看[共享目录和 pi 信任范围](../README.md#安装四样一起装)，再查[支持矩阵](../README.md#支持矩阵每个-agent-的技能装到哪)。[更新](../README.md#更新已经装过的-bot)和只读核验都从可信目标包运行。
- **验证和复核**　分开检查[安装与新会话](../README.md#装好了吗一句话验推荐)、[自主答题](QUIZ.md)和[实操案例](cases/README.md)。独立复核前先保留原答。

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
- **当前对账版本**为 `orca-baseline.txt` 中的 `1.4.318`。`scripts/drift.sh` 用它跟 `orca --version` 比，仅覆盖 21 条 CLI 原文、所选上下文与示例选项名。另比对了编排命令清单和本机 Provider 资源，并用 `--dry-run` 复核 CodeBuddy 技能目录，见[支持矩阵](../README.md#支持矩阵每个-agent-的技能装到哪)。其他实测记录保留各自的版本。
- 升级或判据变更的经过见仓库根目录 `CHANGELOG.md`
- **瞬时值不写进文档**（bot 个数、项目数、automation 数、工作区根目录）：一律现查

## 三类 HTML 怎么管

- **`orca-map.html`（生成，勿手改）**　地图原文、`VERSION`、本页全面核对基准或 `orca-baseline.txt` 改动后，从仓库根目录运行 `node scripts/build-html.js`。
  `check.sh` 会重新生成一遍逐字比对，不同步直接失败。这就是「内容漏抄」的防法。
- **`orca-panorama.html` / `orca-workflow.html`（手工示意图）**：只有在**结构关系**变了才需要动。
  它们带「可能落后」声明，不承担事实准确性的责任；`check.sh` 会校验该声明存在。
  结构也靠同一套机械检查兜底：标签配对、`var()` 有无 fallback、`100vh`、Markdown 星号残留。

## 本文件不随安装复制

`docs/README.md` 是**仓库里的目录索引**，安装时**刻意不拷到目标目录**（v1.11.0 的决定，理由：拷过去就会变成一份没人校验、会静默过期的副本，而 `check.sh` 在仓库中核对其版本说明）。
看到安装清单里没有它，是故意的，不要“修”。装完之后的定版信息以 `orca-map.md` 为准。

## 改之前

按[地图维护清单](orca-map.md#维护)核对相关文件。标题和顺序影响场景提取，调整时同步 `docs/read-map.py`。生成、回归与发布顺序见[仓库维护说明](../README.md#维护)。
