extends RefCounted

const Stage = preload("res://scripts/ancient/minigames/closeup_stage.gd")
const Life = preload("res://scripts/ancient/life_loop.gd")
const ART := "life_loop_b1"
const TABS := ["鲜活渔获","热乎麦饼","奇物与杂货"]
const PAGE_SIZE := 8
const PAGER := Rect2(580,332,136,25)
const CLOSE := Rect2(663,13,80,27)
var game
var stage: Stage
var person := ""
var recipient_at := Vector3.ZERO
var tab := 0
var page := 0
var focus := 0

func _init(chapter, recipient: String = "", at := Vector3.ZERO) -> void:
	game = chapter
	person = recipient
	recipient_at = at
	var heading: String = "随身行囊" if person.is_empty() else "顺手赠礼 · "+Life.PEOPLE[person]
	stage = Stage.open(game,self,heading,"")

func cancel() -> void:
	stage.close()

func tick(_delta:float) -> void:
	pass

func _items(data:Dictionary) -> Array:
	if not person.is_empty():return Life.options(game.state,person)
	var ids:Array=[]
	for id in data.items:
		if _category(id)==tab:ids.append(id)
	ids.sort()
	return ids

func _category(id:String) -> int:
	return 0 if Life.PRICES.has(id) else (1 if Life.BREADS.has(id) else 2)

func _tab_box(index:int) -> Rect2:
	return Rect2(51+index*216,145,206,29)

func _row(index:int) -> Rect2:
	return Rect2(52+index%2*337,182+int(index/2.0)*36,324,34)

func _choose(id:String) -> void:
	if person.is_empty():return
	var reply:=Life.give(game,person,id)
	if reply.is_empty():return
	game.close_puzzle()
	game.activity_reaction(reply,recipient_at)
	game.hud.notify("鲜虾麦饼已入方" if person=="axiu" else "记下一份街坊人情")
	game.sound.cue("future_chime",0.03)

func input(event:InputEvent) -> void:
	var ids:=_items(Life.read(game.state))
	var pages:=maxi(1,ceili(ids.size()/float(PAGE_SIZE)))
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_LEFT,KEY_RIGHT:
				if person.is_empty():
					tab=posmod(tab+(1 if event.physical_keycode==KEY_RIGHT else -1),TABS.size())
					page=0
					focus=0
			KEY_UP,KEY_DOWN:
				if not ids.is_empty():
					focus=posmod(focus+(1 if event.physical_keycode==KEY_DOWN else -1),ids.size())
					page=int(focus/float(PAGE_SIZE))
			KEY_PAGEUP,KEY_PAGEDOWN:
				page=posmod(page+(1 if event.physical_keycode==KEY_PAGEDOWN else -1),pages)
				focus=page*PAGE_SIZE
			KEY_ENTER,KEY_SPACE:
				if not ids.is_empty():_choose(ids[focus])
	elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var at:=stage.local_point(event)
		if CLOSE.has_point(at):
			game.close_puzzle()
			return
		if PAGER.has_point(at):
			page=(page+1)%pages
			focus=page*PAGE_SIZE
			return
		for i in range(TABS.size()):
			if not person.is_empty() or not _tab_box(i).has_point(at):continue
			tab=i
			page=0
			focus=0
			return
		for i in range(PAGE_SIZE):
			if page*PAGE_SIZE+i>=ids.size() or not _row(i).has_point(at):continue
			focus=page*PAGE_SIZE+i
			_choose(ids[focus])
			return

func draw_stage(view:Stage) -> void:
	var data:=Life.read(game.state)
	view.tex(ART,"inventory_satchel_bg",view.ART)
	view.button(CLOSE,"收起")
	view.text("河街铜钱  %d 文"%data.coins,Vector2(53,91),21,Color("ffe7b1"))
	view.text("街坊人情  %d 点"%data.goodwill,Vector2(290,91),21,Color("f8dfc2"))
	view.text("秘制奇饵  %d 份"%data.bait_uses,Vector2(547,90),15)
	var index:=0
	for key in Life.TOOLS:
		var gear:Array=Life.TOOLS[key]
		var p:=Vector2(52+index*134,101)
		var owned:bool=data.upgrades.has(key)
		view.part(gear[4],gear[5],Rect2(p,Vector2(38,31)),0,Color.WHITE if owned else Color("857b71"))
		view.text(gear[0],p+Vector2(43,23),12,Color("ffe2a0") if owned else Color("d3bb9e"))
		index+=1
	if person.is_empty():
		var counts:=[0,0,0]
		var examples:=["","",""]
		for id in data.items:
			var category:=_category(id)
			counts[category]+=int(data.items[id].count)
			if examples[category].is_empty() or Life.Fish.EGGS.has(id):examples[category]=id
		for i in range(TABS.size()):
			var area:=_tab_box(i)
			view.button(area,"%s  %d"%[TABS[i],counts[i]],tab==i)
			if not examples[i].is_empty():
				var icon:=Life.art(examples[i])
				view.part(icon[0],icon[1],Rect2(area.position+Vector2(6,1),Vector2(34,26)))
	else:
		view.text("选一份带过去。阿囡看完奇物，会帮你放回行囊。",Vector2(57,166),15)
	var ids:=_items(data)
	if ids.is_empty():view.center("这层行囊还空着。",Vector2(384,247),19)
	for i in range(PAGE_SIZE):
		var slot:=page*PAGE_SIZE+i
		if slot>=ids.size():break
		var id:String=ids[slot]
		var row:=_row(i)
		var art:=Life.art(id)
		view.draw_rect(row,Color("524035") if slot==focus else Color(0.20,0.14,0.11,0.77))
		view.part(art[0],art[1],Rect2(row.position+Vector2(3,0),Vector2(45,34)))
		view.text(Life.item_name(id)+" ×%d"%data.items[id].count,row.position+Vector2(49,15),14)
		view.text(Life.description(id),row.position+Vector2(49,29),11,Color("dfc7a7"))
	view.button(PAGER,"%d / %d · 翻层"%[page+1,maxi(1,ceili(ids.size()/float(PAGE_SIZE)))])
	if Life.shrimp_recipe(game.state):
		view.part(ART,"topping_shrimp_bowl",Rect2(52,329,37,32))
		view.text("已学会 · 鲜虾麦饼",Vector2(92,350),14,Color("ffe2a0"))
	view.hint="↑↓ 选物　Enter 送出　Esc 合拢" if not person.is_empty() else "←→ 转层　↑↓ 选物　PgUp/PgDn 翻层　I / Esc 合拢"
