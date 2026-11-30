extends RefCounted

const Stage = preload("res://scripts/ancient/minigames/closeup_stage.gd")
const Life = preload("res://scripts/ancient/life_loop.gd")
const SELL := Rect2(53,104,297,29)
const GEAR := Rect2(377,104,338,29)
const CLOSE := Rect2(663,13,80,27)
var game
var stage:Stage
var page:=0
var focus:=0
var notice:="铺主：鱼鲜可送去茶肆。器物嘛，得劳烦街坊帮衬着留几件。"

func _init(chapter) -> void:
	game=chapter
	stage=Stage.open(game,self,"永昌杂货与船具铺","")

func cancel() -> void:
	stage.close()

func tick(_delta:float) -> void:
	pass

func _stock(data:Dictionary) -> Array:
	var rows:Array=[]
	for id in Life.PRICES:
		if not data.items.has(id):continue
		var stack:Dictionary=data.items[id]
		if int(stack.count)>int(stack.large):rows.append([id,false,int(stack.count)-int(stack.large)])
		if int(stack.large)>0:rows.append([id,true,stack.large])
	return rows

func _sale_row(index:int) -> Rect2:
	return Rect2(53,142+index*35,297,32)

func _gear_row(index:int) -> Rect2:
	return Rect2(377,142+index*39,338,36)

func _trade(stock:Array,index:int) -> void:
	if page==0:
		if stock.is_empty():return
		var offer:Array=stock[index]
		var gain:=Life.price(offer[0],offer[1])
		if not Life.sell(game,offer[0],offer[1]):return
		notice="铺主：这条%s正好送茶肆。给你 %d 文。"%[Life.item_name(offer[0]),gain]
	else:
		var id:String=Life.TOOLS.keys()[index]
		var gear:Array=Life.TOOLS[id]
		if not Life.buy(game,id):
			notice="这件已随身带着。" if Life.owned(game.state,id) else "还差些铜钱或人情，改天路过再看看。"
			return
		notice="铺主：%s给你包好了，河上风大，路上用得着。"%gear[0]
	game.sound.cue("future_chime",0.03,180)

func input(event:InputEvent) -> void:
	var stock:=_stock(Life.read(game.state))
	focus=mini(focus,maxi(0,stock.size()-1) if page==0 else 4)
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_LEFT,KEY_RIGHT,KEY_TAB:
				page=1-page
				focus=0
			KEY_UP,KEY_DOWN:
				var total:=maxi(1,stock.size()) if page==0 else 5
				focus=posmod(focus+(1 if event.physical_keycode==KEY_DOWN else -1),total)
			KEY_ENTER,KEY_SPACE:_trade(stock,focus)
	elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var at:=stage.local_point(event)
		if CLOSE.has_point(at):
			game.close_puzzle()
			return
		if SELL.has_point(at) or GEAR.has_point(at):
			page=int(GEAR.has_point(at))
			focus=0
			return
		var offset:=clampi(focus-4,0,maxi(0,stock.size()-5)) if page==0 else 0
		for i in range(mini(5,stock.size()-offset)):
			if _sale_row(i).has_point(at):
				page=0
				focus=i+offset
				_trade(stock,focus)
				return
		for i in range(5):
			if _gear_row(i).has_point(at):
				page=1
				focus=i
				_trade(stock,focus)
				return
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and page==0:
		focus=clampi(focus+(1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1),0,maxi(0,stock.size()-1))

func draw_stage(view:Stage) -> void:
	var data:=Life.read(game.state)
	var stock:=_stock(data)
	view.tex("life_loop_b1","river_shop_bg",view.ART)
	view.button(CLOSE,"离铺")
	view.text("现有  %d 文   /   街坊人情  %d 点"%[data.coins,data.goodwill],Vector2(53,92),19,Color("ffe8bd"))
	view.button(SELL,"寄卖渔获",page==0)
	view.button(GEAR,"换购守望器物",page==1)
	var highlighted:=mini(focus,maxi(0,stock.size()-1))
	var offset:=clampi(highlighted-4,0,maxi(0,stock.size()-5)) if page==0 else 0
	if stock.is_empty():view.center("茶肆等着今天的鲜鱼。",Vector2(202,193),15)
	for i in range(mini(5,stock.size()-offset)):
		var offer:Array=stock[i+offset]
		var id:String=offer[0]
		var row:=_sale_row(i)
		var art:=Life.art(id)
		view.draw_rect(row,Color("6b4935") if page==0 and i+offset==highlighted else Color(0.18,0.13,0.09,0.88))
		view.part(art[0],art[1],Rect2(row.position,Vector2(47,32)))
		view.text(("≥70 cm  " if offer[1] else "")+Life.item_name(id)+" ×%d"%offer[2],row.position+Vector2(49,21),14)
		view.text("%d 文 / 尾"%Life.price(id,offer[1]),row.position+Vector2(204,21),14,Color("ffda8c"))
	if stock.size()>5:view.text("第 %d–%d / %d 档 · 滚选 ↑↓"%[offset+1,offset+5,stock.size()],Vector2(56,334),11)
	view.text("奇物是稀罕物，留在自己的行囊里。",Vector2(56,315),13,Color("eac6a1"))
	var i:=0
	for key in Life.TOOLS:
		var gear:Array=Life.TOOLS[key]
		var row:=_gear_row(i)
		view.draw_rect(row,Color("6b4935") if page==1 and i==focus else Color(0.18,0.13,0.09,0.9))
		view.part(gear[4],gear[5],Rect2(row.position+Vector2(4,0),Vector2(46,36)))
		view.text(gear[0],row.position+Vector2(55,15),14)
		view.text(gear[3],row.position+Vector2(55,29),11,Color("e3c5a5"))
		view.text("已随身" if data.upgrades.has(key) else "%d 文 · %d 情"%[gear[1],gear[2]],row.position+Vector2(240,19),13,Color("ffda8c"))
		i+=1
	view.text(notice,Vector2(53,356),13)
	view.hint="←→ / Tab 切页　↑↓ 选取　Enter / 点击当前条目交易　Esc 离铺"
