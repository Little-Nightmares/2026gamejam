extends SceneTree
const D=preload("res://scripts/ancient/night_watch/nw_defs.gd")
const P=preload("res://scripts/ancient/night_watch/nw_presentation.gd")
func _initialize() -> void:
 var rows:Array=[]
 for id in D.CARDS:
  var c:=D.card(id)
  var upgraded:=D.card(id,true)
  rows.append({"id":id,"name":c.name,"school":D.SCHOOLS[c.school],"cost":c.cost,"type":c.get("type",""),"description":D.SPEC[id].description,"face":P.card_lines(c),"effects":c.effects,"upgraded_effects":upgraded.effects,"upgrade_attributes":D.SPEC[id].attributes.filter(func(line):return "强化" in line),"art":P.card_art(c)})
 var derived:Array=[]
 for id in D.DERIVED:
  var c:=D.card(id)
  derived.append({"id":id,"name":c.name,"cost":c.cost,"effects":c.effects,"face":P.card_lines(c),"art":P.card_art(c)})
 var output:=FileAccess.open("res://.runtime/v13_catalog.json",FileAccess.WRITE)
 output.store_string(JSON.stringify({"main":rows,"derived":derived},"  "))
 output.close()
 print("V13_CATALOG main=%d derived=%d"%[rows.size(),derived.size()])
 quit()
