extends RefCounted
# Each choice: opening, highlighted word, ending, unaccented pinyin.
const CHOICES=[
	[["其实我也在", "等你", "上线。", "dengni"], ["你写的火星文，", "教我", "呗。", "jiaowo"]],
	[["在呀，给你冰瓶", "橘子水", "。", "juzishui"], ["在！带上玻璃球来", "找我", "玩！", "zhaowo"]],
	[["那就", "开玩", "，你教我！", "kaiwan"], ["我得下了，", "明天见", "！", "mingtianjian"]]
]

static func full(step:int,index:int) -> String:
	var c=CHOICES[step][index]
	return c[0]+c[1]+c[2]

static func lines(step:int,data:Dictionary) -> Array:
	match step:
		0:
			if data.late:
				return ["伱撿到紙條啦！", "我都跑到球场了，又绕回来瞄了一眼。", "怕电扇把那张纸吹跑了。"]
			return ["伱來啦！说好八点，我七点五十就上了。", "班里人看我写字都笑，你居然看懂了。", "那张纸条我攥了半天才敢给你。"]
		1:
			var echo="嘿嘿，我还怕只有我盯着那只企鹅呢。" if data.talk[0]==0 else "好啊！伱是你，莪是我。咱俩的暗号。"
			return [echo,"去年也有人跟我约好，第二天一起玩。","我抱着球等到中午，才知道他回城了。","这几天……你还在店里吗？"]
		2:
			var meet="好！瓶盖归你，攒够了咱们串风铃。" if data.promise else "好！下回我带玻璃球去，分你一半。"
			return [meet,"你表哥也把星石矿场传给你啦？","陪我玩一局吧！拿到 150 分，","就有 2 颗星，能换双跑得快的回力鞋。"]
		_:
			var bye="下回去拿橘子水。说好了啊。" if data.promise else "我把那颗蓝玻璃球给你留着。"
			if data.talk[2]==1:return ["好，晚安。",bye]
			if data.games==0:return ["手别急，瞄准了再敲最后一下。",bye]
			return ["比我头一回厉害多了！" if data.mine_best>=150 else "我头一回也老抓空，下次咱俩再试。",bye]

