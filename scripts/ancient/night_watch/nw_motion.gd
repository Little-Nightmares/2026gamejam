extends RefCounted
## Presentation-only clocks. Never advance or randomize the rules state.
const SAIL_DURATION:=0.40
const SHOT_DURATION:=0.19
const HIT_PAUSE:=0.016
const CLOSURE_DURATION:=1.2

static func sail(t:float) -> float:
 t=clampf(t,0.0,1.0)
 if t<0.123:return -0.035*sin(PI*t/0.123)
 if t<0.80:
  var u:float=(t-0.123)/0.677
  return 1.055*(u*u*(3.0-2.0*u))
 var v:float=(t-0.80)/0.20
 return 1.0+0.055*(1.0-v)*(1.0-v)*cos(v*PI)

static func lightning(t:float) -> float:
 if t<0.04:return 0.0
 if t<0.11:return 1.0-smoothstep(0.075,0.11,t)*0.25
 if t<0.16:return 0.0
 if t<0.24:return 0.75*(1.0-smoothstep(0.19,0.24,t)*0.45)
 if t>=0.58:return 0.0
 return 0.32*exp(-(t-0.24)*8.8)*(1.0-smoothstep(0.52,0.58,t))
