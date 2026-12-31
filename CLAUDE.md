# 姥姥的小卖部 · 接手必读

## 项目定位

2008年暑假小卖部打字经营游戏（Godot 4.7.2）。七天流程，每天白天打字卖货 + 晚上电脑QQ。
完整玩法见 `../七天流程.md`（项目根，2026-12-14 定稿）。

## 目录索引

```
游戏流程/第N天/         每天白天 .gd + 晚上电脑 .tscn
游戏流程/4个小游戏/     四个小游戏场景（D1/2/4/6解锁）
素材和底层/脚本/        公共账本.gd（autoload）、母版脚本、词库数据.gd
素材和底层/美术_第一天/ bg_day1.png（640×360）、crate_empty.png
素材和底层/人物_缩小/大店/ me.png walk0-7.png grandma.png walk*_face.png
素材和底层/字体/        fusion.woff2
../美术/构图/大一点/    参考图、edit脚本
```

**当前状态见** `STATUS.md`（同级）。

## 坐标系与关键常量

`第1天_切片.gd` 代表所有白天场景的技术模式：

- `CAM_S=2/3`，`CAM_O=(160,35)`；old→screen = CAM_O + old×CAM_S
- 背景/HUD 用 `_screen_space(c)` 画（1:1屏幕坐标），道具/人物在 world 坐标下
- **全分层**：`美术_第一天/分层/bg_empty.png` 是空屋子（墙、地、门）；
  每件道具一张 640×360 透明 PNG（`L_*.png`：shelf/cabinet/lamp/calendar/phone/
  freezer/counter/items/rack/soda/crates/bench/boxes/fan），清单在 `layers.json`
  （`wall` = 墙挂类永远在人后；`bottom[640]` = 每列最低不透明像素）
- 绘制：`_draw_world()` 先画空屋 + 墙挂层，再把“地面道具 + 人”按脚点排序；
  人脚屏幕 Y 比道具在该列的 `bottom` 更小 = 人在道具后面，道具压人
- 改构图：`美术/分层/split_all.py` 里的多边形改了重切；新加一层就往 SPEC 里加一条
- `foot_y(x)=169.5-0.406×(x-304.5)` 柜台后我的脚Y（old坐标）
- `kid_foot_y(x)=399.3-0.405×x` 通道小孩脚Y
- `top_mid(x)=321.3-0.405×x` 柜台台面Y
- 我绕柜台走法：沿台面到 `ENTRY_X=-24`（杂志架左边缝），拐角 `CORNER1=(-24,400)` 下地
- 汽水筐：我站 `SODA_STAND=(-12,406.5)`，小孩站 `SODA_SPOTS=[(-34,422),(2,424)]`，
  空瓶搁 `CRATE_BOTTLE=(-48,379)`；任务路点哨兵是 `(-1,-1)`，**按 y<0 判断**（筐边 x 是负数）
- CanvasLayer：0=world / 2=tags / 3=hud / 4=over（dither 层已按用户要求去掉）

## autoload：GameLedger（公共账本.gd）

常用：`cash_jiao`、`current_day`、`go_to_scene(path)`、`set_meta(k,v)`、`last_day_summary`、`ensure_standalone_mock(day,cash,stars)`

## 测试命令

```
# 需要显式传场景，否则停在开场剧情
Godot_v4.7.2-stable_win64.exe --path . "res://游戏流程/第1天/第1天_切片.tscn" -- --bot
Godot_v4.7.2-stable_win64.exe --path . "res://游戏流程/第1天/第1天_切片.tscn" -- --shot
```

旧切片截图输出：`user://d1_*.png`。七天版正式入口及测试方法见 `STATUS.md` 和 `使用说明.md`。

## 美术

- 画风：1990s DOS 仙剑像素风，Bayer 4×4 dither 后处理
- 生图：`http://127.0.0.1:3719` + header `X-Local-App: mj-studio`，不用先问
- 序列帧（走路循环等）：`http://127.0.0.1:3212`
- 透视参考：`../../构图参考.png`
- 梦核/仙剑=纯画面风格，内容不要恐怖/记忆错乱

## 开发规范

- 改某天玩法前先对照 `../七天流程.md` 核对道具/朋友归属
- 任务完成后只更新 `STATUS.md`，不新建交接文档
- 简单改动直接做；复杂任务先报方案再动代码
- 禁止无故遍历全部 `.gd` 文件
