class_name PacingConfig
extends Resource
## 小卖部节奏与手感配置（牵一发而动全身 + PvZ 动态清场刷新）
## 改「营业总时长」时，所有波次节点、小红旗、夕阳进度会自动按比例缩放。

@export_group("总时长与波次比例（牵一发动全身）")
@export_range(60.0, 240.0, 5.0) var 营业总时长 := 150.0
@export_range(0.10, 0.45, 0.01) var 第一波开始占比 := 0.25
@export_range(0.30, 0.70, 0.01) var 中场休息开始占比 := 0.48
@export_range(0.50, 0.85, 0.01) var 第二波开始占比 := 0.66

@export_group("PvZ 动态来客节奏")
@export_range(2.0, 10.0, 0.1) var 热身保底间隔 := 5.5
@export_range(1, 4, 1) var 热身最多同屏人数 := 2
@export_range(2.0, 8.0, 0.1) var 第一波保底间隔 := 4.2
@export_range(1, 4, 1) var 第一波最多同屏人数 := 3
@export_range(1.8, 8.0, 0.1) var 第二波保底间隔 := 3.5
@export_range(1, 4, 1) var 第二波最多同屏人数 := 4
@export_range(0.4, 3.0, 0.1) var 清场提前来客秒数 := 1.2
@export_range(0.5, 4.0, 0.1) var 预告后缓冲秒数 := 1.8

@export_group("宽容度与手感")
@export_range(0.5, 2.5, 0.05) var 顾客耐心倍率 := 1.2
@export_range(6.0, 30.0, 1.0) var 收钱阶段最少耐心 := 16.0
@export_range(0.6, 2.0, 0.05) var 主角走速倍率 := 1.0


func wave1_sec() -> float:
	return 营业总时长 * 第一波开始占比


func intermission_sec() -> float:
	return 营业总时长 * maxf(中场休息开始占比, 第一波开始占比 + 0.10)


func wave2_sec() -> float:
	return 营业总时长 * maxf(第二波开始占比, 中场休息开始占比 + 0.12)


func stop_spawn_sec() -> float:
	return 营业总时长 * 0.93
