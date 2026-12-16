extends RefCounted
# Mechanics use preselected safe rooms. After placement all movement is simulated at 60 Hz.
const Session:=preload("res://world/session.gd")
var g
var issues:Array[String]=[]
var idle:Dictionary
var checked:=0
func check(t:bool,what:String)->void:
    checked+=1
    if not t:issues.append(what+" @ "+g.room.id+" "+str(g.player.position))
func tick(action:Dictionary={},n:=1)->void:
    var pad:=idle.duplicate()
    pad.merge(action,true)
    for i in n:
        if g.mode=="play":g.play_tick(1./60.,pad)
func place(id:String,x:float,y:=906.)->void:
    g.mode="play"
    g._build_room(id)
    g.player.reset(Vector2(x,y))
    g._find_near()
func jump_height(long:bool)->float:
    place("1-1",935)
    tick({"jump":true,"jump_hold":true})
    var h:=0.
    for i in 65:
        tick({"jump_hold":long})
        h=maxf(h,906-g.player.position.y)
    return h
func run()->Array[String]:
    var tree:=Engine.get_main_loop() as SceneTree
    g=Session.new()
    g.sandbox=true
    g.store=preload("res://core/save_store.gd").new("user://tests/no_slots")
    tree.root.add_child(g)
    g.set_physics_process(false)
    idle=g.keys.gamepad()
    for k in idle:idle[k]=false
    idle.x=0.
    g.begin(1)
    g.next_line(true)
    place("1-1",1770)
    tick({"attack":true,"x":1.})
    tick({"interact":true})
    check(g.s.room=="1-1" and not g.has("breach"),"unarmed")
    var small:=jump_height(false)
    var high:=jump_height(true)
    check(small<150 and small>50 and high>230 and high<280,"tap / hold")
    tick({"x":1.},10)
    var vx:float=g.player.vel.x
    tick({},6)
    check(vx>480 and g.player.vel.x==0,"start / stop")
    tick({"jump":true,"jump_hold":true,"x":1.})
    tick({"jump_hold":true,"x":-1.},10)
    check(g.player.vel.x< -300,"air direction")
    print("WALK jump=",small,"/",high," speed=",vx," after 6 ticks=0, air reversal=",g.player.vel.x)
    place("1-6",681,808)
    tick({},110)
    var expected:=808.-255.*(1-cos(1.47*110/60.))
    check(absf(g.player.position.y-expected)<.1 and g.player.grounded,"lift follows")
    place("1-10",1270,696)
    tick({},50)
    check(g.player.position.y>696,"crumbles")
    tick({},159)
    check(g.platforms[g.mechanisms.index].position.y==696,"restores")
    await tree.process_frame
    place("4-14",1760)
    g.p.mark("wall")
    tick({"x":1.,"up":true,"jump_hold":true,"jump":true})
    tick({"x":1.,"up":true,"jump_hold":true},107)
    check(g.player.position.y<300 and g.room.id=="4-14","wall climb")
    tick({},44)
    check(g.player.position.y==339 and g.near.get("data")=="up","wall landing")
    tick({"interact":true})
    check(g.room.id=="4-20","enter tower")
    place("3-17",800)
    g.p.mark("song")
    tick({"song":true})
    check(g.mechanisms.opened,"song opens flowers")
    place("3-17",800)
    check(g.mechanisms.opened,"song persists")
    place("5-22",1826)
    g.p.mark("cat")
    tick({"interact":true})
    check(g.room.id=="5-22","human too tall")
    tick({"cat":true})
    tick({"interact":true})
    check(g.room.id=="5-3","cat passage")
    place("6-11",904)
    g.p.mark("dive")
    g.p.mark("slam")
    tick({"jump":true,"jump_hold":true})
    tick({"jump_hold":true},15)
    check(g.player.position.y<768 and g.player.diving,"swim upwards")
    tick({"slam":true})
    print("SWIM slam speed=",g.player.vel.y," lift height=",expected)
    check(g.player.vel.y==1740,"slam ignores normal water drag")
    tick({},12)
    check(g.recent_gate=="slam" and g.player.position.y==906,"down smash")
    tick({"interact":true})
    check(g.room.id=="6-12","sunken hold")
    place("1-15",961)
    check(g.danger_lock and g.wave==1,"first wave")
    for e in g.enemies.duplicate():g.strike(e,e.hp,false)
    check(g.wave==2 and g.danger_lock,"second wave")
    g.player.invul=0
    g.damage(99,Vector2.ZERO)
    check(g.mode=="dead","wave knockout")
    g.revive()
    place("1-15",961)
    check(g.wave==1 and not g.has("clear:1-15"),"restart wave")
    for w in 2:
        for e in g.enemies.duplicate():g.strike(e,e.hp,false)
    var old:int=g.s.gold
    place("1-15",961)
    check(g.enemies.is_empty() and not g.danger_lock and g.s.gold==old,"wave no repeat")
    print("TRAVERSAL checks=",checked," failures=",issues.size())
    g.free()
    await tree.create_timer(.4).timeout
    return issues
