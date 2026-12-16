extends "res://combat/battle.gd"
const Atlas := preload("res://world/atlas.gd")
const Ruins := preload("res://art/ruins.gd")
const Terrain := preload("res://world/terrain.gd")
const Air := preload("res://art/mist.gd")
const Returns := {"up":"down","down":"up","left":"right","right":"left"}
const AllBoss := ["car","knight","bird","whale","fish","beast"]
var atlas := Atlas.new()
var platforms:Array[Rect2]=[]
var seals:Array[Rect2]=[]
var hazards:Array[Vector2]=[]
var doors:Dictionary={}
var loot:Array=[]
var residents:Array=[]
var layers:Array=[]
var lamp:=Vector2(1310,906)
var stage:Node2D
var terrain
var mechanisms
var permanent_count:=0
var air
var active_npc=""
var room_clock:=0.0
var fade:=0.0
var prompt:=""
var arrival:=""
var near:Dictionary={}
var sealed_timer:=0.0
var pressed_jump:=false
var last_save_msg:=""
var selected_gate:=""
const SKILL_SIGN={"song":"Z 回声","dream":"U 梦剑","slam":"空中 H 下砸","dash":"Shift 冲刺","swim":"Shift 水中冲刺","moonstep":"Q 碎月","cat":"N 变猫"}

func _build_room(id:String,entry:String="begin")->void:
    if is_instance_valid(stage):
        if player.get_parent(): player.get_parent().remove_child(player)
        stage.get_parent().remove_child(stage)
        stage.queue_free()
    for e in world.get_children():
        if e is Foe:e.queue_free()
    world.position=Vector2.ZERO
    shake=0
    hitstop=0
    stage=Node2D.new()
    world.add_child(stage)
    deactivate(false)
    enemies.clear()
    bullets.clear()
    sparks.clear()
    orbs.clear()
    residents.clear()
    layers.clear()
    platforms.clear()
    hazards.clear()
    seals.clear()
    loot.clear()
    doors.clear()
    room=atlas.rooms[id]
    room_clock=0.
    fade=0.32
    s.room=id
    s.visited[id]=true
    pressure=0
    pressure_left=0
    counter_left=0
    wave=0
    danger_lock=false
    boss=null
    recent_gate=""
    gate_time=0
    near={}
    prompt=""
    toast_left=0
    selected_gate=""
    if id=="1-8": p.mark("short")
    if id=="ship": p.mark("sky")
    if id=="1-9":
        p.mark("leaving")
        p.mark("shop")
    _scenery(room.bg,id.hash())
    _layout()
    permanent_count=platforms.size()
    terrain=Terrain.new()
    terrain.g=self
    stage.add_child(terrain)
    _place_loot()
    mechanisms=preload("res://world/mechanisms.gd").new()
    mechanisms.configure(self)
    stage.add_child(mechanisms)
    _actors()
    stage.add_child(player)
    var start:=Vector2(931,906)
    if entry=="left": start=doors.get("left",Vector2(80,906))+Vector2(104,0)
    elif entry=="right": start=doors.get("right",Vector2(1840,906))+Vector2(-104,0)
    elif entry=="up": start=doors.get("up",Vector2(960,906))
    elif entry=="down": start=doors.get("down",Vector2(960,906))
    elif entry=="rest" and room.rest: start=lamp-Vector2(99,0)
    player.facing=-1.0 if entry=="right" else 1.0
    player.reset(start)
    if entry=="begin" and id=="1-1": player.facing=-1
    _return_music()
    if room.boss!="" and not has(room.boss):
        if room.boss!="car":
            spawn(room.boss,1460 if start.x<961 else 450)
    elif room.danger>0 and not has("clear:"+id) and not _cleared():
        if room.danger==4:
            wave=1
            danger_lock=true
            audio.play_music("battle")
        var k:int=absi(id.hash())%5
        var a:float=1460 if start.x<1050 else 415
        spawn("rat" if room.danger==1 else ["boar","fly","mage","rat","crusher"][k],a)
        if room.danger>=2: spawn("fly" if k!=1 else "rat",729 if a>1000 else 1225)
        if room.danger==3: spawn("crusher" if k!=4 else "boar",390 if a>1000 else 1590)
    if is_instance_valid(air): air.queue_free()
    air=Air.new()
    air.z_index=11
    air.g=self
    world.add_child(air)
    player.art.has_blade=has("blade")
    player.art.step(0.01,Vector2.ZERO,true,player.facing)
    _find_near()

func _cleared()->bool:
    var b:String=["","car","knight","knight","bird","whale","fish","beast","",""][room.region]
    return b in s.cleansed

func _scenery(biome:String,key:int)->void:
    var script:Script=Ruins
    if biome not in ["shelter","city","chapel","ship"]:
        script=load("res://art/vistas.gd")
    for idx in 3:
        var node=script.new()
        node.biome=biome
        node.layer=idx
        node.variation=absi(key)
        if room.id in ["7-5","7-7","7-15","7-12"]: node.variation=40+["7-5","7-7","7-15","7-12"].find(room.id)
        if script==Ruins:
            node.lit=has("lit")
            node.set_meta("id",room.id)
        stage.add_child(node)
        layers.append(node)

func _layout()->void:
    var id:String=room.id
    var config:int=room.layout
    var flip:bool=config%2==1
    var ox:=1120.0 if flip else 785.0
    var dir:=1 if flip else -1
    var ground:=906.0
    var gate_height:=516.0
    var up_x:=ox
    var down_x:=1020 if flip else 904
    if id=="1-1":
        _ledge(395,718,325)
        _ledge(90,535,242)
        _ledge(1230,751,242)
    elif id=="1-3":
        up_x=967
        gate_height=701
        _ledge(812,gate_height,310,true)
        _ledge(8,gate_height,325,true)
        down_x=477
    elif id=="1-7":
        _ledge(1580,699,332,true)
        _ledge(416,713,342)
        _ledge(660,517,277)
        up_x=789
    elif room.needs.get("up","")=="wall":
        var right:=not flip
        up_x=1784 if right else 136
        gate_height=339
        _ledge(1616 if right else -10,339,314)
        _ledge(890,695,278)
        _ledge(1190 if right else 530,528,280)
    elif room.exits.has("up") and id in ["1-12","1-23","2-9","3-4","3-13","3-19","3-AB12","4-20","4-28","4-33","5-3","5-9","5-12","5-18","6-1","6-4","6-7","6-31","7-4","7-10","7-15"]:
        up_x=693 if flip else 1227
        gate_height=330
        _ledge((1384 if flip else 536)-145,725,290)
        _ledge(808,523,304)
        _ledge(up_x-142,330,284)
        if config%3==0:_ledge((468 if flip else 1450)-109,712,218)
    elif room.boss!="" or room.danger==4:
        up_x=960
        if room.exits.has("up"):
            _ledge(433,720,307)
            _ledge(795,517,330)
            _ledge(1180,720,307)
    else:
        if room.exits.has("up"):
            var x1:=ox+dir*351
            _ledge(x1-152,716,303)
            _ledge(ox-155,gate_height,310)
            if config in [3,6,8]:
                _ledge(ox-dir*325-124,717,248)
        if not room.exits.has("up") or config in [4,6]:
            var base:=370+config*14 if flip else 1500-config*14
            _ledge(base-175,723,350)
            _ledge(base-165+dir*350,534,330)
            if config in [1,5,8,9]: _ledge(base-120+dir*674,358,278)
        if config in [4,6,7,8,9] and room.danger>=1:
            hazards.append(Vector2(713 if flip else 1154,906))
    for which in room.exits:
        var q:Vector2
        match which:
            "left": q=Vector2(94,701 if id=="1-3" else ground)
            "right": q=Vector2(1826,699 if id=="1-7" else ground)
            "up": q=Vector2(up_x,gate_height)
            "down": q=Vector2(down_x,ground)
        doors[which]=q
    _ledge(-80,ground,2080,false,210)

func _ledge(x:float,y:float,width:float,seal:=false,h:=54.0)->void:
    var platform:=Rect2(x,y,width,h)
    platforms.append(platform)
    if seal: seals.append(platform)

func _place_loot()->void:
    loot.clear()
    if room.boss!="" and not has(room.boss): return
    for i in room.rewards.size():
        var id:String=room.rewards[i]
        var key:String=room.id+"."+str(i)
        if s.taken.has(key):continue
        if room.special=="gift" and i==room.rewards.size()-1:continue
        var at:=Vector2(654+i*246,906)
        if room.id=="1-1": at=Vector2(208,535)
        elif room.id=="1-7":at=Vector2(1100,906)
        elif room.id=="1-4":at=Vector2(762,534)
        elif room.id=="1-5":at=Vector2(1058,358)
        elif room.boss!="":at=Vector2(1080,906)
        elif platforms.size()>1:
            var plat:Rect2=platforms[(i+1)%(permanent_count-1)]
            at=Vector2(plat.get_center().x,plat.position.y)
            if i>=permanent_count-1:at=Vector2(471,906)
        loot.append({"id":id,"pos":at,"key":key})

func _actors()->void:
    for entry in residents:
        if is_instance_valid(entry.node):entry.node.queue_free()
    residents.clear()
    var who:String=room.npc
    if _cleared() and room.special!="gift":who=""
    if _cleared() and room.special=="gift" and s.taken.has(room.id+"."+str(room.rewards.size()-1)):who=""
    if who=="aco" and has("leaving"):who=""
    if room.id=="1-8" and has("car") and not _cleared():
        _actor("aco",Vector2(776,906))
        who="little"
    if room.id=="1-21" and not has("car"):
        _actor("aco",Vector2(538,906),"hurt")
    if who!="":
        var x:=671 if room.id!="1-8" else 1102
        _actor(who,Vector2(x,906))
    if room.boss in AllBoss and has(room.boss) and room.boss not in s.cleansed:
        _actor(Progress.SOULS[room.boss] if room.boss!="car" else "旧车灯",Vector2(900,906))
    if room.id=="ship" and has("beast"):
        for i in s.cleansed.size():
            _actor(Progress.SOULS[s.cleansed[i]],Vector2([345,541,736,1124,1482,1674][i],906))
        if "car" in s.cleansed:_actor("little",Vector2(240,906))

func _actor(who:String,at:Vector2,mood:="")->void:
    var node=load("res://art/resident.gd").new()
    node.who=who
    node.mood=mood
    node.position=at
    stage.add_child(node)
    residents.append({"who":who,"node":node,"pos":at})

func _return_music()->void:
    var id:String=room.bg
    if room.danger==4 and not has("clear:"+room.id) and not _cleared():id="battle"
    elif id=="castle":id="forest"
    elif id=="ship":id="dawn"
    elif room.danger>=2 and id=="city":id="depths"
    audio.play_music(id)

func locked(side:String)->bool:
    if room.id=="1-1" and not has("breach"):return true
    if room.id=="1-3" and side in ["up","left"] and not has("short"):return true
    if room.id=="1-21" and not has("car") and side!="up" and side!="down":
        return true
    return not has(room.needs.get(side,"")) if room.needs.has(side) else false

func soul_barrier(plat:Rect2)->bool:
    return plat in seals and not has(room.id+":wall:"+str(int(plat.position.x)))

func break_seal(plat:Rect2)->void:
    p.mark(room.id+":wall:"+str(int(plat.position.x)))
    fx(plat.get_center(),Color("89ecff"),29)
    audio.sfx("break")
    terrain.queue_redraw()
    shake=4.8

func bump_seal()->void:
    if sealed_timer>0:return
    sealed_timer=1.4
    tip("光纹把你弹了回来。去右边的教堂看看。")
    audio.sfx("wall")
    shake=4

func _find_near()->void:
    near={}
    var closest:=1000000.0
    var choices:Array=[]
    for item in loot:
        choices.append({"tag":"pickup","data":item,"pos":item.pos,"msg":p.title(item.id)})
    if room.rest: choices.append({"tag":"rest","pos":lamp,"msg":"休息与存档"})
    for a in residents:
        if a.who=="aco" and room.id=="1-21" and boss:continue
        var label:String={"aco":"阿草","little":"小阿草"}.get(a.who,a.who)
        if a.who=="aco" and room.id=="1-21":label="护住阿草"
        if room.boss in AllBoss and has(room.boss) and has("beast"): label="净化与告别"
        choices.append({"tag":"talk","pos":a.pos,"msg":label,"data":a.who})
    for side in doors:
        var label:String=atlas.rooms[room.exits[side]].name
        if locked(side):
            label="需"+p.title(room.needs.get(side,"blade"))
            if room.id=="1-1":label="裂门 · J 挥击" if has("blade") else "裂门 · 回头寻找微光"
        elif danger_lock:label="击退敌人后开放"
        elif room.needs.get(side,"") in SKILL_SIGN and not has("open:"+_door_key(side)):
            var key:String=room.needs[side]
            if (key=="cat" and not player.cat) or (key!="cat" and (key!=recent_gate or gate_time<=0)):
                label=SKILL_SIGN[key]+" · "+label
        elif side=="up": label="向上　"+label
        elif side=="down": label="向下　"+label
        choices.append({"tag":"door","pos":doors[side],"msg":label,"data":side})
    for q in choices:
        var dx:=absf(player.position.x-q.pos.x)
        var dy:=absf(player.position.y-q.pos.y)
        var range_x:=128 if q.tag=="door" else 148
        if dy>93 or dx>range_x:continue
        var dis:=dx+dy+(54 if q.tag=="door" and dx>15 else 0)
        if dis<closest: 
            near=q
            closest=dis
    prompt="" if near.is_empty() else near.msg

func _pass(side:String)->void:
    if danger_lock: tip("封锁中　·　先击退敌人");return
    var key:String=room.needs.get(side,"")
    if locked(side):
        if room.id=="1-1":tip("用残剑击碎裂门" if has("blade") else "门太重了。左上方似乎有什么在发光。")
        elif room.id=="ship" and side=="up" and has("beast"):tip(p.goal(),4.5)
        elif room.id=="1-3" and has("soul"):tip("先去教堂深处看看小阿草。")
        elif room.id=="1-21" and not has("car"):tip("先护住阿草！")
        else:tip("还需要　"+p.title(key))
        return
    if key=="cat" and not player.cat:tip("按 N 变成白猫，穿过狭口");return
    if key in ["song","dream","slam","dash","swim","moonstep"] and (key!=recent_gate or gate_time<=0) and not has("open:"+_door_key(side)):
        tip("唤醒通路　"+{"song":"Z 唱歌","dream":"U 梦剑","slam":"跳起按 H 下砸","dash":"Shift 冲刺","swim":"Shift 水中冲刺","moonstep":"Q 碎月"}[key])
        return
    p.mark("open:"+_door_key(side))
    var dest:String=room.exits[side]
    audio.sfx("door")
    enter_room(dest,Returns[side])

func _door_key(side:String)->String:
    var ids:=[room.id,room.exits[side]]
    ids.sort()
    return ids[0]+"/"+ids[1]

func enter_room(id:String,entry:String)->void:
    _build_room(id,entry)

func pit()->void:
    damage(1,player.position)
    player.reset(Vector2(951,906))

func _scene_tick(dt:float)->void:
    room_clock+=dt
    sealed_timer-=dt
    fade=maxf(0,fade-dt)
    shake=move_toward(shake,0.0,48*dt)
    world.position=Vector2(randf_range(-shake,shake),randf_range(-shake,shake))
    if not layers.is_empty():
        layers[1].position.x=(960-player.position.x)*.018
        layers[2].position.x=(960-player.position.x)*.039
    for a in residents:
        a.node.facing=-1 if player.position.x<a.pos.x and a.node.mood!="hurt" else 1
    if not hazards.is_empty() and player.position.y>884:
        for spot in hazards:
            if absf(spot.x-player.position.x)<87:
                damage(1,spot)
    if room.id=="1-1" and has("blade") and not has("breach") and player.art.cut>0 and player.facing>0 and player.position.x>1626 and player.position.y>788:
        p.mark("breach")
        audio.sfx("break")
        fx(Vector2(1820,828),Color("ffd9a7"),30)
        shake=8.0
    for sp in sparks:
        sp[0]+=sp[1]*dt
        sp[1].y+=386*dt
        sp[3]-=dt
    sparks=sparks.filter(func(sp): return sp[3]>0)
    for a in orbs:a[3]-=dt
    orbs=orbs.filter(func(a):return a[3]>0)
    air.queue_redraw()
