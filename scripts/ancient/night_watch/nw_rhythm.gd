extends RefCounted
## Dual-player smooth crossfade BGM controller synced to teammate's 118 BPM original theme.
const BPM:=118.0
const BEATS:=32
const TRACK:="res://audio/bgm/night_watch_ambient_battle.wav"
const SUSPENSE_TRACK:="res://audio/bgm/teammate_suspense_loop.wav"
var battle_player:AudioStreamPlayer
var suspense_player:AudioStreamPlayer
var phase:=0.0
var pulse:=0.0
var fallback_time:=0.0
var active:=false
var mix:=0.0 # 0.0 = suspense, 1.0 = battle
var silent:=DisplayServer.get_name()=="headless"

func _init(owner:Node) -> void:
 if silent:return
 battle_player=_make_player(owner,"NightWatchBattleMusic",TRACK)
 suspense_player=_make_player(owner,"NightWatchSuspenseMusic",SUSPENSE_TRACK)

func _make_player(owner:Node,node_name:String,path:String) -> AudioStreamPlayer:
 var p:=AudioStreamPlayer.new()
 p.name=node_name
 p.bus=&"Music"
 p.process_mode=Node.PROCESS_MODE_ALWAYS
 p.volume_db=-60.0
 var stream:=load(path) as AudioStream
 if stream!=null:p.stream=stream
 owner.add_child(p)
 return p

static func sample(seconds:float) -> Vector2:
 var beat:=maxf(0.0,seconds)*BPM/60.0
 var fraction:=fposmod(beat,1.0)
 return Vector2(fraction,exp(-fraction*11.0))

func tick(delta:float,in_battle:bool,watch:int,ducked:bool=false) -> void:
 active=in_battle
 var target_mix:=1.0 if in_battle else 0.0
 mix=move_toward(mix,target_mix,delta/0.85)
 if not silent:
  _drive_player(battle_player,mix,(1.5+clampi(watch,0,4)*0.45)-(4.0 if ducked else 0.0))
  _drive_player(suspense_player,1.0-mix,-1.0-(3.0 if ducked else 0.0))
 if not in_battle:
  pulse=0.0
  return
 fallback_time+=delta
 var clock:=fallback_time
 if is_instance_valid(battle_player) and battle_player.playing and not battle_player.stream_paused:
  clock=maxf(0.0,battle_player.get_playback_position()+AudioServer.get_time_since_last_mix()-AudioServer.get_output_latency())
 var beat:=sample(clock)
 phase=beat.x
 pulse=beat.y

func _drive_player(p:AudioStreamPlayer,weight:float,base_db:float) -> void:
 if not is_instance_valid(p) or p.stream==null:return
 if weight<=0.005:
  if p.playing and not p.stream_paused:p.stream_paused=true
  p.volume_db=-60.0
  return
 if not p.playing:p.play()
 elif p.stream_paused:p.stream_paused=false
 # Equal-power crossfade curve for smooth non-abrupt transitions
 var gain:=sin(clampf(weight,0.0,1.0)*PI*0.5)
 p.volume_db=base_db+linear_to_db(maxf(gain,0.001))

func close() -> void:
 active=false
 for p in [battle_player,suspense_player]:
  if is_instance_valid(p):
   p.stop()
   p.queue_free()
