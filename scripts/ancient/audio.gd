extends Node
const WatchRhythm=preload("res://scripts/ancient/night_watch/nw_rhythm.gd")
var watch_rhythm:WatchRhythm
var watch_music_paused:=false
signal cue_played(id: String)

const CUE_TABLE = {
 "thunder_distant_rumble": ["res://audio/sfx/thunder_distant_rumble.wav", -9.5, &"SFX"],
 "thunder_distant_rumble_2": ["res://audio/sfx/thunder_distant_rumble_2.wav", -9.5, &"SFX"],
 "thunder_clap_mid": ["res://audio/sfx/thunder_clap_mid.wav", -7.5, &"SFX"],
 "thunder_clap_mid_2": ["res://audio/sfx/thunder_clap_mid_2.wav", -7.5, &"SFX"],
 "thunder_rolling_storm": ["res://audio/sfx/thunder_rolling_storm.wav", -8.5, &"SFX"],
 "thunder_rolling_storm_2": ["res://audio/sfx/thunder_rolling_storm_2.wav", -8.5, &"SFX"],
 "thunder_crack_close": ["res://audio/sfx/thunder_crack_close.wav", -8.0, &"SFX"],
 "thunder_crack_close_2": ["res://audio/sfx/thunder_crack_close_2.wav", -8.0, &"SFX"],
 "teammate_impact_stinger": ["res://audio/sfx/teammate_impact_stinger.wav", 1.0, &"SFX"],
 "ui_hover": ["res://audio/sfx/ui_hover.wav", -11.0, &"UI"],
 "interact": ["res://audio/sfx/ui_interact.wav", -7.0, &"UI"],
 "ui_pause": ["res://audio/sfx/ui_pause.wav", -8.0, &"UI"],
 "ui_save": ["res://audio/sfx/ui_save.wav", -8.0, &"UI"],
 "gaze": ["res://audio/journey/gaze.wav", -10.0, &"SFX"],
 "footstep_modern": ["res://audio/sfx/footstep_modern.wav", -7.0, &"SFX"],
 "stairs": ["res://audio/sfx/footstep_stairs.wav", -6.0, &"SFX"],
 "suitcase_roll": ["res://audio/sfx/suitcase_roll.wav", -10.0, &"SFX"],
 "maglev_lift": ["res://audio/sfx/maglev_lift.wav", -5.0, &"SFX"],
 "on": ["res://audio/sfx/lantern_on.wav", -5.0, &"SFX"],
 "door": ["res://audio/sfx/door_transition.wav", -5.0, &"SFX"],
 "boat_pole": ["res://audio/sfx/boat_pole.wav", -5.0, &"SFX"],
 "sack_thud": ["res://audio/sfx/sack_thud.wav", -5.0, &"SFX"],
 "rope_strain": ["res://audio/sfx/rope_strain.wav", -5.0, &"SFX"],
 "bamboo_bind": ["res://audio/sfx/bamboo_bind.wav", -4.0, &"SFX"],
 "crisis_clapper": ["res://audio/sfx/crisis_clapper.wav", -4.0, &"SFX"],
 "alarm": ["res://audio/journey/alarm.wav", -3.0, &"SFX"],
 "gate_lift": ["res://audio/sfx/gate_lift.wav", -3.0, &"SFX"],
 "gate_slam": ["res://audio/sfx/gate_slam.wav", -1.5, &"SFX"],
 "boat_crash": ["res://audio/sfx/boat_crash.wav", -4.0, &"SFX"],
 "chisel": ["res://audio/journey/chisel.wav", -4.0, &"SFX"],
 "paper_fire": ["res://audio/sfx/paper_fire.wav", -4.0, &"SFX"],
 "horn": ["res://audio/journey/horn.wav", -3.5, &"SFX"],
 "ferry_dock_bump": ["res://audio/sfx/ferry_dock_bump.wav", -5.0, &"SFX"],
 "ticket_punch": ["res://audio/sfx/ticket_punch.wav", -4.0, &"SFX"],
 "chair_move": ["res://audio/sfx/chair_move.wav", -5.0, &"SFX"],
 "gas_ignite": ["res://audio/sfx/gas_ignite.wav", -5.0, &"SFX"],
 "future_chime": ["res://audio/sfx/future_chime.wav", -6.0, &"SFX"],
 "breaker_switch": ["res://audio/sfx/breaker_switch.wav", -4.0, &"SFX"],
 "electric_spark": ["res://audio/sfx/electric_spark.wav", -5.0, &"SFX"],
 "future_alarm": ["res://audio/sfx/future_alarm.wav", -5.0, &"SFX"],
 "lamp_on": ["res://audio/journey/lamp_on.wav", -2.5, &"SFX"],
 "crowd_applause": ["res://audio/sfx/crowd_applause.wav", -4.5, &"SFX"],
 "pancake_flip": ["res://audio/sfx/pancake_flip.wav", -4.5, &"SFX"],
 "stove_blow": ["res://audio/sfx/stove_blow.wav", -4.5, &"SFX"],
 "bamboo_saw": ["res://audio/sfx/bamboo_saw.wav", -4.5, &"SFX"],
 "fish_cast": ["res://audio/sfx/fish_cast.wav", -4.5, &"SFX"],
 "splash": ["res://audio/journey/splash.wav", -4.5, &"SFX"],
 "shuttle_kick": ["res://audio/sfx/shuttle_kick.wav", -4.5, &"SFX"],
 "hop_tile": ["res://audio/sfx/hop_tile.wav", -4.5, &"SFX"],
 "stone_skip": ["res://audio/sfx/stone_skip.wav", -4.0, &"SFX"],
 "dog_bark": ["res://audio/sfx/dog_bark.wav", -5.0, &"SFX"],
 "chess_tap": ["res://audio/sfx/chess_tap.wav", -4.5, &"SFX"],
 "paper_fold": ["res://audio/sfx/paper_fold.wav", -4.5, &"SFX"],
 "sticker_place": ["res://audio/sfx/sticker_place.wav", -4.5, &"SFX"],
 "rc_boat_gate": ["res://audio/sfx/rc_boat_gate.wav", -5.0, &"SFX"],
 "off": ["res://audio/sfx/lantern_off.wav", -5.0, &"SFX"],
 "chapter_chime": ["res://audio/journey/gaze.wav", -10.0, &"SFX"],
}
@onready var music:AudioStreamPlayer=$Music
@onready var water:AudioStreamPlayer=$River
@onready var effects:AudioStreamPlayer=$Effects
@onready var world_cues:AudioStreamPlayer=$WorldCues
@onready var ui_effects:AudioStreamPlayer=$UIEffects
var last_step=0
var indoors_mode=false
var crisis_mode=false
var quiet_amount:=1.0
var district:AudioStreamPlayer
var old_district:AudioStreamPlayer
var current_bed:=""
var source_audio:Array[AudioStreamPlayer]=[]
var source_ids:Array=[]
const RiverSoundscape=preload("res://scripts/ancient/minigames/river_soundscape.gd")
var _soundscape_key:Dictionary={}
var _source_samples:Array[AudioStreamWAV]=[]
var _record_waveforms:Dictionary={}
var mix_weight:=1.0
var voice_enabled := true
var voice: AudioStreamPlayer
var chapter_chime: AudioStreamPlayer
var voice_pulse: AudioStreamWAV
var voice_next_msec := 0
var current_map_id := "road"
var cue_pool: Array[AudioStreamPlayer] = []
var _cue_cursor := 0
var _cue_times: Dictionary = {}
var _cue_cache: Dictionary = {}
const VARIED_CUES = ["bamboo_saw", "hop_tile", "shuttle_kick", "chess_tap", "paper_fold", "bamboo_bind", "ticket_punch"]
const VOICE_VOLUME_DB := -15.0
const DIALOGUE_CUTOFF_HZ := 2200.0
const PAUSE_CUTOFF_HZ := 1100.0
var music_filter: AudioEffectLowPassFilter
var music_filter_base_hz := 18000.0
var music_filter_base_resonance := 0.55
var music_filter_added := false
var dialogue_focused := false
const CRISIS_TRACK=preload("res://audio/bgm/teammate_suspense_loop.wav")
const CRISIS_RAIN=preload("res://audio/sfx/rain_storm_loop.wav")
var suspense:AudioStreamPlayer
var crisis_rain:AudioStreamPlayer
var suspense_active:=false
var suspense_mix:=0.0
var crisis_rain_mix:=0.0
var scene_music_db:=0.0
const BEDS={"modern":"bridge_traffic","ferry_deck":"ferry_diesel","future":"future_harbor"}
const SOURCES=["frying","river_lap","ferry_diesel","paper"]
const SCENE_MUSIC={
 "road":"ancient_watergate_night_piano",
 "modern":"yongchang_riverbank_ambient",
 "ferry_deck":"ancient_watergate_night_piano",
 "future":"yongchang_riverbank_ambient",
}
const STEPS=["res://audio/sfx/footstep_stone_01.wav","res://audio/sfx/footstep_stone_02.wav","res://audio/sfx/footstep_stone_03.wav","res://audio/sfx/footstep_stone_04.wav"]

func _ready() -> void:
 process_mode=Node.PROCESS_MODE_ALWAYS
 # Keep BGM advancing while Esc pauses the gameplay tree.
 music.process_mode=Node.PROCESS_MODE_ALWAYS
 suspense=AudioStreamPlayer.new()
 suspense.name="JourneySuspense"
 suspense.bus=music.bus
 suspense.volume_db=-80.0
 var loop:=CRISIS_TRACK.duplicate() as AudioStreamWAV
 loop.loop_mode=AudioStreamWAV.LOOP_FORWARD
 suspense.stream=loop
 add_child(suspense)
 crisis_rain=AudioStreamPlayer.new()
 crisis_rain.name="CrisisRain"
 crisis_rain.bus=&"Ambience"
 crisis_rain.process_mode=Node.PROCESS_MODE_PAUSABLE
 crisis_rain.volume_db=-80.0
 crisis_rain.stream=CRISIS_RAIN
 add_child(crisis_rain)
 for player in [water,effects,world_cues,ui_effects]:
  player.process_mode=Node.PROCESS_MODE_PAUSABLE
 ui_effects.process_mode=Node.PROCESS_MODE_ALWAYS
 cue_pool.append(world_cues)
 for index in range(3):
  var player:=AudioStreamPlayer.new()
  player.name="WorldCue%d"%(index+1)
  player.process_mode=Node.PROCESS_MODE_PAUSABLE
  add_child(player)
  cue_pool.append(player)
 for entry in CUE_TABLE.values():
  var path:String=entry[0]
  if not _cue_cache.has(path):_cue_cache[path]=load(path)
 _prepare_music_filter()
 district=new_ambience_player()
 old_district=new_ambience_player()
 voice=AudioStreamPlayer.new()
 voice.name="VoiceBlips"
 voice.bus=&"SFX"
 voice.process_mode=Node.PROCESS_MODE_PAUSABLE
 voice.volume_db=VOICE_VOLUME_DB
 voice_pulse=soft_pulse(255.0,0.052)
 voice.stream=voice_pulse
 add_child(voice)
 chapter_chime=AudioStreamPlayer.new()
 chapter_chime.name="ChapterChime"
 chapter_chime.process_mode=Node.PROCESS_MODE_PAUSABLE
 chapter_chime.bus=&"SFX"
 chapter_chime.volume_db=-10.0
 chapter_chime.stream=_cue_cache[CUE_TABLE.chapter_chime[0]]
 add_child(chapter_chime)

func _prepare_music_filter() -> void:
 var bus:=AudioServer.get_bus_index(&"Music")
 if bus<0:return
 for index in range(AudioServer.get_bus_effect_count(bus)):
  var effect:=AudioServer.get_bus_effect(bus,index)
  if effect is AudioEffectLowPassFilter:
   music_filter=effect
   break
 if music_filter==null:
  music_filter=AudioEffectLowPassFilter.new()
  AudioServer.add_bus_effect(bus,music_filter)
  music_filter_added=true
 music_filter_base_hz=music_filter.cutoff_hz
 music_filter_base_resonance=music_filter.resonance
 # Keep the darker sound soft rather than adding a resonant whistle.
 music_filter.resonance=0.55

func _process(delta:float) -> void:
 if is_instance_valid(music) and music.stream!=null and not music.playing and not music.stream_paused and watch_rhythm==null:
  music.play()
 if music_filter==null:return
 var target:=music_filter_base_hz
 if get_tree().paused:target=PAUSE_CUTOFF_HZ
 elif dialogue_focused:target=DIALOGUE_CUTOFF_HZ
 # Interpolate in pitch space for an even, gentle closing/opening of the filter.
 music_filter.cutoff_hz=exp(lerpf(log(music_filter.cutoff_hz),log(target),1.0-exp(-delta*8.0)))

func soft_pulse(hz:float,seconds:float) -> AudioStreamWAV:
 var sample_rate:=22050
 var frames:=int(seconds*sample_rate)
 var data:=PackedByteArray()
 data.resize(frames*2)
 for i in range(frames):
  var t:=float(i)/sample_rate
  var phase:=TAU*hz*t
  var envelope:=pow(sin(PI*float(i)/frames),2.0)*exp(-t*2.8)
  var value:float=(sin(phase)+0.14*sin(phase*2.0)+0.035*sin(phase*3.0))*envelope*0.48
  data.encode_s16(i*2,int(value*32767.0))
 var stream:=AudioStreamWAV.new()
 stream.format=AudioStreamWAV.FORMAT_16_BITS
 stream.mix_rate=sample_rate
 stream.data=data
 return stream

func voice_pitch(who:String) -> float:
 for name in ["陈伯","老周头","郑伯"]:
  if who.contains(name):return 0.78
 for name in ["阿囡","小舟","小满"]:
  if who.contains(name):return 1.28
 for name in ["阿秀","周阿婆","周舟"]:
  if who.contains(name):return 1.10
 return 0.94

func blip(who:String) -> void:
 if not voice_enabled or who.is_empty() or Time.get_ticks_msec()<voice_next_msec:return
 voice_next_msec=Time.get_ticks_msec()+65
 voice.pitch_scale=voice_pitch(who)*randf_range(0.985,1.015)
 voice.play()

func chapter_note(pitch:float=1.0) -> void:
 chapter_chime.pitch_scale=pitch
 chapter_chime.play()

func new_ambience_player() -> AudioStreamPlayer:
 var instance:=AudioStreamPlayer.new()
 instance.process_mode=Node.PROCESS_MODE_PAUSABLE
 instance.bus=&"Ambience"
 add_child(instance)
 return instance

func loop_stream(name:String) -> AudioStreamWAV:
 var sound:=load("res://audio/journey/"+name+".wav").duplicate() as AudioStreamWAV
 sound.loop_mode=AudioStreamWAV.LOOP_FORWARD
 sound.loop_begin=0
 sound.loop_end=int(sound.get_length()*sound.mix_rate)
 return sound

func capture_offset(source:int) -> float:
 if source_ids==[source] and not source_audio.is_empty():
  var playback:=source_audio[0].get_playback_position()
  return clampf(playback-2.0,0.0,7.0)
 return 0.0

func recording_stream(clip:Dictionary) -> AudioStreamWAV:
 var source:=loop_stream(SOURCES[int(clip.source)])
 if source.format!=AudioStreamWAV.FORMAT_16_BITS or source.stereo:return source
 var start:=roundi(clampf(float(clip.offset),0.0,7.0)*source.mix_rate)*2
 var bytes:=source.data.slice(start,start+source.mix_rate*4)
 source.data=bytes
 source.loop_end=bytes.size()/2
 return source

func set_scene(map_id:String) -> void:
 current_map_id=map_id
 quiet_amount=1.0
 play_collected([])
 var bed:String=BEDS.get(map_id,"")
 if bed!=current_bed:
  var previous:=old_district
  old_district=district
  district=previous
  district.stop()
  district.pitch_scale=1.0
  if bed!="":
   district.stream=loop_stream(bed)
   district.volume_db=-60.0
   district.play()
  mix_weight=0.0
  current_bed=bed
 var uri:String="res://audio/bgm/"+str(SCENE_MUSIC.get(map_id,"ancient_watergate_night_guqin"))+".wav"
 var track:=load(uri) as AudioStream
 if music.stream!=track:
  music.stream=track
  music.play()
  if watch_rhythm!=null:music.stream_paused=true

func play_collected(ids:Array) -> void:
 if ids==source_ids and _soundscape_key.is_empty():return
 _soundscape_key={}
 for old in source_audio:
  old.stop()
  old.queue_free()
 source_audio.clear()
 source_ids=ids.duplicate()
 for id in ids:
  var index=id.get("source",-1) if id is Dictionary else id
  if not (index is int or index is float) or index<0 or index>=SOURCES.size():continue
  var layer:=new_ambience_player()
  layer.stream=recording_stream(id) if id is Dictionary else loop_stream(SOURCES[int(index)])
  layer.volume_db=-13.0
  layer.play()
  source_audio.append(layer)

func _load_record_samples() -> void:
 if not _source_samples.is_empty():return
 for name in SOURCES:
  _source_samples.append(loop_stream(name))

func record_wave(index:int) -> PackedFloat32Array:
 if _record_waveforms.has(index):return _record_waveforms[index]
 _load_record_samples()
 var data:=_source_samples[index].data
 var wave:=PackedFloat32Array()
 for i in range(112):
  var sample_index:=i*780
  var magnitude:=0.0
  for j in range(24):
   magnitude+=absf(data.decode_s16((sample_index+j*16)*2))
  wave.append(clampf(magnitude/24.0/7600.0,0.015,0.70))
 _record_waveforms[index]=wave
 return wave

func play_soundscape(trace:Dictionary) -> void:
 if trace==_soundscape_key:return
 play_collected([])
 _load_record_samples()
 _soundscape_key=trace.duplicate(true)
 var layer:=new_ambience_player()
 layer.stream=RiverSoundscape.render(trace,_source_samples,loop_stream("bridge_traffic"))
 layer.volume_db=-13.0
 layer.play()
 source_audio.append(layer)

func footstep(kind:StringName) -> void:
 if Time.get_ticks_msec()-last_step<65:return
 last_step=Time.get_ticks_msec()
 var modern:=current_map_id in ["modern","ferry_deck","future"] and kind!=&"brake"
 var path:String=CUE_TABLE.footstep_modern[0] if modern else ("res://audio/sfx/footstep_brake.wav" if kind==&"brake" else str(STEPS.pick_random()))
 effects.stream=load(path)
 effects.volume_db=-7.0 if modern else -6.0
 effects.pitch_scale=randf_range(0.93,1.07) if modern else 1.0
 effects.play()

func cue(id:String,pitch_jitter:float=0.0,cooldown_ms:int=0,pitch:float=1.0,volume_trim:float=0.0) -> void:
 if not CUE_TABLE.has(id):
  push_warning("Unknown audio cue: "+id)
  return
 var now:=Time.get_ticks_msec()
 if id=="ui_hover":cooldown_ms=maxi(cooldown_ms,70)
 if now-int(_cue_times.get(id,-1000000))<cooldown_ms:return
 _cue_times[id]=now
 var entry:Array=CUE_TABLE[id]
 var target:AudioStreamPlayer=ui_effects
 if entry[2]!=&"UI":
  target=cue_pool[_cue_cursor]
  for offset in range(cue_pool.size()):
   var index:=(_cue_cursor+offset)%cue_pool.size()
   if not cue_pool[index].playing:
    target=cue_pool[index]
    _cue_cursor=index
    break
  _cue_cursor=(_cue_cursor+1)%cue_pool.size()
 if pitch_jitter==0.0 and id in VARIED_CUES:pitch_jitter=0.04
 target.stream=_cue_cache[entry[0]]
 target.bus=entry[2]
 target.volume_db=float(entry[1])+volume_trim
 target.pitch_scale=pitch*randf_range(1.0-pitch_jitter,1.0+pitch_jitter)
 target.play()
 cue_played.emit(id)

func set_indoors(indoors:bool) -> void:
 indoors_mode=indoors

func set_crisis(active:bool) -> void:
 crisis_mode=active

func set_journey_suspense(active:bool,resolved:=false) -> void:
 if active==suspense_active:return
 suspense_active=active
 if active and not suspense.playing:suspense.play()
 if not active and resolved:cue("teammate_impact_stinger",0,500,1.0,-4.0)

func duck(focused:bool,delta:float) -> void:
 dialogue_focused=focused
 var music_target=3.0 if crisis_mode else 2.0
 suspense_mix=move_toward(suspense_mix,float(suspense_active),delta/0.85)
 var fade:=smoothstep(0.0,1.0,suspense_mix)
 scene_music_db=lerpf(scene_music_db,music_target,1-exp(-delta*3.5))
 music.volume_db=scene_music_db+linear_to_db(maxf(0.0001,1.0-fade))
 suspense.volume_db=-1.5+linear_to_db(maxf(0.0001,fade))
 if not suspense_active and suspense_mix==0 and suspense.playing:suspense.stop()
 var rain_wanted:=crisis_mode and watch_rhythm==null
 crisis_rain_mix=move_toward(crisis_rain_mix,float(rain_wanted),delta/1.1)
 if rain_wanted and not crisis_rain.playing:crisis_rain.play()
 var rain_base:=-22.0 if indoors_mode else (-17.5 if focused else -15.0)
 crisis_rain.volume_db=rain_base+linear_to_db(maxf(0.0001,crisis_rain_mix))
 if not rain_wanted and crisis_rain_mix<=0.001 and crisis_rain.playing:crisis_rain.stop()
 var water_target=(-26.0 if watch_rhythm!=null else (-14.0 if indoors_mode else (-4.0 if focused else 0.0)))
 water.volume_db=lerpf(water.volume_db,water_target,1-exp(-delta*3.0))
 mix_weight=move_toward(mix_weight,1.0,delta/1.3)
 district.volume_db=-5.0+linear_to_db(maxf(0.001,quiet_amount*mix_weight))-(3.0 if focused else 0.0)
 old_district.volume_db=-5.0+linear_to_db(maxf(0.001,1.0-mix_weight))
 if mix_weight>=1.0 and old_district.playing:old_district.stop()

func set_streams_paused(paused:bool) -> void:
 for audio_player in [music,suspense,crisis_rain,water,effects,ui_effects,district,old_district,voice,chapter_chime]+source_audio+cue_pool:
  audio_player.stream_paused=paused

func _exit_tree() -> void:
 end_watch_rhythm()
 if music_filter!=null:
  music_filter.cutoff_hz=music_filter_base_hz
  music_filter.resonance=music_filter_base_resonance
  if music_filter_added:
   var bus:=AudioServer.get_bus_index(&"Music")
   if bus>=0:
    for index in range(AudioServer.get_bus_effect_count(bus)):
     if AudioServer.get_bus_effect(bus,index)==music_filter:
      AudioServer.remove_bus_effect(bus,index)
      break
 for player in [music,suspense,crisis_rain,water,effects,ui_effects,district,old_district,voice,chapter_chime]+source_audio+cue_pool:
  if is_instance_valid(player):player.stop();player.stream=null
 _cue_cache.clear()
 _cue_times.clear()

func begin_watch_rhythm() -> void:
 if watch_rhythm!=null:return
 watch_music_paused=music.stream_paused
 music.stream_paused=true
 watch_rhythm=WatchRhythm.new(self)

func tick_watch_rhythm(delta:float,active:bool,watch:int,ducked:bool=false) -> Vector2:
 if watch_rhythm==null:begin_watch_rhythm()
 if is_instance_valid(music) and not music.stream_paused:music.stream_paused=true
 watch_rhythm.tick(delta,active,watch,ducked)
 return Vector2(watch_rhythm.phase,watch_rhythm.pulse)

func end_watch_rhythm() -> void:
 if watch_rhythm==null:return
 watch_rhythm.close()
 watch_rhythm=null
 if is_instance_valid(music):music.stream_paused=watch_music_paused
