extends RefCounted
# User preferences are separate from story checkpoints.
const BUS_BASE={"Master":0.0,"Music":0.0,"Ambience":-14.0,"SFX":-4.5,"UI":-3.5}
var path="user://player_settings.cfg"
var volumes:Dictionary={"Master":1.0,"Music":1.0,"Ambience":1.0,"SFX":1.0,"UI":1.0}
var fullscreen=false

func read() -> void:
 var config=ConfigFile.new()
 if config.load(path)!=OK:return
 for bus in volumes:
  var value=config.get_value("audio",bus,1.0)
  if (value is float or value is int) and is_finite(float(value)):volumes[bus]=clampf(float(value),0,1)
 var mode=config.get_value("display","fullscreen",false)
 if mode is bool:fullscreen=mode

func apply() -> void:
 for bus in volumes:apply_bus(bus)
 if DisplayServer.get_name()!="headless":
  DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)

func apply_bus(bus:String) -> void:
 var index=AudioServer.get_bus_index(bus)
 if index<0 and bus=="UI":
  AudioServer.add_bus();index=AudioServer.bus_count-1;AudioServer.set_bus_name(index,bus)
 if index<0:return
 var level=float(volumes[bus])
 AudioServer.set_bus_mute(index,level<=0.0001)
 AudioServer.set_bus_volume_db(index,float(BUS_BASE[bus])+linear_to_db(maxf(level,0.0001)))

func write() -> Error:
 var config=ConfigFile.new()
 for bus in volumes:config.set_value("audio",bus,volumes[bus])
 config.set_value("display","fullscreen",fullscreen)
 return config.save(path)
