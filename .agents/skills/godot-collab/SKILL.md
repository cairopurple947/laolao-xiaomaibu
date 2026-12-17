---
name: godot-collab
description: 《姥姥的小卖部》Godot 4.7 双人 GitHub 协作标准技能。包含开工同步、体检提 PR、试玩伙伴分支、安全合并上线、大白话解冲突、一键安全回滚 6 套自然语言工作流，全程大白话交互，严防把项目改坏。
---

# Godot 4.7 双人协作技能（`godot-collab`）

## 核心原则

1. **全程大白话沟通**：告诉用户“我现在在帮你做什么”“你需要点哪里”，不要甩晦涩术语。
2. **安全前置检查（每次流程开始前静默检查）**：
   - 确认已启用本地钩子：`git config --get core.hooksPath` 应为 `.githooks`（没有就自动跑 `git config core.hooksPath .githooks`）。
   - 确认 `.godot_path.local` 指向本机存在的 Godot 4.7 可执行文件（缺失则自动搜索补齐，找不到再问用户）。
   - 确认 `git lfs` 已就绪。
3. **严格遵守 `AGENTS.md`**：绝不直推 `main`、绝不 `--force`、绝不 `--no-verify`、绝不推报错代码。

---

## 流程 1：开工同步
**触发示例**：“我要开始改游戏了”、“帮我同步一下最新代码开工做第3天”、“准备干活”。

**执行步骤**：
1. **提醒保存**：先提醒用户在 Godot 里按 **`Ctrl+S`（macOS `Cmd+S`）** 保存当前画面（如果用户刚打开没改过可直接继续）。
2. **检查未提交改动**：运行 `git status --short`。
   - 如果当前分支有未提交的半成品改动，先用大白话告诉用户改了什么，问用户是“先暂存收起来（`git stash`）”，还是“先提交到当前个人分支”。绝不丢弃用户改动。
3. **拉取最新正式版**：
   - `git fetch origin`
   - `git checkout main`
   - `git pull --ff-only origin main`
   - `git lfs pull`
4. **新建个人功能分支**：
   - 根据用户想做的事自动起一个清晰分支名：`<用户代号>/<英文或拼音短名>`（例如 `a/day3-shop`、`b/qq-story`；如不知道代号，优先参考 Git 用户名或简短问一次）。
   - 执行 `git checkout -b <分支名>`。
5. **提醒重新加载**：告诉用户最新正式版已同步好、新分支已建好，如果 Godot 弹出文件变化提示请点 **“Reload（重新加载）”**，现在可以放心开工！

---

## 流程 2：体检并提交给对方预览（提 PR）
**触发示例**：“改完了，发给伙伴看看”、“提交一下代码”、“帮我提个 PR 预览”。

**执行步骤**：
1. **防误改 `main` 兜底**：检查当前分支名（`git branch --show-current`）。如果误留在 `main` 且有改动，先自动建一个新分支 `git checkout -b <代号>/<功能名>` 把改动带过去，绝不留在 `main` 提交。
2. **提醒保存**：提醒用户在 Godot 按 **`Ctrl+S`（macOS `Cmd+S`）** 确保场景已落盘。
3. **跑本地无头体检（硬门槛）**：
   - Windows：`powershell -ExecutionPolicy Bypass -File scripts/validate.ps1`
   - macOS / Linux：`bash scripts/validate.sh`
   - **若报错**：用大白话告诉用户哪里报错、自动排查修复后重跑体检，直到 0 报错为止；未通过绝不推送。
4. **核对并提交**：
   - 运行 `git status --short` 和 `git diff --stat`，用一两句大白话向用户汇报本次修改了哪些文件/内容。
   - 执行 `git add -A`（核对无误提交临时垃圾）并 `git commit -m "<简洁清晰的中文说明>"`。
5. **推送并发起 PR**：
   - `git push -u origin <当前分支名>`
   - 检查是否已有对应 PR（`gh pr view`）；若无则执行 `gh pr create --base main --title "<中文标题>" --body "<大白话改动说明与试玩要点>"`。
6. **汇报结果**：把 PR 链接发给用户，告诉用户“云端安检门正在自动检查，变绿后发给伙伴试玩或直接合并就行”。

---

## 流程 3：试玩对方分支
**触发示例**：“帮我切到伙伴的分支试玩一下”、“我想看看对方刚改的版本”。

**执行步骤**：
1. **提醒保存**：先提醒用户在 Godot 里按 **`Ctrl+S`（macOS `Cmd+S`）**。
2. **保护自己当前工作**：运行 `git status --short`。如果有未提交改动，先提醒并帮用户 `git stash push -u -m "试玩伙伴分支前暂存"`（或提交到自己的分支），记住用户原来的分支名以便切回。
3. **查找对方 PR / 分支**：
   - `git fetch origin`
   - `gh pr list --state open`（如果有多个打开的 PR，用大白话列出标题让用户选一个；只有一个就直接切换）。
4. **切换并拉取大文件**：
   - `gh pr checkout <PR编号>`
   - `git lfs pull`
5. **提醒试玩**：提醒用户在 Godot 弹窗点 **“Reload（重新加载）”**，现在就能直接按 F5 试玩对方版本啦！并告诉用户：“试玩完随时跟我说‘切回我自己的分支’或者‘没问题，合并上线’。”

---

## 流程 4：安全合并上线
**触发示例**：“试玩没问题，合并到正式版吧”、“把这个 PR 合进 main”。

**执行步骤**：
1. **定位目标 PR**：运行 `gh pr list --state open` 确定要合并的 PR（多个时让用户确认编号/标题）。
2. **核查云端安检门与冲突状态**：
   - `gh pr view <PR编号> --json state,mergeable,statusCheckRollup,title,headRefName`
   - 如果云端检查还在跑，提示用户稍等片刻或帮忙等待检查通过；
   - 如果检查失败（红叉），查看失败日志用大白话解释原因，**绝不强行合并**；
   - 如果有冲突，转入 **流程 5：大白话解冲突**。
3. **执行安全合并**：
   - 云端体检全绿且无冲突后，执行：`gh pr merge <PR编号> --squash --delete-branch`（把整个功能合成一个干净节点，后续万一要一键回滚非常清爽）。
4. **同步本地 `main`**：
   - 提醒用户 Godot 按 `Ctrl+S`（如当前在待删分支）。
   - `git checkout main`
   - `git pull --ff-only origin main`
   - `git lfs pull`
5. **汇报结果**：告诉用户正式版已安全上线！如果仓库启用了网页版导出，顺便告知云端正在自动更新在线试玩版（大约 1～2 分钟后生效），并提醒 Godot 弹窗点 **“Reload”**。

---

## 流程 5：大白话解冲突
**触发示例**：“合并冲突了怎么办”、“帮我解决一下代码冲突”。

**执行步骤**：
1. **安抚与定调**：告诉用户“别担心，两个人改到同一个地方很正常，不会丢代码，我们一起选保留哪边”。
2. **拉取最新 `main` 并尝试合并到当前功能分支**：
   - 提醒 Godot 按 `Ctrl+S` 后，在功能分支运行 `git fetch origin` 和 `git merge origin/main`（若已在冲突状态则直接检查）。
3. **列出冲突文件并用大白话翻译**：
   - 运行 `git diff --name-only --diff-filter=U` 找出冲突文件。
   - 读取每个冲突区块，用大白话向用户对比解释：“**你这边改了什么**” vs “**伙伴那边改了什么**”，并给出合并建议（例如两边都保留、还是以某一边为准）。
   - 特别注意：`.tscn` / `project.godot` 冲突需要仔细保留节点引用、UID 与 `ext_resource` ID 不重复；图片/音频等二进制文件冲突只能选保留哪一版（先向用户说明两版差别再选）。
4. **按用户决定完成合并并强制体检**：
   - 解决冲突标记，移除所有 `<<<<<<<` / `=======` / `>>>>>>>`。
   - 跑通本地无头体检（`validate.ps1` / `validate.sh`），确认 0 报错。
   - `git add` 解决后的文件 → `git commit -m "合并最新正式版并解决冲突"` → `git push`。
5. **提醒 Reload**：提醒用户在 Godot 点 **“Reload（重新加载）”** 检查一下画面。

---

## 流程 6：一键安全回滚（`git revert`）
**触发示例**：“刚才合上去的有 bug，退回上一版”、“帮我撤回这次合并”。

**执行步骤**：
1. **绝不使用破坏性重置**：严禁 `git reset --hard` + 强推，统一使用 `git revert` 生成一条安全撤回记录，这样伙伴下次同步绝不会炸。
2. **展示最近几次正式版更新**：
   - `git fetch origin`
   - `git log origin/main -n 5 --oneline --date=short --format="%h %ad %s"`
   - 用大白话列出最近几次合并记录，请用户确认要撤回哪一条（如果是“刚合的那一版”，直接指出最新一条请用户点头确认）。
3. **在回滚分支执行安全撤回**：
   - 提醒 Godot 按 `Ctrl+S`。
   - 从最新 `origin/main` 建分支：`git checkout -b revert/<短commit号> origin/main`。
   - 执行 `git revert --no-edit <目标commit号>`（如是 merge commit 自动带 `-m 1`）。
4. **体检并合并上线**：
   - 跑通本地无头体检脚本（`validate.ps1` / `validate.sh`），确保回滚后的版本 0 报错。
   - `git push -u origin revert/<短commit号>`。
   - 发起 PR 并等云端安检通过后合并（或请用户确认后立即 `gh pr merge --squash --delete-branch`）。
   - 同步本地 `main` 并提醒 Godot 点 **“Reload”**，告知已安全退回上一版！
