extends RefCounted

# Integration route, not a platforming bot. Only the hero's position is moved by
# the harness. Damage goes through strike()/hurt() and the real defeat signals.
# Every gate, pickup, conversation and rest uses the same play_tick as gameplay.
const Session = preload("res://world/session.gd")
const DT := 1.0/60.0
const TARGETS := [
    "1-3", "1-6", "1-7", "1-8", "1-2", "1-4", "1-3", "1-9", "1-17",
    "1-19", "1-21", "1-8", "2-13", "3-3", "3-17", "3-28", "ship",
    "5-22", "5-25", "5-24", "6-3", "6-11", "6-13", "6-31", "6-30",
    "4-9", "4-34", "4-34b", "4-37", "7-2", "7-5", "7-7", "7-15",
    "7-14", "7-12", "7-24",
]
const VISIT_AGAIN := ["1-21","3-28","4-37","5-24","6-30","7-24"]
const FIRST_BOSS := {"car":"1-21","knight":"3-28","bird":"4-37","whale":"5-24","fish":"6-30","beast":"7-24"}
const EXPECT := {
    "1-3":["blade"], "1-7":["soul"], "1-8":["short"], "1-4":["c1"],
    "1-9":["leaving","shop"], "1-17":["moto"], "1-21":["car","fire"],
    "2-13":["light","shadow"], "3-3":["dash"], "3-17":["song"],
    "3-28":["knight","ship_open"], "ship":["sky","double"],
    "5-22":["cat"], "5-25":["ice"], "5-24":["whale"],
    "6-3":["dive"], "6-11":["slam"], "6-13":["arc"], "6-31":["swim"], "6-30":["fish"],
    "4-9":["wall"], "4-34":["moonstep"], "4-34b":["chain"], "4-37":["bird","four"],
    "7-2":["dream"], "7-5":["memory1"], "7-7":["memory2"], "7-15":["memory3"],
    "7-12":["memory4","memories"], "7-24":["beast"], "final":["evil"],
}
var g
var errors:Array[String]=[]
var checks:=0
var used:Dictionary={}
var covered:Dictionary={}
var crossed:=0
var kills:=0
var boss_order:Array=[]
var visited:Dictionary={}
var base_pad:Dictionary={}
var fatal:=false

func _check(ok:bool, detail:String, stop:=true)->bool:
    checks+=1
    if not ok:
        errors.append("%s (%s) %s" % [g.s.room,g.mode,detail])
        if stop: fatal=true
    return ok

func _step(action:Dictionary)->void:
    var pad:=base_pad.duplicate()
    pad.merge(action,true)
    g.play_tick(DT,pad)

func _next()->void:
    if g.mode=="dialogue":g.next_line(true)
    if g.mode=="shop":g.close_menu()

func _at(pt:Vector2,tag:String)->bool:
    g.player.position=pt
    g._find_near()
    return _check(g.near.get("tag","")==tag,"Expected %s at %s, got %s" % [tag,pt,g.near])

func _speak(who:String)->void:
    for person in g.residents:
        if person.who!=who:continue
        if not _at(person.pos,"talk"):return
        _step({"interact":true})
        if not _check(g.mode=="dialogue","No conversation with "+who):return
        _next()
        return
    _check(false,"Missing resident "+who)

func _fight()->void:
    var total:=0
    while not g.enemies.is_empty() and total<15:
        total+=1
        var e=g.enemies.front()
        var kind:String=e.kind
        var gold:int=g.s.gold
        if e==g.boss:
            if not _check(g.danger_lock and not g.has(kind),"Arena open before "+kind):return
            boss_order.append(kind)
        if e.is_boss:
            if kind=="evil":_check(e.title()=="纳福兽","Final phase I title",false)
            g.strike(e,ceili(e.max_hp*.5),false)
            _check(e.phase_index()==2 and not g.has(kind),"No second phase "+kind,false)
            if kind=="evil":_check(e.title()=="恶意聚集体","Final phase II title",false)
        g.strike(e,e.hp,false)
        if not _check(e.dead and e not in g.enemies and g.s.gold>gold,"No defeat reward "+kind):return
        kills+=1
        if kind==g.room.boss:
            if not _check(g.has(kind) and not g.danger_lock and g.mode=="dialogue","Victory sequence missing "+kind):return
            _next()
        if g.mode=="end":return
    _check(g.enemies.is_empty() and not g.danger_lock,"Arena still locked")

func _collect()->void:
    for item in g.loot.duplicate():
        var valid:=false
        for platform:Rect2 in g.platforms:
            if absf(platform.position.y-item.pos.y)<2 and item.pos.x>=platform.position.x and item.pos.x<=platform.end.x:
                valid=true
        _check(valid,"Pickup not on platform: %s at %s"%[item.id,item.pos],false)
        if not _at(item.pos,"pickup"):return
        if item.id.begins_with("memory"):
            _step({"dream":true})
            if not g.s.taken.has(item.key):_step({"interact":true})
        else:_step({"interact":true})
        if not _check(g.s.taken.has(item.key),"Cannot take "+item.key+" "+item.id):return
        _next()
    if g.room.special=="gift" and g.s.room not in visited:
        _speak(g.room.npc)
    for i in g.room.rewards.size():
        _check(g.s.taken.has(g.s.room+"."+str(i)),"Missing reward "+g.room.rewards[i],false)

func _visit()->void:
    _next()
    var id:String=g.s.room
    if id=="1-21" and not g.has("car"):
        if not _check(not g.boss and g.locked("left") and g.locked("right"),"Must protect A-Cao before fighting"):return
        _speak("aco")
        if not _check(g.boss!=null and g.boss.kind=="car","Protection did not trigger car"):return
    _fight()
    if fatal or g.mode=="end":return
    _collect()
    if fatal:return
    if id=="1-1" and id not in visited:
        if not _check(g.locked("right"),"Can walk through unbroken gate"):return
        g.player.position=Vector2(1720,906)
        _step({"x":1.,"attack":true})
        if not _check(g.has("breach") and not g.locked("right"),"Cracked door won't break"):return
    if id=="1-3" and not g.has("soul"):
        _speak("aco")
    if id=="1-8" and g.has("car") and not g.has("lit"):
        _check(not g.has("map") and g.locked("down"),"Early map or silver desert access",false)
        _speak("aco")
        if not _check(g.has("map") and g.has("lit") and not g.locked("down"),"Lamp or map not granted"):return
    if g.room.rest and id not in visited:
        if not _at(g.lamp,"rest"):return
        _step({"interact":true})
        if not _check(g.mode=="rest" and id in g.s.ways,"Rest missing from travel menu"):return
        g.close_menu()
    if id=="1-19" and not g.has("ship_open"):_check(g.locked("up"),"Early ship access",false)
    if id=="ship" and not g.has("ready"):_check(g.locked("up"),"Early finale access",false)
    if id=="7-14" and not g.has("memory4"):_check(g.locked("down"),"Early access to beast",false)
    if id=="1-2" and not g.has("four"):_check(g.locked("down"),"Early seasons access",false)
    if g.room.danger==4:_check(g.has("clear:"+id),"Missing two-wave clear flag",false)
    if id not in visited and id in EXPECT:
        for flag in EXPECT[id]:
            if not _check(g.has(flag),"Missing "+flag):return
    visited[id]=true

func _cross(side:String)->void:
    var direction:String=g.s.room+"/"+side
    var dest:String=g.room.exits[side]
    var key:String=g.room.needs.get(side,"")
    if not _check(not g.locked(side),"Locked "+side+" -> "+dest+" needs "+key):return
    var pt:Vector2=g.doors[side]
    g.player.reset(pt)
    if key=="slam":
        _step({"jump":true,"jump_hold":true})
        _step({"slam":true})
        for i in 5:
            if g.player.grounded:break
            _step({})
    elif key in ["moonstep","dash","swim","cat","dream","song"]:
        var action:String={"moonstep":"moon","swim":"dash"}.get(key,key)
        _step({action:true})
    if not _at(pt,"door"):return
    if not _check(g.near.data==side,"Unexpected door target"):return
    _step({"interact":true})
    if not _check(g.s.room==dest,"%s needs '%s', expected %s, got %s / %s" % [side,key,dest,g.recent_gate,g.toast_line]):return
    used[key]=used.get(key,0)+1
    covered[direction]=true
    crossed+=1
    _visit()

func _go(to:String)->void:
    if fatal:return
    var start:String=g.s.room
    var pending:=[start]
    var paths:={start:[]}
    while not pending.is_empty() and to not in paths:
        var here:String=pending.pop_front()
        var room:Dictionary=g.atlas.rooms[here]
        for side in room.exits:
            var target:String=room.exits[side]
            if target in paths:continue
            if side in room.needs and not g.has(room.needs[side]):continue
            paths[target]=paths[here]+[side]
            pending.append(target)
    if not _check(paths.has(to),"No path to "+to):return
    for side in paths[to]:
        _cross(side)
        if fatal:return
    _check(g.s.room==to,"Did not reach "+to)

func run()->Array[String]:
    var tree:=Engine.get_main_loop() as SceneTree
    g=Session.new()
    g.sandbox=true
    g.store=preload("res://core/save_store.gd").new("user://tests/journey-"+str(Time.get_ticks_usec()))
    tree.root.add_child(g)
    g.set_physics_process(false)
    base_pad=g.keys.gamepad()
    for key in base_pad:base_pad[key]=false
    base_pad.x=0.0
    g.choose()
    g.choose()
    if _check(g.mode=="dialogue" and g.s.room=="1-1","Intro missing"):_visit()
    for to in TARGETS:
        if fatal:break
        _go(to)
        if to in ["1-8","1-21","3-28","ship","5-24","6-30","4-37","7-24"]:
            print("JOURNEY ",g.s.room," bosses=",boss_order," lamps=",g.s.ways.size()," items=",g.s.taken.size())
        await tree.process_frame
    if not fatal:
        for id in g.atlas.rooms:
            if id=="final" or id in visited:continue
            _go(id)
            if fatal:break
            await tree.process_frame
    if not fatal:
        _check(g.s.charms.size()==30 and g.s.notes.size()==22 and g.s.forms.size()==5,"Incomplete inventory",false)
        _check(g.s.ways.size()==21,"Unvisited rest room",false)
        # Use both sides of every passage while the zones are occupied.
        # The last encounter goes straight to the credits and has no playable return.
        for id in g.atlas.rooms:
            if id=="final" or fatal:break
            for side in g.atlas.rooms[id].exits:
                if g.atlas.rooms[id].exits[side]=="final" or id+"/"+side in covered:continue
                _go(id)
                if fatal:break
                _cross(side)
                if fatal:break
            await tree.process_frame
    if not fatal:
        var count:=0
        for id in VISIT_AGAIN:
            _go(id)
            if fatal:break
            var k:String=g.room.boss
            if not _check(FIRST_BOSS.get(k)==id and not g.boss and k not in g.s.cleansed,"Invalid second visit"):break
            _speak("旧车灯" if k=="car" else g.Progress.SOULS[k])
            count+=1
            if not _check(k in g.s.cleansed and count==g.s.cleansed.size() and g.has("ready")== (count==6),"Incorrect evacuation "+k):break
            await tree.process_frame
    if not fatal:
        _go("ship")
        var aboard:=[]
        for a in g.residents:aboard.append(a.who)
        for k in FIRST_BOSS:
            _check(g.Progress.SOULS[k] in aboard,"Not on airship: "+k,false)
        _check("little" in aboard,"Missing younger guardian on airship",false)
        if _at(g.lamp,"rest"):
            _step({"interact":true})
            g.cursor=1
            g.choose()
            if _check(g.mode=="travel" and "1-8" in g.s.ways,"Cannot travel from airship"):
                g.cursor=g.s.ways.find("1-8")
                g.choose()
                _check(g.s.room=="1-8" and g.residents.is_empty(),"Evacuated guardians still at chapel",false)
                _go("ship")
        _go("final")
        for id in g.atlas.rooms:
            if id=="final":continue
            for side in g.atlas.rooms[id].exits:
                _check(id+"/"+side in covered,"Unvisited door "+id+"/"+side,false)
        _check(g.mode=="end" and g.has("evil"),"Missing ending",false)
        _check(g.s.visited.size()==g.atlas.rooms.size(),"Not all rooms visited",false)
        _check(boss_order==["moto","car","knight","whale","fish","bird","beast","evil"],"Unexpected boss order",false)
    print("JOURNEY visited=",g.s.visited.size()," crossings=",crossed," unique directions=",covered.size()," requirements=",used," kills=",kills," bosses=",boss_order," items=",g.s.taken.size()," lamps=",g.s.ways.size()," cleansed=",g.s.cleansed," mode=",g.mode," checks=",checks," failures=",errors.size())
    g.free()
    await tree.create_timer(.34).timeout
    return errors
