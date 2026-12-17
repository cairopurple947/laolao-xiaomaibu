class_name WordData
extends RefCounted
## 统一词库与拼音处理工具（与 V7.1 货架、操作词、客栈、奶茶对齐）

const SHELF_WORDS: Dictionary = {
	"candy": [
		{"t": "大大卷", "p": "da da juan"},
		{"t": "跳跳糖", "p": "tiao tiao tang"},
		{"t": "陈皮丹", "p": "chen pi dan"},
		{"t": "大白兔", "p": "da bai tu"},
		{"t": "口哨糖", "p": "kou shao tang"},
		{"t": "泡泡糖", "p": "pao pao tang"},
		{"t": "酸妞糖", "p": "suan niu tang"},
		{"t": "麦丽素", "p": "mai li su"},
		{"t": "西瓜糖", "p": "xi gua tang"},
		{"t": "话梅糖", "p": "hua mei tang"},
	],
	"latiao": [
		{"t": "卫龙", "p": "wei long"},
		{"t": "大面筋", "p": "da mian jin"},
		{"t": "唐僧肉", "p": "tang seng rou"},
		{"t": "臭干子", "p": "chou gan zi"},
		{"t": "素牛筋", "p": "su niu jin"},
		{"t": "亲嘴烧", "p": "qin zui shao"},
		{"t": "辣片", "p": "la pian"},
		{"t": "烤面筋", "p": "kao mian jin"},
		{"t": "牛仔骨", "p": "niu zai gu"},
		{"t": "霸王丝", "p": "ba wang si"},
	],
	"peng": [
		{"t": "开心果", "p": "kai xin guo"},
		{"t": "妙脆角", "p": "miao cui jiao"},
		{"t": "浪味仙", "p": "lang wei xian"},
		{"t": "虾条", "p": "xia tiao"},
		{"t": "薯愿", "p": "shu yuan"},
		{"t": "奇多", "p": "qi duo"},
		{"t": "旺旺雪饼", "p": "wang wang xue bing"},
		{"t": "仙贝", "p": "xian bei"},
		{"t": "洋葱圈", "p": "yang cong quan"},
		{"t": "锅巴", "p": "guo ba"},
	],
	"gan": [
		{"t": "小浣熊", "p": "xiao huan xiong"},
		{"t": "小当家", "p": "xiao dang jia"},
		{"t": "魔法士", "p": "mo fa shi"},
		{"t": "干脆面", "p": "gan cui mian"},
		{"t": "香脆面", "p": "xiang cui mian"},
		{"t": "摇摇面", "p": "yao yao mian"},
		{"t": "点心面", "p": "dian xin mian"},
		{"t": "掌心脆", "p": "zhang xin cui"},
	],
	"tang": [
		{"t": "橘子水", "p": "ju zi shui"},
		{"t": "冰红茶", "p": "bing hong cha"},
		{"t": "酸梅汤", "p": "suan mei tang"},
		{"t": "麦乳精", "p": "mai ru jing"},
		{"t": "小洋人", "p": "xiao yang ren"},
		{"t": "健力宝", "p": "jian li bao"},
		{"t": "北冰洋", "p": "bei bing yang"},
		{"t": "娃哈哈", "p": "wa ha ha"},
		{"t": "营养快线", "p": "ying yang kuai xian"},
		{"t": "冰峰", "p": "bing feng"},
	],
	"bing": [
		{"t": "绿舌头", "p": "lv she tou"},
		{"t": "老冰棍", "p": "lao bing gun"},
		{"t": "小布丁", "p": "xiao bu ding"},
		{"t": "巧乐兹", "p": "qiao le zi"},
		{"t": "三色杯", "p": "san se bei"},
		{"t": "苦咖啡", "p": "ku ka fei"},
		{"t": "冰工厂", "p": "bing gong chang"},
		{"t": "可爱多", "p": "ke ai duo"},
	],
}

const CATEGORY_META: Dictionary = {
	"candy": {"name": "糖果", "price": 10},
	"latiao": {"name": "辣条", "price": 10},
	"peng": {"name": "膨化", "price": 15},
	"gan": {"name": "干脆面", "price": 15},
	"tang": {"name": "饮料", "price": 15},
	"bing": {"name": "冰棍", "price": 10},
	"sausage": {"name": "烤肠", "price": 20},
	"noodle": {"name": "泡面", "price": 25},
	"soda": {"name": "玻璃汽水", "price": 20},
	"flag": {"name": "奥运小旗", "price": 20},
}

const MARTIAN_MAP: Dictionary = {
	"candy": "莪婹①包餹果",
	"latiao": "婹①包辣條",
	"peng": "給莪來包膨囮",
	"gan": "婹①包幹脆麵",
	"tang": "來瓶飲料啦",
	"bing": "婹根栤棍",
}

const ENGLISH_ORDERS: Array[Dictionary] = [
	{"cat": "tang", "prompt": "One water, please!", "word": "water", "label": "水 water"},
	{"cat": "bing", "prompt": "Ice pop, please!", "word": "ice", "label": "冰棍 ice"},
	{"cat": "peng", "prompt": "A bag of chips!", "word": "chips", "label": "薯片 chips"},
	{"cat": "tang", "prompt": "Juice, please!", "word": "juice", "label": "果汁 juice"},
]

const INN_WORDS: Dictionary = {
	"candy": {"t": "桂花糕", "p": "gui hua gao"},
	"latiao": {"t": "酱牛肉", "p": "jiang niu rou"},
	"peng": {"t": "茴香豆", "p": "hui xiang dou"},
	"gan": {"t": "烧饼", "p": "shao bing"},
	"tang": {"t": "女儿红", "p": "nv er hong"},
	"bing": {"t": "冰镇酸梅", "p": "bing zhen suan mei"},
}


static func strip_spaces(pinyin: String) -> String:
	return pinyin.replace(" ", "").to_lower()


static func conflicts(a: String, b: String) -> bool:
	return a.begins_with(b) or b.begins_with(a)


static func pick_non_conflicting(cat: String, active_words: Array[String], use_inn: bool = false) -> Dictionary:
	if use_inn and INN_WORDS.has(cat):
		return INN_WORDS[cat]
	var pool: Array = SHELF_WORDS.get(cat, [])
	var shuffled := pool.duplicate()
	shuffled.shuffle()
	for entry in shuffled:
		var code := strip_spaces(entry["p"])
		var ok := true
		for act in active_words:
			if conflicts(code, act):
				ok = false
				break
		if ok:
			return entry
	return pool[0] if not pool.is_empty() else {"t": "零食", "p": "ling shi"}
