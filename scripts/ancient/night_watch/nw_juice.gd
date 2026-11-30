extends RefCounted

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
 vignette=maxf(0.0,vignette-dt*2.9)
 for entries in [particles,rings,popups,fragments,fireballs]:
  for i in range(entries.size()-1,-1,-1):
   var item:Dictionary=entries[i]
   item.age+=dt
   if item.age>=item.life:entries.remove_at(i)
 time+=dt
 while not events.is_empty() and events[0].at<=time:
  var event:Dictionary=events.pop_front()
  stage._play_fx(event.kind,event.data)
  if hit_stop>0:break

func flight(start:Vector2,finish:Vector2,duration:float,color:Color,spread:=0.0) -> void:
 flights.append({"start":start,"finish":finish,"at":time,"duration":duration,"color":color,"spread":spread})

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
   var at:=arc(shot.start,shot.finish,t,shot.spread)
   stage.draw_circle(at,2.0+(14-i)*0.29,Color(shot.color,(1.0-i/15.0)*0.43))
  var head:=arc(shot.start,shot.finish,clampf(u,0,1),shot.spread)
  stage.glow(head,23,Color(shot.color,0.27))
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
  var at:Vector2=(item.p+item.v*item.age+Vector2(0,item.g)*item.age*item.age).snapped(Vector2.ONE*2)
  var width:=float(item.size)*(1.0-0.55*u)
  stage.draw_rect(Rect2(at,Vector2(width,height_for(width,item.g))),Color(item.color,(1.0-u)*0.9))
 for item in fragments:
  var u:=float(item.age)/float(item.life)
  var at:Vector2=item.p+item.v*item.age+Vector2(0,165)*item.age*item.age
  stage.draw_set_transform(at,float(item.spin)*item.age,Vector2.ONE)
  stage.draw_rect(Rect2(-item.size*0.5,item.size),Color(item.color,1.0-u))
  stage.draw_set_transform(Vector2.ZERO)
 for ball in fireballs:
  var u:=float(ball.age)/float(ball.life)
  var radius:=8.0+ease(u,0.32)*40.0
  var at:Vector2=ball.p+Vector2(0,-19)*u
  stage.glow(at,radius*2.0,Color(FIRE,(1.0-u)*0.51))
  for i in range(13):
   var angle:=i*TAU/13.0+u*1.3
   var radius_jitter:=radius*(0.35+0.48*absf(sin(i*5.7)))
   var spark:=at+Vector2.from_angle(angle)*radius_jitter
   var size:=lerpf(17.0,5.0,u)*(0.85+0.7*absf(sin(i*8.31)))
   stage.draw_rect(Rect2(spark.snapped(Vector2.ONE*2)-Vector2.ONE*size*0.5,Vector2.ONE*size),Color(FIRE.lerp(GOLD,0.15+0.52*(1.0-u)),pow(1.0-u,0.63)))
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
   stage.center(item.text,at,size,Color(GOLD,fade))
 if vignette>0:draw_vignette(stage)

func height_for(width:float,gravity:float) -> float:
 return width*(1.7 if gravity<0 else 1.0)

func draw_vignette(stage) -> void:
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


func flare(at:Vector2) -> void:
 fireballs.append({"p":at,"age":0.0,"life":0.99})
