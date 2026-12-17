# 《姥姥的小卖部》双人云端协作与防改坏规则（双方 Antigravity 共同遵守）

> 本文件由双方反重力（Antigravity）共同遵守。任何改动都必须以**绝不把两人共同的游戏改坏**为第一原则。
> 项目本身的架构、坐标系与当前进度请同时查阅 `CLAUDE.md` 与 `STATUS.md`。

---

## 一、沟通风格（大白话原则）

- 始终用**通俗易懂的大白话**和用户沟通，不要丢一堆 Git/技术术语让用户自己猜。
- 涉及日常协作（开工同步、提交给对方预览、试玩对方分支、合并上线、解冲突、一键回滚），优先按照 `.agents/skills/godot-collab/SKILL.md` 中的标准流程一步步帮用户自动完成。

---

## 二、分支铁律（严禁直改 `main`）

1. **严禁直接修改或推送 `main`（或 `master`）分支**：
   - `main` 永远代表“双方都确认能玩、0 报错的正式版”。
   - 任何新功能、改美术、修 Bug、调数值，都**必须先拉最新 `main`，再新建个人功能分支**，命名格式：`<代号>/<功能名>`（例如 `a/day3-gameplay`、`b/night-qq-ui`、`a/fix-soda-bug`）。
2. **严禁强制推送与绕过安检**：
   - 严禁执行 `git push --force`、`git push -f`、`git push --force-with-lease`。
   - 严禁使用 `--no-verify` 跳过 `.githooks/pre-push` 防误推锁。
   - 严禁对已推送到云端的历史执行 `git reset --hard`；需要撤回线上改动时，必须使用安全的 `git revert`。

---

## 三、Godot 编辑器防覆盖守则（切分支/拉代码必做）

Godot 编辑器会在内存里缓存当前打开的场景和资源，如果不提醒用户操作，极易把磁盘上刚拉下来的伙伴新代码覆盖掉：

1. **切分支或 `git pull` 之前**：必须先提醒用户在 Godot 里按 **`Ctrl+S`（macOS 为 `Cmd+S`）** 保存当前正在编辑的场景，确认后再执行 Git 切换/拉取。
2. **切分支或 `git pull` 之后**：必须立刻提醒用户：切回 Godot 看到弹窗时，一定要点击 **“Reload（重新加载）”**，千万不要点“Save / Overwrite（保存覆盖）”。

---

## 四、Godot 2D 防冲突开发规范

为了让两人同时改游戏时尽量**各改各的文件、少撞车**：

1. **场景拆分**：角色、小孩/NPC、UI 面板、小游戏、每一天关卡尽量拆成独立的 `.tscn` 子场景，主场景只负责拼装引用。
2. **数值外置**：商品价格、词库、台词、天次配置优先放在独立的 `.tres` 或 `.json` 数据文件里，避免两人在同一个长脚本里改数字。
3. **跨模块信号通信**：不同系统之间优先通过 `EventBus`（或现有的 `GameLedger` 自动加载信号）通信，减少节点路径硬耦合。
4. **尽量少动 `project.godot`**：非必要不要改动 `project.godot`（如确需加 Autoload 或输入映射，提前告知对方并在独立小 PR 里尽快合并）。
5. **资产与元数据约定**：
   - 保留所有 `*.import` 和 `*.uid` 文件让 Git 正常跟踪（确保双方像素滤镜、导入参数与 UID 完全一致）。
   - 图片、音频、字体等二进制资产已通过 `.gitattributes` 交给 Git LFS 管理，**严禁**把 `.tscn`、`.tres`、`.gd`、`.uid`、`.import` 放进 LFS。

---

## 五、提交与推送硬门槛（无头体检必过）

1. **每次 `git commit` / `git push` 之前，必须跑通本地无头体检脚本**：
   - Windows：`powershell -ExecutionPolicy Bypass -File scripts/validate.ps1`
   - macOS / Linux：`bash scripts/validate.sh`
2. **报错清零才能推送**：如果体检出现任何脚本报错、语法错误或资源丢失，AI 必须先自动定位并修复，重新跑体检直到 **0 报错** 才允许提交和推送。**严禁推送报错代码。**

---

## 六、新电脑 / 伙伴首次克隆自检

当 AI 发现当前电脑尚未完成本地防误推配置时，应自动帮用户补齐（不打扰用户手动敲命令）：
1. 检查并执行 `git config core.hooksPath .githooks`（启用本地 `main` 防误推锁）。
2. 检查并执行 `git lfs install` 与 `git lfs pull`（确保图片与字体资源完整拉取）。
3. 若缺少 `.godot_path.local`，自动搜索本机 Godot 4.7 可执行路径写入 `.godot_path.local`（找不到再简短问用户路径）。
