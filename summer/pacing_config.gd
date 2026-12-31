class_name PacingConfig
extends Resource
## 小卖部节奏与手感配置（可直接在 Godot 右侧检查器拖滑块调参，Ctrl+S 保存后按 F6 立刻生效）

@export_group("波次时间点（秒）")
@export_range(60.0, 240.0, 5.0) var 营业总时长 := 150.0
@export_range(15.0, 120.0, 1.0) var 第一波开始时间 := 38.0
@export_range(25.0, 135.0, 1.0) var 中场休息开始时间 := 68.0
@export_range(35.0, 145.0, 1.0) var 第二波开始时间 := 96.0

@export_group("来客节奏与同屏人数")
@export_range(1.5, 10.0, 0.1) var 热身来客间隔 := 5.2
@export_range(1, 4, 1) var 热身最多同屏人数 := 2
@export_range(1.0, 8.0, 0.1) var 第一波来客间隔 := 3.2
@export_range(1, 4, 1) var 第一波最多同屏人数 := 3
@export_range(1.0, 8.0, 0.1) var 第二波来客间隔 := 2.6
@export_range(1, 4, 1) var 第二波最多同屏人数 := 4

@export_group("宽容度与手感")
@export_range(0.5, 2.5, 0.05) var 顾客耐心倍率 := 1.15
@export_range(6.0, 30.0, 1.0) var 收钱阶段最少耐心 := 16.0
@export_range(0.6, 2.0, 0.05) var 主角走速倍率 := 1.0
