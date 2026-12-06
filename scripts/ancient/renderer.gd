extends Node
# Renderer plumbing, cinematic camera choreography, crisis mood & ambient particles.
const ActorShader=preload("res://shaders/cinematic/actor_normal.gdshader")
const Street=preload("res://scripts/cinematic/opening_street.gd")
const Props=preload("res://scripts/cinematic/street_props_atlas.gd")
const HourSky=preload("res://shaders/cinematic/river_hour_sky.gdshader")
const NIGHT_CARDS=["NightSky","HighCloud","MiddleCloud","LowCloud"]
const PROFILES={
 "road":[Color("92a8bc"),Color("c29b79"),Color("395773"),0.40,0.46,0.44,1.48,36.2],
 "ancient":[Color("9ab8d6"),Color("38566e"),Color("122238"),0.18,0.78,0.82,1.82,35.8],
 "workshop":[Color("a9b5cb"),Color.BLACK,Color.BLACK,0.36,0.0,0.0,2.08,33.6],
 "alley":[Color("94acc2"),Color("36546c"),Color("162432"),0.20,0.34,0.28,1.96,34.6],
 "dock":[Color("96aec4"),Color("445870"),Color("18283c"),0.22,0.55,0.56,1.49,35.5],
 "modern":[Color("d8b294"),Color("c8825a"),Color("263e5c"),0.26,0.42,0.46,1.92,38.4],
 "ferry_deck":[Color("96aec8"),Color("52647c"),Color("1a2e4a"),0.30,0.48,0.0,1.68,38.0],
 "future":[Color("a4c8de"),Color("466278"),Color("162c46"),0.21,0.44,0.32,2.20,42.4],
}
var viewport:SubViewport
var mirror:SubViewport
var camera:Camera3D
var mirror_camera:Camera3D
var rig:Node3D
var level:Node3D
var sprite:Sprite3D
var shadow:MeshInstance3D
var lamp:MeshInstance3D
var _lamp_halo:ShaderMaterial
var _lamp_fade:=0.0
var _speaker_light:OmniLight3D
var _speaker:Node3D
var _memory_river:ShaderMaterial
var _echo_remaining:=0.0
var _echo_duration:=1.0
var _echo_strength:=0.0
var _gaze_echo:=0.0
var _gaze_echo_active:=false
var _cinema_progress:=0.0
var player
var t=0.0
var materials:Array=[]
var lamps:Array=[]
var camera_x=4.0
var riverfront:Node3D
var camera_y=1.82
var shot_x=-1.0
var shot_height:=INF
var shot_dolly:=0.0
var shot_pitch:=0.0
var camera_pitch:=0.0
var camera_dolly:=0.0
var road_opening_weight:=0.0
var crisis_sources:Array[Marker3D]=[]
var crisis_source:Marker3D
var exterior_ground:ShaderMaterial
var interior_ground:ShaderMaterial
var base_fov=20.5
var target_fov_offset=0.0
var shake_strength=0.0
var crisis_target=0.0
var crisis_weight=0.0
var dust_particles:GPUParticles3D
var fg_dust_particles:GPUParticles3D
var era_accent_particles:GPUParticles3D
var era_accent_surface:StandardMaterial3D
var rain_particles:GPUParticles3D
var footstep_particles:GPUParticles3D
var footstep_surface:StandardMaterial3D
var ember_particles:GPUParticles3D
var ember_surface:StandardMaterial3D
var crisis_light:OmniLight3D
var profile_sky:MeshInstance3D
var sky_surface:ShaderMaterial
var film_mat:ShaderMaterial
var phase:=""
var map_fov:=20.5
var standing_y:=1.82
var lower_bank:Material
var district_bank:StandardMaterial3D
var vessel_offset:=Vector3.ZERO
var vessel_roll:=0.0
var vessel_shade:=0.0
var _traveler_norm_sheet:Texture2D
var _traveler_norm_atlas:AtlasTexture
var _bokeh_tex:ImageTexture
var lamp_base_energies:Dictionary={}
var cinema_focus_target:=0.0
var cinema_focus:=0.0
var base_dof_amount:=0.14
var lookahead_x:=1.4
var _prev_px:=0.0
var _move_smooth:=0.0

func _exit_tree() -> void:
 _traveler_norm_atlas=null
 _traveler_norm_sheet=null
 _bokeh_tex=null
 lamp_base_energies.clear()
func setup(view:SubViewport,reflection:SubViewport,actor,display:TextureRect) -> void:
 viewport=view;mirror=reflection;player=actor;display.texture=viewport.get_texture()
 film_mat=display.material as ShaderMaterial
 rig=load("res://scenes/ancient/prefabs/environment.tscn").instantiate();viewport.add_child(rig)
 camera=rig.get_node("CinematicCamera")
 camera.environment=camera.environment.duplicate()
 camera.attributes=camera.attributes.duplicate()
 base_fov=camera.fov
 var floor_mesh:MeshInstance3D=rig.get_node("Ground/WalkablePlane")
 floor_mesh.mesh=floor_mesh.mesh.duplicate()
 exterior_ground=floor_mesh.material_override
 interior_ground=exterior_ground.duplicate()
 interior_ground.set_shader_parameter("puddle_reflect",0.0)
 interior_ground.set_shader_parameter("wetness",0.12)
 interior_ground.set_shader_parameter("stone",Color("756658"))
 interior_ground.set_shader_parameter("seam",Color("332a24"))
 interior_ground.set_shader_parameter("moss",Color("4b4435"))
 interior_ground.set_shader_parameter("slab_size",Vector2(3.7,0.34))
 interior_ground.set_shader_parameter("laid_finish",1.0)
 mirror.world_3d=viewport.find_world_3d()
 mirror_camera=Camera3D.new();mirror_camera.fov=camera.fov;mirror_camera.cull_mask=1
 mirror_camera.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
 mirror.add_child(mirror_camera)
 var atmosphere:WorldEnvironment=rig.get_node("Atmosphere")
 atmosphere.environment=atmosphere.environment.duplicate()
 var reflection_env=atmosphere.environment.duplicate();reflection_env.tonemap_mode=Environment.TONE_MAPPER_LINEAR;reflection_env.tonemap_exposure=1;reflection_env.ssao_enabled=false
 mirror_camera.environment=reflection_env
 reflection_env.background_mode=Environment.BG_COLOR;reflection_env.background_color=Color("1e303a")
 for n in NIGHT_CARDS:
  rig.get_node(n).layers=8
  rig.get_node(n).hide()
 profile_sky=rig.get_node("NightSky").duplicate()
 profile_sky.name="RiverHourSky"
 profile_sky.mesh=profile_sky.mesh.duplicate()
 profile_sky.mesh.size.x=216.0
 sky_surface=ShaderMaterial.new()
 sky_surface.shader=HourSky
 profile_sky.material_override=sky_surface
 rig.add_child(profile_sky)
 lower_bank=rig.get_node("Ground/QuayStone_000").material_override
 district_bank=lower_bank.duplicate()
 district_bank.roughness=0.95
 sprite=Sprite3D.new();sprite.centered=false;sprite.shaded=true;sprite.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD;sprite.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST;sprite.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
 var actor_material=ShaderMaterial.new();actor_material.shader=ActorShader;sprite.material_override=actor_material;rig.add_child(sprite)
 var tnorm_path:="res:"+"//art/characters/traveler_proxy_motion_normal.png"
 if ResourceLoader.exists(tnorm_path):
  _traveler_norm_sheet=load(tnorm_path)
  _traveler_norm_atlas=AtlasTexture.new()
  _traveler_norm_atlas.atlas=_traveler_norm_sheet
  _traveler_norm_atlas.filter_clip=true
 shadow=MeshInstance3D.new();var mesh=QuadMesh.new();mesh.size=Vector2(0.86,0.4);shadow.mesh=mesh;shadow.material_override=Props.contact_shadow_material();shadow.rotation_degrees.x=-90;shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;rig.add_child(shadow)
 var helper=Street.new();rig.add_child(helper);lamp=helper.lantern("CarriedLantern",Vector3.ZERO,0.43)
 _lamp_halo=lamp.get_node("Halo").material_override
 _memory_river=rig.get_node("River").material_override
 _speaker_light=OmniLight3D.new()
 _speaker_light.light_color=Color("fff0d6")
 _speaker_light.omni_range=2.75
 _speaker_light.omni_attenuation=1.8
 _speaker_light.light_volumetric_fog_energy=0.0
 _speaker_light.light_energy=0.0
 _speaker_light.hide()
 rig.add_child(_speaker_light)
 _build_atmosphere_fx()
 collect(rig)

func _make_bokeh_tex() -> ImageTexture:
 var sz:=32
 var img:=Image.create(sz,sz,false,Image.FORMAT_RGBA8)
 var half:=float(sz-1)*0.5
 for y in range(sz):
  for x in range(sz):
   var dx:=(float(x)-half)/half
   var dy:=(float(y)-half)/half
   var d2:=dx*dx+dy*dy
   var a:=clampf(exp(-d2*3.8)-0.025,0.0,1.0)
   img.set_pixel(x,y,Color(1.0,1.0,1.0,a))
 return ImageTexture.create_from_image(img)

func _build_atmosphere_fx() -> void:
 _bokeh_tex=_make_bokeh_tex()
 # Subtle floating night-mist soft bokeh dust motes
 dust_particles=GPUParticles3D.new();dust_particles.name="NightMistMotes";dust_particles.amount=72;dust_particles.lifetime=5.8;dust_particles.layers=2
 var dmat=ParticleProcessMaterial.new();dmat.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX;dmat.emission_box_extents=Vector3(11.5,3.2,2.5)
 dmat.gravity=Vector3(-0.08,0.04,0.0);dmat.initial_velocity_min=0.05;dmat.initial_velocity_max=0.18;dmat.scale_min=0.7;dmat.scale_max=1.5
 dmat.color=Color(0.92,0.86,0.74,0.34)
 dust_particles.process_material=dmat
 var dquad=QuadMesh.new();dquad.size=Vector2(0.095,0.095)
 var dsurf=StandardMaterial3D.new();dsurf.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;dsurf.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;dsurf.blend_mode=BaseMaterial3D.BLEND_MODE_ADD;dsurf.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED;dsurf.vertex_color_use_as_albedo=true;dsurf.albedo_texture=_bokeh_tex;dsurf.albedo_color=Color(1.0,0.92,0.78,0.44)
 dquad.material=dsurf;dust_particles.draw_pass_1=dquad;dust_particles.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 rig.add_child(dust_particles)

 # Foreground bokeh atmosphere orbs (z=+5.2m, caught by Near DoF for true cinema depth!)
 fg_dust_particles=GPUParticles3D.new();fg_dust_particles.name="FgBokehMotes";fg_dust_particles.amount=26;fg_dust_particles.lifetime=6.4;fg_dust_particles.layers=2
 var fgmat=ParticleProcessMaterial.new();fgmat.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX;fgmat.emission_box_extents=Vector3(9.5,2.6,1.2)
 fgmat.gravity=Vector3(-0.14,0.03,0.0);fgmat.initial_velocity_min=0.04;fgmat.initial_velocity_max=0.14;fgmat.scale_min=1.0;fgmat.scale_max=2.1
 fgmat.color=Color(1.0,0.88,0.66,0.28)
 fg_dust_particles.process_material=fgmat
 var fgquad=QuadMesh.new();fgquad.size=Vector2(0.16,0.16)
 var fgsurf=StandardMaterial3D.new();fgsurf.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;fgsurf.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;fgsurf.blend_mode=BaseMaterial3D.BLEND_MODE_ADD;fgsurf.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED;fgsurf.vertex_color_use_as_albedo=true;fgsurf.albedo_texture=_bokeh_tex;fgsurf.albedo_color=Color(1.0,0.90,0.72,0.36)
 fgquad.material=fgsurf;fg_dust_particles.draw_pass_1=fgquad;fg_dust_particles.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 rig.add_child(fg_dust_particles)

 # Era signature glowing motes (Ancient golden fireflies / Future cyan data motes)
 era_accent_particles=GPUParticles3D.new();era_accent_particles.name="EraAccentMotes";era_accent_particles.amount=28;era_accent_particles.lifetime=4.8;era_accent_particles.layers=2
 var am=ParticleProcessMaterial.new();am.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX;am.emission_box_extents=Vector3(10.5,2.2,2.2)
 am.gravity=Vector3(0.0,0.08,0.0);am.initial_velocity_min=0.06;am.initial_velocity_max=0.22;am.scale_min=0.8;am.scale_max=1.7
 am.color=Color(1.0,0.82,0.40,0.68)
 era_accent_particles.process_material=am
 var aquad=QuadMesh.new();aquad.size=Vector2(0.13,0.13)
 era_accent_surface=StandardMaterial3D.new();era_accent_surface.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;era_accent_surface.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;era_accent_surface.blend_mode=BaseMaterial3D.BLEND_MODE_ADD;era_accent_surface.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED;era_accent_surface.vertex_color_use_as_albedo=true;era_accent_surface.albedo_texture=_bokeh_tex;era_accent_surface.albedo_color=Color(1.0,0.80,0.36,0.72)
 aquad.material=era_accent_surface;era_accent_particles.draw_pass_1=aquad;era_accent_particles.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 rig.add_child(era_accent_particles)

 # Modern riverfront evening light drizzle streaks (active only in modern & ferry_deck)
 rain_particles=GPUParticles3D.new();rain_particles.name="ModernDrizzle";rain_particles.amount=140;rain_particles.lifetime=1.15;rain_particles.emitting=false;rain_particles.layers=2
 var rmat=ParticleProcessMaterial.new();rmat.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX;rmat.emission_box_extents=Vector3(12.0,1.2,4.5)
 rmat.gravity=Vector3(-1.35,-8.8,0.0);rmat.initial_velocity_min=0.4;rmat.initial_velocity_max=0.9
 rmat.color=Color(0.76,0.84,0.92,0.22)
 rain_particles.process_material=rmat
 var rquad=QuadMesh.new();rquad.size=Vector2(0.016,0.38)
 var rsurf=StandardMaterial3D.new();rsurf.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;rsurf.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;rsurf.vertex_color_use_as_albedo=true;rsurf.cull_mode=BaseMaterial3D.CULL_DISABLED;rsurf.albedo_color=Color(0.82,0.88,0.95,0.28)
 rquad.material=rsurf;rain_particles.draw_pass_1=rquad;rain_particles.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 rig.add_child(rain_particles)

 # Tactile footstep splash/dust micro-puffs
 footstep_particles=GPUParticles3D.new();footstep_particles.name="FootstepJuice";footstep_particles.amount=16;footstep_particles.lifetime=0.42;footstep_particles.one_shot=true;footstep_particles.explosiveness=0.88;footstep_particles.emitting=false;footstep_particles.layers=2
 var fmat=ParticleProcessMaterial.new();fmat.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX;fmat.emission_box_extents=Vector3(0.14,0.03,0.08)
 fmat.direction=Vector3(0.0,1.0,0.0);fmat.spread=58.0;fmat.gravity=Vector3(0.0,-2.6,0.0);fmat.initial_velocity_min=0.45;fmat.initial_velocity_max=1.1;fmat.scale_min=0.5;fmat.scale_max=1.1
 fmat.color=Color(0.86,0.90,0.94,0.45)
 footstep_particles.process_material=fmat
 var fpquad=QuadMesh.new();fpquad.size=Vector2(0.075,0.075)
 footstep_surface=StandardMaterial3D.new();footstep_surface.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;footstep_surface.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;footstep_surface.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED;footstep_surface.vertex_color_use_as_albedo=true;footstep_surface.albedo_texture=_bokeh_tex;footstep_surface.albedo_color=Color(0.90,0.92,0.94,0.52)
 fpquad.material=footstep_surface;footstep_particles.draw_pass_1=fpquad;footstep_particles.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 rig.add_child(footstep_particles)

 # Crisis-night rising embers (only active during watergate alarm night)
 ember_particles=GPUParticles3D.new();ember_particles.name="CrisisEmbers";ember_particles.amount=16;ember_particles.lifetime=3.8;ember_particles.emitting=false;ember_particles.layers=2
 var emat=ParticleProcessMaterial.new();emat.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX;emat.emission_box_extents=Vector3(0.28,0.16,0.2)
 emat.gravity=Vector3(-0.35,0.42,0.0);emat.initial_velocity_min=0.2;emat.initial_velocity_max=0.65;emat.scale_min=0.7;emat.scale_max=1.6
 emat.color=Color(1.0,0.56,0.29,0.64)
 ember_particles.process_material=emat
 var equad=QuadMesh.new();equad.size=Vector2(0.075,0.075)
 ember_surface=StandardMaterial3D.new();ember_surface.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;ember_surface.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;ember_surface.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED;ember_surface.vertex_color_use_as_albedo=true;ember_surface.albedo_color=Color(1.0,0.55,0.22,0.9)
 equad.material=ember_surface;ember_particles.draw_pass_1=equad;ember_particles.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 rig.add_child(ember_particles)

 # Distant warm crimson fire-pulse light for crisis night
 crisis_light=OmniLight3D.new();crisis_light.name="CrisisGlow";crisis_light.light_color=Color("d94e28");crisis_light.light_energy=0.0;crisis_light.omni_range=7.5;crisis_light.shadow_enabled=false;crisis_light.light_volumetric_fog_energy=0.8
 rig.add_child(crisis_light)

func add_shake(amount:float) -> void:
 shake_strength=maxf(shake_strength,amount)

func frame_scene(focus_x:float,fov_offset:float,height:=INF,dolly:=0.0,pitch:=0.0) -> void:
 shot_x=focus_x
 target_fov_offset=fov_offset
 shot_height=height
 shot_dolly=dolly
 shot_pitch=pitch

func set_reflection_enabled(active:bool) -> void:
 mirror.render_target_update_mode=SubViewport.UPDATE_ALWAYS if active and not level.interior and level.map_id!="alley" else SubViewport.UPDATE_DISABLED

func set_crisis_mood(active:bool) -> void:
 crisis_target=1.0 if active else 0.0

func set_cinematic_focus(active:bool) -> void:
 cinema_focus_target=1.0 if active else 0.0

func focus_speaker(actor:Node3D) -> void:
 _speaker=actor

func set_gaze_echo(active:bool) -> void:
 _gaze_echo_active=active

func pulse_memory_echo(strength:float,duration:float) -> void:
 _echo_strength=strength
 _echo_duration=duration
 _echo_remaining=duration

func update_cinematic_light(delta:float) -> void:
 _cinema_progress=move_toward(_cinema_progress,cinema_focus_target,delta/0.36)
 cinema_focus=smoothstep(0.0,1.0,_cinema_progress)

 var has_speaker:=is_instance_valid(_speaker)
 var response:=1.0-exp(-delta*14.0)
 if has_speaker:
  var destination:=_speaker.global_position+Vector3(0.0,1.60,0.95)
  if not _speaker_light.visible:_speaker_light.position=destination
  _speaker_light.position=_speaker_light.position.lerp(destination,response)
 _speaker_light.light_energy=lerpf(_speaker_light.light_energy,0.34 if has_speaker else 0.0,response)
 _speaker_light.visible=_speaker_light.light_energy>0.01

 _echo_remaining=maxf(_echo_remaining-delta,0.0)
 var progress:=1.0-_echo_remaining/_echo_duration
 var envelope:=smoothstep(0.0,0.30,progress)*(1.0-smoothstep(0.36,1.0,progress))
 _gaze_echo=move_toward(_gaze_echo,0.68 if _gaze_echo_active else 0.0,delta*0.8)
 _memory_river.set_shader_parameter("memory_echo",maxf(_gaze_echo,_echo_strength*envelope))

func spawn_footstep(_kind:StringName=&"") -> void:
 if not is_instance_valid(footstep_particles) or not is_instance_valid(level):return
 footstep_particles.position=Vector3(sprite.position.x,sprite.position.y+0.04,0.06)
 var dry:bool=level.interior or level.map_id=="road"
 footstep_surface.albedo_color=Color(0.78,0.70,0.58,0.44) if dry else Color(0.84,0.92,0.98,0.56)
 footstep_particles.restart()
 footstep_particles.emitting=true

func collect(node:Node) -> void:
 if node is MeshInstance3D and node.material_override is ShaderMaterial:
  var material=node.material_override
  if not material in materials:materials.append(material)
  if material.shader.resource_path in ["res://shaders/cinematic/river.gdshader","res://shaders/cinematic/street_paving.gdshader"]:material.set_shader_parameter("mirror_frame",mirror.get_texture())
  if material.shader.resource_path=="res://shaders/cinematic/painted_distance.gdshader":node.layers=8
 if node is Marker3D and node.is_in_group("ancient_crisis_sources"):crisis_sources.append(node)
 if node is Light3D and node not in [rig.get_node("MoonKey"),rig.get_node("PlayerLantern"),rig.get_node("LocalLanternBounce"),rig.get_node("CloudOpening"),crisis_light,_speaker_light]:
  lamps.append(node)
  lamp_base_energies[node.get_instance_id()]=node.light_energy
 for child in node.get_children():collect(child)

func enter(map:Node3D) -> void:
 level=map;riverfront=map.get_node_or_null("Scenery/RiverfrontDepth");materials.clear();lamps.clear();lamp_base_energies.clear();crisis_sources.clear();collect(rig);collect(level)
 shadow.material_override.set_shader_parameter("opacity",0.65 if riverfront!=null else 0.56)
 _echo_remaining=0.0
 _echo_strength=0.0
 _gaze_echo=0.0
 _gaze_echo_active=false
 _memory_river.set_shader_parameter("memory_echo",0.0)
 _speaker=null
 _speaker_light.hide()
 _speaker_light.light_energy=0.0
 _lamp_fade=1.0 if player.carried_lantern.visible else 0.0
 _prev_px=player.position.x/40.0
 _move_smooth=0.0
 lookahead_x=0.0
 vessel_offset=Vector3.ZERO
 vessel_roll=0.0
 vessel_shade=0.0
 crisis_source=null
 crisis_weight=0.0
 crisis_light.light_energy=0.0
 dust_particles.emitting=false;dust_particles.hide();dust_particles.restart()
 ember_particles.emitting=false;ember_particles.hide();ember_particles.restart()
 phase=""
 set_hour("base")
 var indoors=level.interior
 var enclosed:bool=indoors or level.map_id=="alley"
 set_reflection_enabled(true)
 rig.get_node("River").visible=not enclosed;rig.get_node("DistantRiver").visible=not enclosed
 var ground=rig.get_node("Ground/WalkablePlane")
 # Keep the original front lip at z=4.12 and extend the rear ground under foliage and distant masonry.
 ground.mesh.size.y=40.0 if enclosed else (22.0 if level.map_id=="road" else 14.5)
 ground.position.z=10.0 if enclosed else 4.12-ground.mesh.size.y*0.5
 _cover_span(ground,level.visual_bounds(4.12))
 ground.material_override=interior_ground if indoors else exterior_ground
 var vessel:bool=level.map_id=="ferry_deck"
 var contemporary:bool=level.map_id in ["modern","future"]
 for face in rig.get_node("Ground").get_children():
  face.visible=not vessel and (face==ground or not enclosed)
  if face!=ground:face.material_override=district_bank if contemporary else lower_bank
 var river:MeshInstance3D=rig.get_node("River")
 river.mesh=river.mesh.duplicate()
 _cover_span(river,level.visual_bounds(4.12))
 var far_river:=rig.get_node("DistantRiver") as MeshInstance3D
 far_river.mesh=far_river.mesh.duplicate()
 _cover_span(far_river,level.visual_bounds(-48.0))
 if indoors:
  var wall:=level.get_node_or_null("Scenery/InteriorBackdrop") as MeshInstance3D
  if wall!=null:
   wall.mesh=wall.mesh.duplicate()
   _cover_span(wall,level.visual_bounds(wall.position.z))
 river.mesh.size.y=33.0 if vessel else 31.0
 river.position.z=18.4 if vessel else 19.62
 river.material_override.set_shader_parameter("quay_edge",1.9 if vessel else 4.12)
 frame_scene(-1.0,0.0);camera_dolly=0.0;shake_strength=0.0
 camera.fov=map_fov
 camera_x=focus_clamp(player.position.x/40+2.4)
 camera_y=standing_y+level.floor_height*0.76
 update_camera_pose(Vector3.ZERO)
 sync(0.0)
 camera.reset_physics_interpolation()
 mirror_camera.reset_physics_interpolation()

func _cover_span(surface:MeshInstance3D,bounds:Vector2) -> void:
 var half:float=surface.mesh.size.x*0.5
 var left:=minf(surface.position.x-half,bounds.x)
 var right:=maxf(surface.position.x+half,bounds.y)
 surface.position.x=(left+right)*0.5
 surface.mesh.size.x=right-left

func focus_clamp(x:float,dolly:=0.0) -> float:
 var aspect:=float(viewport.size.x)/maxf(1.0,viewport.size.y)
 var width:float=level.width/40.0
 var depth:=14.8+maxf(dolly,camera_dolly)+2.35*road_opening_weight
 var angle:=deg_to_rad(maxf(camera.fov,map_fov+maxf(0.0,target_fov_offset)+0.85)*0.5)
 var padding:float=0.18+shake_strength*0.075+0.52*road_opening_weight
 var inset:=9.2*tan(deg_to_rad(map_fov*0.5))/tan(deg_to_rad(18.0))*depth/14.8
 # Protect the rear bank and far silhouettes too, without putting the near-edge player out of frame.
 for z in [4.12,-6.0,-22.0,-52.0]:
  var available:float=-level.visual_bounds(z).x
  inset=maxf(inset,aspect*tan(angle)*maxf(0.0,depth-z)-available)
 inset+=padding
 if width<2.0*inset:return width*0.5
 return clampf(x,inset,width-inset)

func set_hour(hour:String) -> void:
 if phase==hour:return
 phase=hour
 var style:Array=PROFILES[level.map_id]
 var indoors:bool=level.interior
 var traditional_night:bool=(level.map_id=="ancient" and hour=="crisis")
 profile_sky.visible=not indoors
 sky_surface.set_shader_parameter("ancient_crisis",traditional_night)
 var horizon:Color=style[1]
 var zenith:Color=style[2]
 var daylight:bool=hour in ["dawn","day"]
 if daylight:
  horizon=horizon.lerp(Color("d2aa88"),0.57)
  zenith=zenith.lerp(Color("718faf"),0.72)
 elif hour=="late":
  horizon=horizon.darkened(0.36)
  zenith=zenith.darkened(0.35)
 sky_surface.set_shader_parameter("horizon",horizon)
 sky_surface.set_shader_parameter("zenith",zenith)
 sky_surface.set_shader_parameter("haze",0.18 if level.map_id=="future" else 0.34)
 var era_idx:=2.0 if level.map_id=="future" else (1.0 if level.map_id in ["modern","ferry_deck","road"] else 0.0)
 sky_surface.set_shader_parameter("era_mode",era_idx)
 if film_mat:
  if level.map_id=="future":
   film_mat.set_shader_parameter("shadow_tint",Color("0a1420"))
   film_mat.set_shader_parameter("high_tint",Color(0.97,1.06,1.12,1.0))
   film_mat.set_shader_parameter("halation_strength",0.24)
   film_mat.set_shader_parameter("anamorphic_strength",0.12)
   film_mat.set_shader_parameter("streak_tint",Color(0.55,0.92,1.0,1.0))
   film_mat.set_shader_parameter("contrast_boost",0.21)
   film_mat.set_shader_parameter("vignette_strength",0.15)
  elif level.map_id in ["modern","ferry_deck"]:
   film_mat.set_shader_parameter("shadow_tint",Color("16121a"))
   film_mat.set_shader_parameter("high_tint",Color(1.10,0.97,0.86,1.0))
   film_mat.set_shader_parameter("halation_strength",0.25)
   film_mat.set_shader_parameter("anamorphic_strength",0.15)
   film_mat.set_shader_parameter("streak_tint",Color(1.0,0.76,0.48,1.0))
   film_mat.set_shader_parameter("contrast_boost",0.18)
   film_mat.set_shader_parameter("vignette_strength",0.16)
  elif level.map_id in ["workshop","road"]:
   film_mat.set_shader_parameter("shadow_tint",Color("14100e"))
   film_mat.set_shader_parameter("high_tint",Color(1.06,0.99,0.90,1.0))
   film_mat.set_shader_parameter("halation_strength",0.26)
   film_mat.set_shader_parameter("anamorphic_strength",0.18)
   film_mat.set_shader_parameter("streak_tint",Color(1.0,0.82,0.56,1.0))
   film_mat.set_shader_parameter("contrast_boost",0.14)
   film_mat.set_shader_parameter("vignette_strength",0.20)
  else:
   film_mat.set_shader_parameter("shadow_tint",Color("0c1723"))
   film_mat.set_shader_parameter("high_tint",Color(1.08,0.98,0.88,1.0))
   film_mat.set_shader_parameter("halation_strength",0.25)
   film_mat.set_shader_parameter("anamorphic_strength",0.12)
   film_mat.set_shader_parameter("streak_tint",Color(1.0,0.74,0.44,1.0))
   film_mat.set_shader_parameter("contrast_boost",0.23)
   film_mat.set_shader_parameter("vignette_strength",0.17)
 if sprite and sprite.material_override is ShaderMaterial:
  var srim:Color=Color("7be8ff") if level.map_id=="future" else (Color("ffc88a") if level.map_id in ["modern","ferry_deck"] else Color("ffb86c"))
  (sprite.material_override as ShaderMaterial).set_shader_parameter("rim_tint",srim)
 var environment:Environment=camera.environment
 environment.tonemap_mode=Environment.TONE_MAPPER_AGX
 environment.volumetric_fog_enabled=not indoors
 environment.volumetric_fog_density=0.024 if traditional_night else (0.017 if level.map_id in ["ancient","alley","dock"] else (0.014 if level.map_id=="future" else 0.012))
 environment.volumetric_fog_anisotropy=0.74
 environment.volumetric_fog_length=42.0
 environment.volumetric_fog_detail_spread=1.6
 environment.volumetric_fog_albedo=Color("88a6b8") if level.map_id!="modern" else Color("bcaea0")
 environment.volumetric_fog_emission=Color("1a2c3e") if level.map_id!="modern" else Color("28221e")
 environment.volumetric_fog_emission_energy=0.16 if level.map_id in ["ancient","future"] else 0.22
 environment.background_mode=Environment.BG_COLOR
 environment.background_color=Color("171611") if indoors else zenith
 environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 environment.ambient_light_color=style[0]
 environment.ambient_light_energy=float(style[3])+(0.10 if daylight else 0.0)
 environment.tonemap_exposure=1.06 if daylight else 1.15
 environment.ssao_enabled=true
 environment.ssao_radius=0.65
 environment.ssao_intensity=1.55
 environment.ssao_power=1.35
 environment.ssao_light_affect=0.42
 environment.ssil_enabled=true
 environment.ssil_radius=4.2
 environment.ssil_intensity=0.85
 environment.ssil_sharpness=0.85
 environment.ssil_normal_rejection=0.75
 environment.glow_intensity=0.36 if level.map_id in ["ancient","future"] else 0.40
 environment.glow_bloom=0.085 if level.map_id in ["ancient","future"] else 0.12
 environment.glow_hdr_threshold=1.12
 environment.adjustment_enabled=true
 environment.adjustment_contrast=1.06
 environment.adjustment_saturation=1.06
 var attributes:CameraAttributesPractical=camera.attributes
 attributes.dof_blur_near_enabled=not indoors
 attributes.dof_blur_near_distance=9.6
 attributes.dof_blur_near_transition=2.4
 attributes.dof_blur_far_enabled=not indoors
 attributes.dof_blur_far_distance=19.4
 attributes.dof_blur_far_transition=8.5
 base_dof_amount=0.16 if (traditional_night or level.map_id=="future") else (0.14 if not indoors else 0.0)
 attributes.dof_blur_amount=base_dof_amount
 var mirror_env:Environment=mirror_camera.environment
 mirror_env.ambient_light_color=style[0]
 mirror_env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 mirror_env.ambient_light_energy=environment.ambient_light_energy
 mirror_env.glow_enabled=false
 mirror_env.volumetric_fog_enabled=false
 mirror_env.background_color=zenith.darkened(0.35)
 var key:DirectionalLight3D=rig.get_node("MoonKey")
 key.visible=not indoors
 key.light_color=Color("ffd0a0") if (daylight or level.map_id in ["road","modern"]) else style[0]
 key.light_energy=0.98 if (daylight or level.map_id=="road") else (0.90 if level.map_id=="modern" else 0.88)
 if level.map_id=="ancient" and not daylight:
  key.light_color=Color("abc6ec")
  key.light_energy=1.02
 key.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
 key.directional_shadow_max_distance=65.0
 key.shadow_bias=0.03
 key.shadow_normal_bias=0.25
 key.rotation_degrees=Vector3(-34.0,-42.0,0.0) if daylight else Vector3(-38.0,-48.0,0.0)
 var moon_opening:SpotLight3D=rig.get_node("CloudOpening")
 moon_opening.visible=traditional_night
 moon_opening.light_volumetric_fog_energy=3.45
 var river_mat:ShaderMaterial=rig.get_node("River").material_override
 river_mat.set_shader_parameter("sky_sheen",style[4])
 river_mat.set_shader_parameter("deep",Color("173544") if level.map_id!="future" else Color("213b48"))
 var stone:=Color("686b62")
 var seam:=Color("323b3b")
 match level.map_id:
  "modern":stone=Color("7c7b72");seam=Color("41464a");district_bank.albedo_color=Color("696c63")
  "future":stone=Color("818d8b");seam=Color("454f53");district_bank.albedo_color=Color("6f7674")
  "road":stone=Color("7b7863");seam=Color("343d35")
  "alley":stone=Color("5b6055");seam=Color("282c26")
 exterior_ground.set_shader_parameter("stone",stone)
 exterior_ground.set_shader_parameter("seam",seam)
 exterior_ground.set_shader_parameter("moss",Color("596355"))
 exterior_ground.set_shader_parameter("wetness",style[5])
 exterior_ground.set_shader_parameter("puddle_reflect",float(style[5])*0.52)
 var contemporary:bool=level.map_id in ["modern","future"]
 exterior_ground.set_shader_parameter("laid_finish",0.93 if contemporary else 0.0)
 exterior_ground.set_shader_parameter("slab_size",Vector2(0.54,0.46) if level.map_id=="future" else Vector2(1.04,0.58))
 if level.map_id=="workshop":
  interior_ground.set_shader_parameter("stone",Color("8c765e") if daylight else Color("756658"))
  var workshop=level.get_node_or_null("Scenery/WorkshopArchitecture")
  if workshop:workshop.light_for_hour(daylight)
 standing_y=style[6]
 map_fov=style[7]

func sync(delta:float) -> void:
 if not is_instance_valid(level):return
 t+=delta
 var p=player.get_render_position();var art=player.artwork
 var texture=art.sprite_frames.get_frame_texture(art.animation,art.frame)
 sprite.texture=texture;sprite.pixel_size=absf(art.scale.y)/40;sprite.flip_h=art.flip_h
 sprite.offset=Vector2(art.offset.x,-art.offset.y-texture.get_height());sprite.scale.x=absf(art.scale.x/art.scale.y)
 sprite.material_override.set_shader_parameter("actor_tex",texture);sprite.material_override.set_shader_parameter("flip_x",float(art.flip_h))
 if _traveler_norm_atlas and texture is AtlasTexture:
  _traveler_norm_atlas.region=(texture as AtlasTexture).region
  sprite.material_override.set_shader_parameter("actor_normal",_traveler_norm_atlas)
  sprite.material_override.set_shader_parameter("has_normal_map",1.0)
 else:
  sprite.material_override.set_shader_parameter("has_normal_map",0.0)
 var planted_x:float=p.x+player.walk_plant_offset(p.x)
 sprite.position=Vector3(planted_x/40,(364-p.y)/40,0)
 shadow.position=Vector3(sprite.position.x,sprite.position.y+0.012,0.04)
 var px_m:float=p.x/40.0
 var speed_x:float=absf(px_m-_prev_px)/maxf(delta,0.001) if delta>0.0 else 0.0
 _prev_px=px_m
 _move_smooth=lerpf(_move_smooth,clampf(speed_x/2.8,0.0,1.0),1.0-exp(-delta*5.0)) if delta>0.0 else 0.0
 var lamp_at=Vector2(planted_x,p.y)+Vector2(player.carried_lantern.position)
 var walk_bob:float=sin(t*10.5)*0.024*_move_smooth
 var profile=player.active_visual_profile()
 if profile!=null and profile.lock_lantern_to_grip and art.sprite_frames==profile.frames:
  # The seven-by-ten lantern texture's handle sits four rows above its pivot.
  walk_bob=-0.43*0.4
 _lamp_fade=move_toward(_lamp_fade,1.0 if player.carried_lantern.visible else 0.0,delta/0.16)
 var lamp_weight:=smoothstep(0.0,1.0,_lamp_fade)*(1.0-0.58*road_opening_weight)
 lamp.position=Vector3(lamp_at.x/40,(364-lamp_at.y)/40+walk_bob,0.05)
 lamp.visible=lamp_weight>0.001
 lamp.transparency=1.0-lamp_weight
 (lamp.material_override as ShaderMaterial).set_shader_parameter("lamp_core",0.48*lamp_weight)
 _lamp_halo.set_shader_parameter("intensity",0.34*lamp_weight)
 var light:OmniLight3D=rig.get_node("PlayerLantern");light.visible=lamp.visible;light.position=lamp.position+Vector3(0,0,0.42)
 light.shadow_enabled=true;light.shadow_bias=0.04;light.omni_range=7.2;light.light_volumetric_fog_energy=1.5*lamp_weight
 # Gentle natural lantern flame breathing
 if light.visible:
  light.light_energy=((2.43 if level.map_id=="ancient" else 2.25)+sin(t*5.4)*0.09+cos(t*9.1)*0.05)*lamp_weight

 var dir_sign:float=-1.0 if art.flip_h else 1.0
 var target_look:=dir_sign*lerpf(0.86,1.78,_move_smooth)
 lookahead_x=lerpf(lookahead_x,target_look,1.0-exp(-delta*(5.2 if speed_x>0.18 else 3.6)))
 var focus_x=shot_x if shot_x>=0.0 else px_m+lookahead_x
 var pan_speed:=3.7 if shot_x>=0.0 else lerpf(3.0,4.3,_move_smooth)
 camera_x=lerpf(camera_x,focus_clamp(focus_x,shot_dolly),1.0-exp(-delta*pan_speed))
 if is_instance_valid(riverfront):riverfront.follow_camera(camera_x)
 var camera_follow:=1.0-exp(-delta*3.8)
 var height:float=shot_height if is_finite(shot_height) else standing_y+sprite.position.y*0.76
 camera_y=lerpf(camera_y,height,camera_follow if is_finite(shot_height) else 1.0-exp(-delta*3.0))
 camera_dolly=lerpf(camera_dolly,shot_dolly,camera_follow)
 camera_pitch=lerpf(camera_pitch,shot_pitch,camera_follow)
 update_cinematic_light(delta)
 shake_strength=maxf(0.0,shake_strength-delta*3.0)
 var breath_offset=Vector3(sin(t*0.73)*0.014,cos(t*0.51)*0.016,0.0)
 var shake_offset=Vector3(sin(t*41.0)*shake_strength*0.075,cos(t*53.0)*shake_strength*0.045,0.0)+breath_offset
 var dynamic_fov:float=map_fov+target_fov_offset+0.85*_move_smooth-7.4*cinema_focus
 camera.fov=lerpf(camera.fov,dynamic_fov,1-exp(-delta*3.6))
 if camera.attributes is CameraAttributesPractical and not level.interior:
  var attributes:=camera.attributes as CameraAttributesPractical
  # Keep the station sharp as it moves into the old near-blur range.
  var watch_frame:=absf(shot_pitch)>0.01
  attributes.dof_blur_near_distance=8.0 if watch_frame else 9.6+camera_dolly
  attributes.dof_blur_far_distance=43.0 if watch_frame else 19.4+camera_dolly
  attributes.dof_blur_amount=(base_dof_amount+0.065*cinema_focus)*(1.0-0.68*smoothstep(0.0,6.0,-camera_dolly))
 update_camera_pose(shake_offset+Vector3(0.0,-0.16*cinema_focus,0.0))
 sync_atmosphere(px_m,delta)

 var moon=rig.get_node("CloudOpening");moon.position=Vector3(camera_x-3,7.2,-5.27);moon.look_at(Vector3(camera_x-1,0,1.29))
 profile_sky.position.x=camera_x
 sky_surface.set_shader_parameter("visual_time",t)
 if film_mat:
  film_mat.set_shader_parameter("visual_time",t)
  film_mat.set_shader_parameter("letterbox_amount",cinema_focus)
 for material in materials:
  if material.shader.resource_path in ["res://shaders/cinematic/painted_surface.gdshader","res://shaders/cinematic/painted_distance.gdshader","res://shaders/cinematic/distant_bank.gdshader","res://shaders/cinematic/river.gdshader","res://shaders/cinematic/mist.gdshader"]:material.set_shader_parameter("visual_time",t)
 var is_mod:bool=level.map_id=="modern"
 for light_source in lamps:
  if is_instance_valid(light_source) and light_source.is_inside_tree():
   var near_cam:bool=absf(light_source.global_position.x-px_m)<24.0
   light_source.visible=near_cam
   if near_cam:
    var base_e:float=float(lamp_base_energies.get(light_source.get_instance_id(),light_source.light_energy))
    var lx:float=light_source.global_position.x
    var wave:float=1.0+sin(t*2.6+lx*1.37)*0.045+cos(t*5.1-lx*0.83)*0.025
    if is_mod and int(absf(lx))%4==0 and sin(t*29.0+lx*3.1)>0.985:
     wave*=0.84
    light_source.light_energy=base_e*wave

func update_camera_pose(offset:Vector3) -> void:
 var establishing_offset:=Vector3(-0.52,0.88,2.35)*road_opening_weight
 camera.position=Vector3(camera_x,camera_y,14.8+camera_dolly)+offset+vessel_offset+establishing_offset
 camera.rotation.x=camera_pitch-0.045*road_opening_weight
 camera.rotation.z=vessel_roll
 mirror_camera.rotation.x=-camera.rotation.x
 mirror_camera.fov=camera.fov
 mirror_camera.position=Vector3(camera.position.x,-0.78-camera.position.y,camera.position.z)

func add_vessel_motion(bob:float,roll:float,shade:float) -> void:
 vessel_offset.y=bob
 vessel_roll=roll
 if not is_equal_approx(shade,vessel_shade):
  camera.environment.tonemap_exposure=1.12-0.22*shade
  vessel_shade=shade

func sync_atmosphere(actor_x:float,delta:float) -> void:
 if level.interior:
  fg_dust_particles.emitting=false;fg_dust_particles.hide()
  era_accent_particles.emitting=false;era_accent_particles.hide()
  rain_particles.emitting=false;rain_particles.hide()
  return
 dust_particles.show()
 dust_particles.position=Vector3(camera_x,2.2,1.5)
 dust_particles.emitting=true
 fg_dust_particles.show()
 fg_dust_particles.position=Vector3(camera_x,2.0,5.2)
 fg_dust_particles.emitting=true
 var show_rain:bool=level.map_id in ["modern","ferry_deck"] or (level.map_id in ["ancient","alley"] and crisis_target>0.0)
 rain_particles.visible=show_rain
 rain_particles.emitting=show_rain
 if show_rain:
  rain_particles.position=Vector3(camera_x+1.0,6.8,1.2)
 var show_accent:bool=not show_rain
 era_accent_particles.visible=show_accent
 era_accent_particles.emitting=show_accent
 if show_accent:
  era_accent_particles.position=Vector3(camera_x,1.6,1.8)
  era_accent_surface.albedo_color=Color(0.32,0.88,1.0,0.62) if level.map_id=="future" else Color(1.0,0.80,0.36,0.72)

 var nearest:Marker3D
 var distance=13.0
 for source in crisis_sources:
  var gap=absf(source.global_position.x-actor_x)
  if gap<distance:
   nearest=source
   distance=gap
 if nearest!=crisis_source:
  crisis_source=nearest
  ember_particles.emitting=false
  ember_particles.restart()
 if crisis_source==null:
  ember_particles.hide()
  crisis_light.light_energy=0.0
  crisis_weight=0.0
  return
 var target=crisis_target*(1.0-smoothstep(6.0,13.0,distance))
 crisis_weight=lerpf(crisis_weight,target,1-exp(-delta*2.4))
 if crisis_weight<0.005:crisis_weight=0.0
 ember_particles.visible=crisis_weight>0.0
 ember_surface.albedo_color=Color(1.0,0.55,0.22,0.9*smoothstep(0.0,0.65,crisis_weight))
 ember_particles.global_position=crisis_source.global_position
 ember_particles.emitting=crisis_weight>0.13 and crisis_target>0.0
 crisis_light.global_position=crisis_source.global_position+Vector3(0,0.03,0.25)
 crisis_light.light_energy=crisis_weight*(0.80+sin(t*3.7)*0.12+cos(t*7.1)*0.07)
