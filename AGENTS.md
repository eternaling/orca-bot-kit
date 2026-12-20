# AGENTS.md

给会自动读这个文件的 agent harness。人请读 `README.md`。

## 你可能是被一句话叫过来的

如果用户只给了你一个仓库地址加一句「把它装到你自己身上」，那他要的是：
照 `README.md`「把仓库丢给 bot，让它自己装」那节的步骤装到你自己身上，然后自测。
装完要能说出：装到哪几个路径、24 题错了几题、说明书哪里没讲清。

## 你在哪

这是一个 **Orca bot 调优包**。判据和清单配有安装、提取和验证脚本。

## 你要做的事

1. **要知道 Orca 的结构** → 先读 `skills/orca-map/SKILL.md`，按场景取 `docs/orca-map.md` 原文。它是**唯一事实来源**；`docs/orca-map.html` 是它自动生成的完整网页（必然同步），两份示意图（panorama / workflow）只表结构关系、**可能落后**。冲突时一律信 md。
2. **要派 worker / 盯 worker / 验收** → 读 `skills/dispatch-worker/SKILL.md`，按表取派发、回执、异常或验收原文。
3. **要确认自己学会了** → 答 `docs/QUIZ.md`（24 题），判据在 `templates/self-test-key.md`。先答再看。
4. **要改这里的任何说法** → 先读 `README.md` 的「维护」一节，按那三步做，再跑 `bash scripts/check.sh`。
5. **怀疑判据过期了（比如 Orca 升级过）** → 跑 `bash scripts/drift.sh`。它把本文档依赖的 21 条 CLI 原文逐条拿到当前 Orca 里核对；退出码 1 表示原文或上下文有变化或无法核实，2 表示仅版本变化。

仓库根目录运行 `python -I -X utf8 docs/read-map.py start`，替换末词为入口列出的场景。安装和升级用 `install`，手装另读 `manual` 和 `matrix`。选不准、无工具、异常或证据不全时读完整地图（安装读完整 README），原文不可用就停报。

## 硬约束（别违反）

- **不要往 `skills/` 里抄正文。** 技能是索引；详文只在 `docs/orca-map.md`。理由是历史上抄成两份后反复漂移。
- **不要凭记忆回答 Orca 的结构问题。** 读 md，或者用 `orca ... --help` 现查。
- **引用 Orca 行为时给出可验的依据**：CLI 原文，或一条能跑的命令。给不出就别断言。
- **瞬时值一律现查**（bot 个数、项目数、automation 数、工作区根目录）。文档里不存这些数字。
- **不要新增检查项**（v2.0.0 冻结）：除非能证明某类真实错误逃过了现有 7 项。
  新检查必须同时交变异样本。版本号不为措辞微调递增。详见 `ROADMAP.md`「冻结条款」。

- **看到 `grading:begin` / `grading:end` 标记不要手改。** 那是判分标准的同步锚点：
  块由 `standards/grading.md` 生成，改了 `check.sh` 会红。要改标准就改数据源，再跑 `scripts/apply-grading.py`。

- **自测时不许先看答案。** 先答完 24 题再对 `templates/self-test-key.md`；提前看了就失去了自测的意义。

## 内容地图

| 你要什么 | 读哪 |
|---|---|
| 四组概念和术语表是什么关系、活怎么流 | `docs/orca-map.md` 前半（全景 + 主路 8 步 + 三条岔路） |
| 别再说错的 8 条口径 + 3 条硬限制 | `docs/orca-map.md` 后半 |
| 参数取值（`--worktree` / `--on` / `--item` / `--terminal` …） | `docs/orca-map.md`「参数取值」一节 |
| 动手派活的步骤 | `skills/dispatch-worker/SKILL.md` |
| 自测题 | `docs/QUIZ.md` |
| 想在网上或浏览器里看完整内容 | `docs/orca-map.html`（自动生成） |
| 为什么是现在这个说法 | `docs/reviews/` 与 `CHANGELOG.md` |
| 下一步要改什么 | `ROADMAP.md` |
| 判据会不会已过期 | 跑 `bash scripts/drift.sh` |
