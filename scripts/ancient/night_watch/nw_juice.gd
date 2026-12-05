extends RefCounted

const EXPLOSION=preload("res://art/cosart/night_watch_bay/vfx_pixel_explosion.png")
const RIPPLES=[
 preload("res://art/cosart/mg_15_stone_skipping/ripple_00.png"),
 preload("res://art/cosart/mg_15_stone_skipping/ripple_01.png"),
 preload("res://art/cosart/mg_15_stone_skipping/ripple_02.png"),
 preload("res://art/cosart/mg_15_stone_skipping/ripple_03.png"),
 preload("res://art/cosart/mg_15_stone_skipping/ripple_04.png")
]
const LIGHT_FISH=preload("res://art/cosart/prop_01_fish_lantern/fish_lit.png")
const GOLD:=Color("ffe0a1")
const FIRE:=Color("ff8d46")
const ICE:=Color("a8f7ff")
const RED:=Color("fc665b")
const STEP:=0.11
const PITCH:=[1.0,1.08,1.16,1.24,1.32,1.42]
var time:=0.0
var span:=0.0
var speed:=1.0
var events:Array=[]
var flights:Array=[]
var particles:Array=[]
var rings:Array=[]
var fragments:Array=[]
var fireballs:Array=[]
var water_columns:Array=[]
var vapors:Array=[]
var flash_edge:=0.0
var flashes:Dictionary={}
var badges:Dictionary={}
var popups:Array=[]
var vignette:=0.0
var lamp_loss:=0
var hit_stop:=0.0
var drag_speed:=0.0
var tilt:=0.0
var held_at:=Vector2.ZERO
var last_drag:=Vector2.ZERO
var rng:=RandomNumberGenerator.new()
var flying_card:Dictionary={}
var silent:=DisplayServer.get_name()=="headless"

func begin() -> void:
 time=0.0
 span=0.0
 speed=1.0
 events.clear()
 flights.clear()
 popups.clear()
 flashes.clear()
 badges.clear()
 flying_card.clear()
 hit_stop=0.0

func queue(at:float,kind:String,data:Dictionary={}) -> void:
 if silent:return
 var index:=events.size()
 while index>0 and events[index-1].at>at:index-=1
 events.insert(index,{"at":at,"kind":kind,"data":data})
 span=maxf(span,at)

func beats(at:float,items:Array) -> void:
 for i in range(items.size()):
  var data:Dictionary=items[i].duplicate()
  data.index=i
  queue(at+i*STEP,"beat",data)

func busy() -> bool:
 return not silent and (not events.is_empty() or time<span or hit_stop>0.0)

func accelerate() -> void:
 speed=2.0

func grip(at:Vector2) -> void:
 held_at=at
 last_drag=at
 tilt=0.0
 drag_speed=0.0

func tick(stage,delta:float) -> void:
 var dt:=delta*speed
 if stage.dragging:
  drag_speed=lerpf(drag_speed,(stage.mouse_at.x-last_drag.x)/maxf(delta,0.001),0.39)
  held_at=held_at.lerp(stage.mouse_at,1.0-exp(-delta*29))
  last_drag=stage.mouse_at
 tilt=lerpf(tilt,clampf(drag_speed*0.00075,-deg_to_rad(14),deg_to_rad(14)) if stage.dragging else 0.0,1.0-exp(-delta*15))
 if hit_stop>0.0:
  hit_stop=maxf(0,hit_stop-delta)
  return
 flash_edge=maxf(0.0,flash_edge-dt*5.7)
 vignette=maxf(0.0,vignette-dt*2.9)
 for entries in [particles,rings,popups,fragments,fireballs,vapors,water_columns]:
  for i in range(entries.size()-1,-1,-1):
   var item:Dictionary=entries[i]
   item.age+=dt
   if item.age>=item.life:entries.remove_at(i)
 time+=dt
 while not events.is_empty() and events[0].at<=time:
  var event:Dictionary=events.pop_front()
  stage._play_fx(event.kind,event.data)
  if hit_stop>0:break

func flight(start:Vector2,finish:Vector2,duration:float,color:Color,spread:=0.0,style:="light") -> void:
 flights.append({"start":start,"finish":finish,"at":time,"duration":duration,"color":color,"spread":spread,"style":style})

func electric_water(at:Vector2) -> void:
 if silent:return
 water_columns.append({"at":at,"age":0.0,"life":0.48})
 for i in range(4):
  ring(at,Color("b2e7ff"),24.0+float(i)*17.0,0.82,0.32,float(i)*0.046)
 impact(at,Color("b4ecff"),41,132.0,86.0)

func smoulder(at:Vector2,color:Color,lift:float,count:int) -> void:
 for i in range(count):
  vapors.append({"at":at,"color":color,"lift":lift,"age":0.0,"life":rng.randf_range(0.27,0.62),"drift":rng.randf_range(-25,22),"size":rng.randf_range(10,22)})

func impact(at:Vector2,color:Color,count:int,force:float,gravity:=78.0) -> void:
 if silent:return
 for i in range(count):
  var turn:=rng.randf_range(0,TAU)
  var v:=Vector2.from_angle(turn)*rng.randf_range(force*0.26,force)
  particles.append({"p":at,"v":v,"g":gravity,"color":color.lerp(Color.WHITE,rng.randf_range(0,0.68)),"age":0.0,"life":rng.randf_range(0.25,0.68),"size":rng.randi_range(1,4)})
 if particles.size()>320:particles=particles.slice(-320)

func ring(at:Vector2,color:Color,radius:float,duration:=0.52,aspect:=1.0,initial_age:=0.0) -> void:
 rings.append({"p":at,"color":color,"radius":radius,"age":initial_age,"life":duration,"aspect":aspect})

func pulse(key:String,at:Vector2) -> void:
 badges[key]={"at":at,"start":time}

func badge_amount(key:String) -> float:
 if not badges.has(key):return 0.0
 var u:=clampf((time-float(badges[key].start))/0.53,0,1)
 return (1.0-u)*minf(0.85,sin(u*PI)*1.55)

func flash_row(slot:int,retired:bool) -> void:
 flashes[slot]={"start":time,"retired":retired}

func row_offset(slot:int) -> Vector2:
 if not flashes.has(slot):return Vector2.ZERO
 var age:=time-float(flashes[slot].start)
 return Vector2(sin(age*112)*9*maxf(0.0,1.0-age/0.29),0)

func row_flash(slot:int) -> float:
 if not flashes.has(slot):return 0.0
 return maxf(0.0,1.0-(time-float(flashes[slot].start))/0.24)

static func arc(a:Vector2,b:Vector2,t:float,spread:=0.0) -> Vector2:
 var lift:=minf(96.0,a.distance_to(b)*0.29)+spread
 return a.bezier_interpolate(a.lerp(b,0.26)-Vector2(0,lift),a.lerp(b,0.76)-Vector2(0,lift),b,t)

func aimer(stage,origin:Vector2,end:Vector2,valid:bool) -> void:
 var color:=GOLD if valid else ICE
 for i in range(28):
  var t:=i/28.0
  var a:=arc(origin,end,t,16)
  var b:=arc(origin,end,(i+1.0)/28.0,16)
  stage.draw_line(a,b,Color(color,0.14),7,true)
  var on:=fposmod(t*5.0-time*3.9,1.0)
  if on<0.74:stage.draw_line(a,b,Color(color,0.96 if valid else 0.72),2.0+t,true)
 var forward:=end.direction_to(arc(origin,end,0.96,16))
 var side:=forward.orthogonal()
 stage.draw_colored_polygon(PackedVector2Array([end,end+forward*17+side*7,end+forward*12,end+forward*17-side*7]),color)
 stage.draw_arc(end,12+sin(time*12.0)*2.0,0,TAU,20,Color(color,0.58),1.3,true)

func draw(stage) -> void:
 for shot in flights:
  var u:=float(time-shot.at)/float(shot.duration)
  if u<0 or u>3.7:continue
  if u>1.12:
   var fade:=1.0-clampf((u-1.12)/2.58,0,1)
   for i in range(1,15):
    var spark:=arc(shot.start,shot.finish,i/15.0,shot.spread)
    spark.y+=2.5*sin(i*17.9)*u
    stage.draw_circle(spark,1.0+fade*(i%3),Color(shot.color,0.7*fade))
   continue
  for i in range(14,0,-1):
   var t:=clampf(u-i*0.025,0,1)
   var at:=arc(shot.start,shot.finish,smoothstep(0.0,1.0,t),shot.spread)
   stage.draw_circle(at,2.0+(14-i)*0.29,Color(shot.color,(1.0-i/15.0)*0.43))
  var head:=arc(shot.start,shot.finish,smoothstep(0.0,1.0,clampf(u,0,1)),shot.spread)
  stage.glow(head,23,Color(shot.color,0.27))
  if shot.style=="arrow":
   var tail:=arc(shot.start,shot.finish,maxf(0.0,u-0.075),shot.spread)
   var along:Vector2=(head-tail).normalized()
   stage.draw_line((head-along*16).round(),head.round(),Color("ead5a8"),2)
   stage.draw_colored_polygon(PackedVector2Array([head+along*3,head-along*6+along.orthogonal()*2,head-along*6-along.orthogonal()*2]),Color("e9dfc7"))
  elif shot.style=="fish":
   var flip:float=-1.0 if shot.finish.x<shot.start.x else 1.0
   stage.draw_texture_rect(LIGHT_FISH,Rect2(head-Vector2(11,6),Vector2(22,12)),false,Color(GOLD,0.93),false)
   stage.draw_rect(Rect2((head+Vector2(flip*8,-2)).round(),Vector2(3,2)),Color("fff4d0"))
  else:
   stage.draw_circle(head,5.4,shot.color)
   stage.draw_circle(head,2.8,Color("fff4d0"))
 for item in rings:
  var u:=float(item.age)/float(item.life)
  var radius:=lerpf(8.0,item.radius,ease(u,0.6))
  var shape:=PackedVector2Array()
  for i in range(49):
   var theta:=i*TAU/48.0
   shape.append(item.p+Vector2(cos(theta),sin(theta)*item.aspect)*radius)
  stage.draw_polyline(shape,Color(item.color,(1.0-u)*0.23),8,true)
  stage.draw_polyline(shape,Color(item.color,(1.0-u)*0.88),2,true)
 for item in particles:
  var u:=float(item.age)/float(item.life)
  var at:Vector2=(item.p+item.v*(1.0-exp(-item.age*2.1))/2.1+Vector2(0,item.g)*item.age*item.age).snapped(Vector2.ONE*2)
  var width:=float(item.size)*(1.0-0.55*u)
  stage.draw_rect(Rect2(at,Vector2(width,height_for(width,item.g))),Color(item.color,(1.0-u)*0.9))
 for item in fragments:
  var u:=float(item.age)/float(item.life)
  var at:Vector2=item.p+item.v*item.age+Vector2(0,165)*item.age*item.age
  stage.draw_set_transform(at,float(item.spin)*item.age,Vector2.ONE)
  stage.draw_rect(Rect2(-item.size*0.5,item.size),Color(item.color,1.0-u))
  stage.draw_set_transform(Vector2.ZERO)
 for column in water_columns:
  var u:=float(column.age)/float(column.life)
  var start:Vector2=column.at
  var visibility:=1.0-smoothstep(0.23,0.98,u)
  var height:=68.0*pow(1.0-u,0.62)
  for strand in range(-6,7):
   for i in range(13):
    var v:=i/13.0
    var cross:float=strand*lerpf(1.1,4.1,v*v+u*0.12)
    var wind:=sin(i*2.26+strand*7.0+u*12.0)*3.7*v
    var p:=(start+Vector2(cross+wind,-height*v*(1.0-float(absi(strand))*0.064))).round()
    if absi(strand)>2 and posmod(i+strand+int(15*u),4)==0:continue
    var tint:=Color("e7fcff") if absi(strand)<2 else Color("77c7f6")
    stage.draw_rect(Rect2(p,Vector2(2.0 if absi(strand)>2 else 3.0,4.0)),Color(tint,visibility*(0.45+0.49*v)))
  stage.glow(start,25.0+u*21.0,Color(ICE,visibility*0.58))
 for puff in vapors:
  var u:=float(puff.age)/float(puff.life)
  var size:=Vector2(1.0,0.86)*float(puff.size)*(0.66+u)
  var at:Vector2=puff.at+Vector2(float(puff.drift),-float(puff.lift))*u
  stage.draw_texture_rect_region(EXPLOSION,Rect2((at-size*0.5).round(),size),Rect2(128,0,64,72),Color(puff.color,(1.0-u)*0.57))
 for ball in fireballs:
  var plume:=clampf(float(ball.age)/0.15,0.0,1.0)
  if plume<1.0:
   for strand in range(-5,6):
    var height:=sin(PI*(plume*0.66+0.12))*(56.0-absf(strand)*7.2)*float(ball.scale)
    for bead in range(9):
     var fraction:=bead/9.0
     var point:Vector2=ball.p+Vector2(strand*fraction*(1.6+plume*1.45),-height*fraction)
     stage.draw_rect(Rect2(point.round(),Vector2(2+int(strand%2==0),3)),Color("dbfaff",(1.0-plume)*0.86))
  if ball.age<0.047:continue
  var u:=clampf((float(ball.age)-0.047)/(float(ball.life)-0.047),0.0,1.0)
  var frame:=clampi(floori(u*3.7),0,2)
  var swell:=lerpf(0.55,1.08,smoothstep(0.0,0.35,u))
  var dim:=Vector2(75,84)*swell*float(ball.get("scale",1.0))
  var at:Vector2=ball.p+Vector2(0,-13.0*u)
  var fade:=1.0-smoothstep(0.50,1.0,u)
  var wave_frame:=clampi(floori(u*5),0,4)
  var wake:=Vector2(100,46)*swell*float(ball.get("scale",1.0))
  for ring in range(2):
   var shape:=wake*(1.0+ring*0.24)
   stage.draw_texture_rect(RIPPLES[maxi(0,wave_frame-ring)],Rect2((ball.p-shape*0.5).round(),shape),false,Color(ICE,fade*(0.50-ring*0.14)))
  stage.draw_texture_rect_region(EXPLOSION,Rect2((at-Vector2(dim.x*0.5,dim.y*0.88)).round(),dim),Rect2(frame*64,0,64,72),Color(1,1,1,fade))
  if u<0.68:
   for spout in range(5):
    var distance:=float(spout-2)
    var peak:=sin(PI*u/0.72)*(35-absf(distance)*9)*float(ball.get("scale",1.0))
    var base:Vector2=ball.p+Vector2(distance*6,-3)
    var tip:=base+Vector2(distance*peak*0.25,-peak)
    for j in range(1,5):
     var point:=base.lerp(tip,float(j)/5.0).round()
     stage.draw_line(point,point+Vector2(signf(distance)*2,-3),Color(ICE,(1.0-u)*0.68),1.0)
 if not popups.is_empty():
  var stack:=popups.slice(-mini(3,popups.size()))
  for i in range(stack.size()):
   var item:Dictionary=stack[i]
   var current:=i==stack.size()-1
   var u:=float(item.age)/float(item.life)
   var fade:=1.0-smoothstep(0.63,1.0,u)
   if not current:fade*=0.61
   var y:=270.0-u*6 if current else 208.0+i*23.0
   var pulse:=roundi(sin(minf(1.0,float(item.age)/0.24)*PI)*5)
   var size:=mini(35,19+int(item.index)*3)+pulse if current else 14+i
   if item.get("final",false) and current:size=maxi(32,size)
   var at:=Vector2(480,y)
   var length:float=stage.width(item.text,size)
   stage.draw_rect(Rect2(at-Vector2(length*0.5+12,size*0.82),Vector2(length+24,size*1.13)),Color(0.045,0.062,0.07,fade*(0.28 if current else 0.13)))
   stage.center(item.text,at+Vector2(1,3),size,Color(0.065,0.025,0.025,fade))
   var tint:=Color.WHITE if int(item.index)<2 else GOLD
   if str(item.text).begins_with("城灯") or item.get("critical",false):tint=RED
   stage.center(item.text,at,size,Color(tint,fade))
 if vignette>0 or flash_edge>0:draw_vignette(stage)

func height_for(width:float,gravity:float) -> float:
 return width*(1.7 if gravity<0 else 1.0)

func draw_vignette(stage) -> void:
 if flash_edge>0.0:
  for i in range(6):
   var opacity:=flash_edge*0.055*(1.0-i/6.0)
   stage.draw_rect(Rect2(4*i,4*i,960-8*i,480-8*i),Color(GOLD,opacity),false,4.0)
 for i in range(10):
  var alpha:=vignette*0.035*(1.0-i/10.0)
  stage.draw_rect(Rect2(0,i*4,960,5),Color(0.95,0.12,0.10,alpha*3))
  stage.draw_rect(Rect2(0,475-i*4,960,5),Color(0.95,0.12,0.10,alpha*3))
  stage.draw_rect(Rect2(i*4,0,5,480),Color(0.95,0.12,0.10,alpha*3))
  stage.draw_rect(Rect2(955-i*4,0,5,480),Color(0.95,0.12,0.10,alpha*3))



func shatter(rect:Rect2) -> void:
 var palette:=[Color("966746"),Color("e5c389"),Color("60818a"),Color("2e3d46"),Color("f8c07b")]
 for i in range(32):
  var p:=rect.position+Vector2((i%8)*rect.size.x/8.0,(i/8)*rect.size.y/4.0)
  fragments.append({"p":p,"v":rect.get_center().direction_to(p)*rng.randf_range(34,185),"spin":rng.randf_range(-6,6),"color":palette[i%palette.size()],"age":0.0,"life":rng.randf_range(0.26,0.57),"size":Vector2(rng.randi_range(4,19),rng.randi_range(2,9))})


func flare(at:Vector2,scale:=1.0) -> void:
 fireballs.append({"p":at,"age":0.0,"life":0.82,"scale":scale})
