from pathlib import Path
import subprocess,os,re,sys
root=Path(__file__).resolve().parents[2]
engine=root/'.runtime/godot-bin/Godot_v4.7.2-stable_win64_console.exe'
env=dict(os.environ,APPDATA=str(root/'.runtime'))
for script,marker in [('tests/ancient_chapter.gd','ANCIENT_CHAPTER_RESULT'),
                      ('tests/ancient_ui.gd','ANCIENT_UI_RESULT'),('tests/journey.gd','JOURNEY_RESULT'),
                      ('tests/city_life.gd','CITY_LIFE_RESULT'),('tests/activity_world.gd','ACTIVITY_WORLD_RESULT'),
                      ('tests/narrative_staging.gd','NARRATIVE_STAGING_RESULT'),('tests/sfx_pack.gd','SFX_PACK_RESULT'),
                      ('tests/title_menu.gd','TITLE_MENU_RESULT'),
                      ('tests/night_watch.gd','NIGHT_WATCH_RESULT')]:
 p=subprocess.run([str(engine),'--headless','--path',str(root),'--script','res://'+script,'--quit-after','1200'],cwd=root,env=env,capture_output=True,text=True,encoding='utf-8',timeout=60)
 log=p.stdout+p.stderr;(root/'.runtime'/('verify_'+Path(script).stem+'.log')).write_text(log,encoding='utf-8')
 if p.returncode or marker+' failures=0' not in log or re.search(r'SCRIPT ERROR:|^ERROR:|ObjectDB instances were leaked',log,re.M):
  print(log);sys.exit(1)
 print(marker+' failures=0')
subprocess.run([sys.executable,'tools/check_resource_references.py'],cwd=root,check=True)
subprocess.run([sys.executable,'tools/audio/import_sfx_pack.py','--check'],cwd=root,check=True)
