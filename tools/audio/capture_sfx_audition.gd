extends SceneTree
# Render with --write-movie <file.avi> --fixed-fps 30, then extract PCM with ffmpeg.
# Uses the real Godot buses, limiter, cue registry and playback pool.

var sound
var peak_db := -100.0
var timeline: Array = []
var clock_seconds := 0.0
var label: Label

func _initialize() -> void:
 root.size=Vector2i(320,160)
 call_deferred("run")

func _process(_delta:float) -> bool:
 var master:=AudioServer.get_bus_index(&"Master")
 peak_db=maxf(peak_db,AudioServer.get_bus_peak_volume_left_db(master,0))
 peak_db=maxf(peak_db,AudioServer.get_bus_peak_volume_right_db(master,0))
 return false

func play(id:String,seconds:float) -> void:
 label.text=id
 timeline.append({"cue":id,"start_seconds":float(Engine.get_process_frames())/30.0,"duration_seconds":seconds})
 sound.cue(id)
 await create_timer(seconds).timeout
 clock_seconds+=seconds

func run() -> void:
 root.size=Vector2i(320,160)
 var chapter=load("res://scenes/ancient/chapter.tscn").instantiate()
 sound=chapter.get_node("Audio")
 chapter.remove_child(sound)
 chapter.free()
 root.add_child(sound)
 sound.music.stop()
 sound.water.stop()
 label=Label.new()
 label.position=Vector2(12,55)
 label.add_theme_font_size_override("font_size",18)
 root.add_child(label)
 var mapping:Array=JSON.parse_string(FileAccess.get_file_as_string("res://tools/audio/sfx_pack.json"))
 var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://audio/sfx/pack_manifest.json"))
 var lengths:Dictionary={}
 for item in manifest.files:lengths[item.cue]=item.duration_seconds
 await create_timer(0.25).timeout
 clock_seconds=0.25
 for item in mapping:
  await play(item.cue,float(lengths[item.cue])+0.2)
 label.text="4-channel overlap"
 timeline.append({"cue":"4-channel overlap","start_seconds":clock_seconds})
 for id in ["gate_lift","alarm","gate_slam","crowd_applause"]:sound.cue(id)
 await create_timer(4.0).timeout
 clock_seconds+=4.0
 # End with the preserved voice and music filter, including a real paused tree.
 sound.set_scene("road")
 label.text="Music: clear"
 timeline.append({"cue":"music_clear","start_seconds":clock_seconds})
 await create_timer(2.0).timeout
 clock_seconds+=2.0
 sound.duck(true,0.01)
 label.text="Music: dialogue + voice"
 timeline.append({"cue":"music_dialogue_voice","start_seconds":clock_seconds})
 for i in range(15):
  sound.blip("阿秀")
  await create_timer(0.13).timeout
 clock_seconds+=1.95
 label.text="Music: Esc pause"
 timeline.append({"cue":"music_pause","start_seconds":clock_seconds})
 paused=true
 await create_timer(2.0,true).timeout
 paused=false
 clock_seconds+=2.0
 sound.duck(false,0.01)
 label.text="Music: restored"
 timeline.append({"cue":"music_restored","start_seconds":clock_seconds})
 await create_timer(2.0).timeout
 var file:=FileAccess.open("res://.runtime/sfx_audition_timeline.json",FileAccess.WRITE)
 file.store_string(JSON.stringify(timeline,"  "))
 file.close()
 sound.queue_free()
 await process_frame
 await create_timer(0.5).timeout
 print("SFX_AUDITION_RESULT cues=%d peak_db=%.2f"%[mapping.size(),peak_db])
 quit()
