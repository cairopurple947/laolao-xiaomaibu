class_name PacingConfig
extends Resource
## 小卖部节奏与手感配置（按第一天循序渐进调校 + PvZ 动态清场刷新）
## 只改「营业总时长_秒」，所有波次节点、小红旗、夕阳变色与剧情点会自动等比缩放。

@export_group("1. 总时长与波次节点（比例联动）")
@export_range(60.0, 240.0, 5.0) var 营业总时长_秒 := 150.0
@export_range(0.15, 0.40, 0.01) var 第一波开始_占比 := 0.26
@export_range(0.35, 0.65, 0.01) var 中场休息_占比 := 0.48
@export_range(0.55, 0.85, 0.01) var 最终波开始_占比 := 0.66
@export_range(0.5, 4.0, 0.1) var 预告后缓冲_秒 := 2.0

@export_group("2. 循序渐进：各阶段来客密度")
@export_range(2.5, 10.0, 0.1) var 热身_保底间隔秒 := 6.2
@export_range(1, 4, 1) var 热身_最多同屏人 := 2
@export_range(2.0, 8.0, 0.1) var 第一波_保底间隔秒 := 4.6
@export_range(1, 4, 1) var 第一波_最多同屏人 := 3
@export_range(1.8, 8.0, 0.1) var 最终波_保底间隔秒 := 3.4
@export_range(1, 4, 1) var 最终波_最多同屏人 := 4

@export_group("3. PvZ 动态防卡手（清得快才来得快）")
@export_range(0.6, 4.0, 0.1) var 热身_空店补客秒 := 1.8
@export_range(0.5, 3.0, 0.1) var 高峰_清场补客秒 := 1.2

@export_group("4. 宽容度与爽感系数")
@export_range(0.6, 2.5, 0.05) var 顾客耐心倍率 := 1.30
@export_range(8.0, 30.0, 1.0) var 收钱阶段最少耐心_秒 := 18.0
@export_range(0.7, 2.0, 0.05) var 主角走速倍率 := 1.05


func wave1_sec() -> float:
	return 营业总时长_秒 * 第一波开始_占比


func intermission_sec() -> float:
	return 营业总时长_秒 * maxf(中场休息_占比, 第一波开始_占比 + 0.12)


func wave2_sec() -> float:
	return 营业总时长_秒 * maxf(最终波开始_占比, 中场休息_占比 + 0.12)


func stop_spawn_sec() -> float:
	return 营业总时长_秒 * 0.93
