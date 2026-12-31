extends RefCounted
# Separate evening sample and earned-shift records. Alternate snapshots so a failed save cannot replace the only good copy.
const FIELDS=["wish","goal","cast23","cash","board","flag","tickets","wins","dolls_left","prize_map","sheets","upgrades","mine_best","mine_stars","fruit_best","fruit_stars","games","promise"]
var test_mode:=false
var save_prefix:=""
func _init(test:=false):
    test_mode=test
    save_prefix="user://check_%d_"%Time.get_ticks_usec() if test else "user://night4_"
func read(path:String) -> Dictionary:
    if not FileAccess.file_exists(path):return {}
    var record=JSON.parse_string(FileAccess.get_file_as_string(path))
    return record if record is Dictionary else {}
func previous() -> Dictionary:
    if test_mode:return {}
    var parent=ProjectSettings.globalize_path("user://").trim_suffix("/").get_base_dir()
    for id in ["70M","70L","70C","70B"]:
        var old=read(parent.path_join("SummerShop_August"+id+"/v5_aug2_trial.json"))
        if old.get("day")==3 and old.get("version")==1 and not old.get("preview53",false) and old.has_all(["cash","upgrades","talk","wish","goal"]):return old
    return {}
func build(ledger:Dictionary,actor:int,prior:Dictionary,preview:bool) -> Dictionary:
    var d={"version":1,"day":4,"sample":preview,"cast23":actor,"cash":420,"goal":1200,"wish":"拓麻歌子","board":false,"flag":false,"dolls_left":0,"tickets":0,"wins":0,"sheets":[],"prize_map":[],"upgrades":[],"mine_best":150,"mine_stars":2,"fruit_best":5,"fruit_stars":2,"games":2,"promise":false,"talk":[],"yesterday_talk":[],"ridge_stars":0,"ridge_rounds":0,"ridge_played":false,"ridge_best":0,"ridge_last":"","asleep":false,"linked":not prior.is_empty()}
    for key in FIELDS:
        if prior.has(key):d[key]=prior[key]
    d.cast23=actor;d.yesterday_talk=prior.get("talk",[]).duplicate();d.balance_before=int(d.cash)
    d.dolls_left=prior.get("dolls_left",maxi(0,8-int(prior.get("flags_sold",0))) if d.flag else 0)
    d.sale=int(ledger.sales_jiao);d.served=int(ledger.served);d.missed=int(ledger.missed);d.pay=int(ledger.total_jiao);d.wage=int(ledger.wage_jiao);d.share=int(ledger.share);d.cash+=d.pay
    normalize(d);return d
func sample() -> Dictionary:
    return build({"served":24,"missed":0,"sales_jiao":520,"wage_jiao":500,"share":104,"total_jiao":604},1,{},true)
func normalize(d:Dictionary) -> void:
    for key in ["cast23","cash","goal","mine_stars","mine_best","fruit_stars","fruit_best","ridge_stars","ridge_rounds","ridge_best","pay","wage","sale","served","missed","share","dolls_left","tickets","wins","games","balance_before"]:d[key]=int(d[key])
    for key in ["upgrades","talk","yesterday_talk"]:
        for i in d[key].size():d[key][i]=int(d[key][i])
func file(demo:bool,i:int) -> String:return save_prefix+("preview" if demo else "played")+str(i)+".json"
func restore(demo:bool) -> Dictionary:
    var best:Dictionary={}
    for idx in 2:
        var d=read(file(demo,idx))
        if not d.has_all(["revision","day","version","sample","talk","upgrades","ridge_played","ridge_rounds","cash","ridge_stars","balance_before","sale"]) or d.day!=4 or d.version!=1 or d.sample!=demo:continue
        if not d.has_all(["wish","goal","cast23","mine_stars","mine_best","fruit_stars","fruit_best","ridge_best","pay","wage","served","missed","share","dolls_left","tickets","wins","games","yesterday_talk","linked","board","flag"]):continue
        if not (d.talk is Array and d.upgrades is Array and d.yesterday_talk is Array) or d.talk.size()>4:continue
        if d.ridge_played != (d.ridge_rounds>0):continue
        if not d.upgrades.all(func(q):return (q is float or q is int) and int(q) in [0,1,2,3,4]) or not d.talk.all(func(q):return (q is float or q is int) and int(q) in [0,1]):continue
        if d.revision>best.get("revision",-1):best=d
    if not best.is_empty():normalize(best)
    return best
func persist(d:Dictionary) -> bool:
    var revision=int(restore(d.sample).get("revision",0))+1
    var path=file(d.sample,revision%2);var f=FileAccess.open(path,FileAccess.WRITE)
    if not f:return false
    var copy=d.duplicate(true);copy.revision=revision
    f.store_string(JSON.stringify(copy));f.flush();var ok=f.get_error()==OK;f.close()
    if not ok or read(path).get("revision",0)!=revision:return false
    d.revision=revision;return true
