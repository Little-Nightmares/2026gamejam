extends RefCounted

const Rules=preload("res://scripts/ancient/night_watch/nw_engine.gd")
const D=preload("res://scripts/ancient/night_watch/nw_defs.gd")
const Grid=preload("res://scripts/ancient/night_watch/nw_grid_rules.gd")
const P=preload("res://scripts/ancient/night_watch/nw_presentation.gd")
const TARGET:=Vector2i(3,1)
const MINE:=Vector2i(2,1)
const CARDS:=["signal","stone","surge_push"]
const TITLES:=["瞄准与出牌","护盾护住街坊","推舰入雷","落闸，或乘胜追击"]
const COPY:=[
 "拖动望台火铳瞄准亮起的敌舰，或按 1、方向键和空格出牌。",
 "门前木排会漏掉 6 点城灯。打出石墙护墩，加 8 护盾保住印章。",
 "用顺流急推瞄准中航道敌舰。推入火雷，连沉两艘返还 1 更漏。",
 "民船已达标。追击可拿大捷赏金；现在按 G 或点击金钮落闸，进入正式守城。",
]
var step:=0
var finished:=false
var skipped:=false

func make_board() -> Rules:
 var board:=Rules.new(1,false,23024)
 board.start()
 board.mode="play"
 board.s.hand=[D.card(CARDS[step])] if step<CARDS.size() else []
 board.s.intent=[]
 board.s.terrain={}
 board.s.devices={}
 board.s.fog={}
 board.s.wave_schedule=[]
 board.s.wave_index=0
 board.s.effects_log=[]
 board.s.sea_events=[]
 board.s.ap=3
 board.s.gate=6.0 if step==1 else 0.0
 board.s.tide=2
 board.s.seals=[1,1,1,1]
 match step:
  0:
   board._new_threat(board.s,"T03",Vector2i(2,1))
   board.s.intent[0].force=8
   board._new_threat(board.s,"T09",Vector2i(0,0))
   board.s.wave_schedule=[["T03"]]
  1:board._new_threat(board.s,"T01",Vector2i(4,1))
  2:
   board._new_threat(board.s,"T03",TARGET)
   board._new_threat(board.s,"T03",Vector2i(2,0))
   board.s.wave_schedule=[["T03"]]
   board.s.ships_sunk=1
   for index in 2:board.s.intent[index].force=9
   Grid.deploy(board.s,"lay_mine",MINE)
  3:
   board._new_threat(board.s,"T03",TARGET)
   board.s.progress=board.goal()
   board.s.gate_ready=true
   board.s.gate_announced=true
 return board

func card_done(board:Rules) -> bool:
 match step:
  0:return int(board.s.ships_sunk)==1
  1:return int(P.incoming(board).leak)==0
  2:return int(board.s.get("turn_kills",0))>=2
 return false

func advance() -> void:
 if step<3:step+=1

func seal(board:Rules) -> bool:
 if step!=3 or not board.seal_gate_now():return false
 finished=true
 return true

func skip() -> void:
 skipped=true
 finished=true
