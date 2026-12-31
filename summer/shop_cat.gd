extends RefCounted
# A call can turn the cat around mid-run. The 12-second basket timer starts on landing.
const WINDOW=12.
const ROAD=1.83
const JUMP=.52
const APPROACH=ROAD+JUMP
const DOOR=Vector2(672,150)
const MAT=Vector2(526,198)
const TAKEOFF=Vector2(362,259)
const BASKET=Vector2(294,188)
var phase:="away"
var elapsed:=0.
var left:=0.
func arrive():
	phase="in";elapsed=0.
func leave():
	elapsed=APPROACH-elapsed if phase=="in" else 0.
	phase="out";left=0.
func advance(dt:float) -> bool:
	if phase=="away":return false
	elapsed+=dt
	if phase=="in" and elapsed>=APPROACH:
		phase="perch";elapsed=0.;left=WINDOW;return true
	if phase=="perch":
		left=maxf(0.,WINDOW-elapsed)
		if left==0.:leave()
	elif phase=="out" and elapsed>=APPROACH:
		phase="away";elapsed=0.
	return false
func position() -> Vector2:
	if phase=="perch":return BASKET
	var time=APPROACH-elapsed if phase=="out" else elapsed
	if time<ROAD:
		var u=time/ROAD
		return DOOR.lerp(MAT,u/.47) if u<.47 else MAT.lerp(TAKEOFF,(u-.47)/.53)
	var t=clampf((time-ROAD)/JUMP,0.,1.)
	return TAKEOFF.lerp(BASKET,t)-Vector2(0,41.*4.*t*(1.-t))
func draw(d):
	if phase=="away":return
	var sitting=phase=="perch";var out=phase=="out"
	var clock=APPROACH-elapsed if out else elapsed
	var jumping=not sitting and clock>=ROAD
	var frame=int(elapsed*(4.5 if sitting else 16.))%8
	var p=position();var depth=clampf(.8+(p.y-150.)*.0018,.8,1.)
	var scale=1. if sitting else (lerpf(1.,.95,sin((clock-ROAD)*PI/JUMP)) if jumping else depth)
	if not jumping:
		d.draw_set_transform(p.round(),0.,Vector2(scale,.23*scale))
		d.draw_circle(Vector2.ZERO,16,Color(.18,.07,.03,.35))
	if not sitting and not jumping:p.y-=1.7*absf(sin(elapsed*TAU*2.))
	var tilt=0.
	if jumping:
		var u=(clock-ROAD)/JUMP
		tilt=sin(PI*u)*(.36-.25*u)
	var squash=1.-.10*(1.-smoothstep(0.,.18,elapsed)) if sitting else 1.
	d.draw_set_transform(p.round(),tilt,Vector2(-scale if out else scale,scale*squash))
	d.stamp(d.asset("shop69/ginger_%s_%d"%["rest" if sitting else "run",frame]),-23,-42,47,44)
	d.draw_set_transform(Vector2.ZERO)
