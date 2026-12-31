extends Node2D
const FONT=preload("res://summer/assets/fusion.woff2")
const INK=Color("462b20")
const PAPER=Color("fff0c5")
const MILK=Color("fff8e3")
const RED=Color("b03822")
const AMBER=Color("ffcd6a")
const COAL=Color("362322")
const MUTED=Color("906342")
const CYAN=Color("99e2ec")
var hotspots:Array=[]
var sprites:Dictionary={}
var pointer:=Vector2(-100,-100)
func txt(x,y,s,n=12,c=INK,align=0,w=-1) -> void:
	draw_string(FONT,Vector2(round(x),round(y)),str(s),align,w,n,c)
func wide(s,n=12) -> float:
	return ceil(FONT.get_string_size(str(s),HORIZONTAL_ALIGNMENT_LEFT,-1,n).x)
func center(x,y,s,n=12,c=INK) -> void:txt(x-wide(s,n)*.5,y,s,n,c)
func rect(x,y,w,h,c) -> void:draw_rect(Rect2(round(x),round(y),round(w),round(h)),c)
func line(x,y,a,b,c,thick=1) -> void:draw_line(Vector2(x,y),Vector2(a,b),c,thick)
func box(x,y,w,h,c=PAPER,border=INK,shade=true) -> void:
	if shade:rect(x+2,y+3,w,h,Color(0.1,.04,.03,.34))
	rect(x,y,w,h,border);rect(x+1,y+1,w-2,h-2,c)
func image(file) -> Texture2D:
	if not sprites.has(file):sprites[file]=load(file)
	return sprites[file]
func stamp(tex,x,y,w=-1,h=-1) -> void:
	if w<0:draw_texture(tex,Vector2(round(x),round(y)))
	else:draw_texture_rect(tex,Rect2(round(x),round(y),w,h),false)
func asset(name) -> Texture2D:return image("res://summer/assets/"+name+".png")
func icon(n,x,y,sz=26) -> void:stamp(asset("ui"+str(n)),x,y,sz,sz)
func held_texture(k:String) -> Texture2D:
	if k=="noodle":return asset("cup63")
	if k=="sausage":return asset("sausage61")
	if k in ["candy","latiao","peng","gan","tang","bing"]:return image("res://refine/assets/carry_"+k+".png")
	return image("res://complete/assets/icon_soda.png")
func product(k,x,y) -> void:
	var tex=held_texture(k);stamp(tex,x-tex.get_width()*.5,y-tex.get_height()*.5)
func hot(x,y,w,h,action) -> bool:
	var r=Rect2(x,y,w,h);hotspots.append([r,action]);return r.has_point(pointer)
func hit() -> String:
	for n in range(hotspots.size()-1,-1,-1):
		if hotspots[n][0].has_point(pointer):return hotspots[n][1]
	return ""
func money(j) -> String:return "%.1f"%(float(j)/10.)
func keychar(code:int) -> String:
	if code>=KEY_A and code<=KEY_Z:return String.chr(97+code-KEY_A)
	return ""
func button(x,y,w,h,text,token,primary=false) -> void:
	var over=hot(x,y,w,h,token);box(x,y,w,h,AMBER if over else (RED if primary else PAPER),INK,false);center(x+w/2.,y+h*.5+4,text,12,MILK if primary and not over else INK)