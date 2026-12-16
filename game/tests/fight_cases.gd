extends RefCounted

# Deterministic 60 Hz combat smoke tests. Only the setup chooses a room and loadout.
# Inside combat, movement, attacks, reactions, energy, healing and death are live.
# The driver reads enemy state and hero cooldowns; this is NOT a human difficulty test.
const Session = preload("res://world/session.gd")
const DT := 1.0/60.0
const LIMIT := 60*90
const LATE := {"3-28":"knight","4-37":"bird","5-24":"whale","6-30":"fish","7-24":"beast","final":"evil"}
var g
var errors:Array[String]=[]
var idle:Dictionary={}
var ticks:=0
var heals_seen:=0

func check(condition:bool,message:String)->bool:
    if not condition:errors.append(message)
    return condition

func step(input:Dictionary={})->void:
    if g.mode!="play":return
    while g.hitstop>0:
        g.hitstop-=DT
        ticks+=1
    var pad:=idle.duplicate()
    pad.merge(input,true)
    g.play_tick(DT,pad)
    ticks+=1

func move_to(x:float)->void:
    for i in 220:
        var distance:float=x-g.player.position.x
        if absf(distance)<20:break
        step({"x":signf(distance)})
    for i in 36:step()

func enter_car()->bool:
    if not check(g.room.id=="1-19","Wrong camp before rescue attempt"):return false
    move_to(g.doors.down.x)
    step({"interact":true})
    if not check(g.room.id=="1-21" and g.boss==null,"Approach A-Cao from berth"):return false
    move_to(538)
    for i in 2:
        if g.player.position.y>900:break
        step({"down":true,"jump":true})
        for j in 35:step()
    if not check(g.near.get("data")=="aco" and not g.has("car"),"A-Cao reachable and not already rescued"):return false
    step({"interact":true})
    if not check(g.mode=="dialogue" and g.after=="defend","Rescue prompt"):return false
    g.next_line(true)
    return check(g.boss!=null and g.boss.kind=="car" and g.boss.hp==g.boss.max_hp and g.danger_lock,"First or retry rescue must begin at full enemy HP")

func response(e)->Dictionary:
    var h=g.player
    var delta:Vector2=e.center()-h.origin()
    var d:=absf(delta.x)
    var axis:=signf(delta.x) if d>100 or h.facing*delta.x < -5 else 0.0
    var attack:bool=delta.length()<e.hit_radius+146 and h.attack_cd<=DT and h.stagger<=DT
    var jump:=false
    var drop:bool=h.grounded and h.position.y<900 and delta.y>125
    var urgent:bool=g.can_heal() and h.grounded and h.position.y>900
    if e.is_boss and e.kind!="car":
        # Before committing to a third consecutive hit, take the first safe
        # opening for a heal. Do not start casting on a live ground marker.
        if g.counter_left<=0 and urgent and (e.state in ["rest","shift","appear","pursue"] or h.heal_timer>0):
            return {"heal":true}
        if g.pressure>=2 and (not h.grounded or g.s.hp<g.s.max_hp):
            attack=false
    if g.counter_left>0 and g.counter_left<.32 and absf(h.position.x-g.counter_x)<g.COUNTER_RANGE:
        return {"jump":h.grounded,"jump_hold":true,"x":axis,"attack":attack,"down":not h.grounded and delta.y>105}
    elif h.heal_timer>0 or (urgent and e.state in ["rest","shift","appear"] and e.duration-e.elapsed>.82):
        return {"heal":true}
    if e.move_id in ["rush","crush","exit","return","surge","lance","pounce","ring"]:
        if e.state=="windup" and e.duration-e.elapsed<=.15 and d<350:jump=true
        if e.state=="attack" and d<380 and e.elapsed<e.duration*.7:jump=true
    elif e.move_id=="gap" and e.state in ["windup","attack"]:
        var dx:float=e.gap_x-h.position.x
        axis=signf(dx) if absf(dx)>28 else 0.0
    elif e.move_id=="drop" and e.state=="attack" and e.ratio()>.44:jump=true
    var down:bool=not h.grounded and delta.y>105
    var up:bool=delta.y < -106
    var press:bool=h.grounded and jump
    if drop:return {"down":true,"jump":true}
    return {"x":axis,"jump":press,"jump_hold":jump or not h.grounded,"attack":attack,"up":up,"down":down}

func fight(kind:String)->void:
    if not check(g.mode=="play" and g.enemies.size()==1 and g.enemies[0].kind==kind,"Wrong target "+kind):return
    var e=g.enemies[0]
    var start:=ticks
    var first_phase:=false
    var second_phase:=false
    var attacks:=0
    var jumps:=0
    var lost:=0
    var heals:=0
    var low:int=g.s.hp
    var hits:=0
    var reward:int=g.s.gold
    var initial_hp:int=g.s.hp
    var phase_attacks:Dictionary={}
    var counters:=0
    var safe:=0
    for i in LIMIT:
        if g.mode!="play" or e.dead:break
        var pad:=response(e)
        if pad.get("attack",false):attacks+=1
        if pad.get("jump",false) and not pad.get("down",false):jumps+=1
        if e.phase_index()==1:first_phase=true
        else:second_phase=true
        if e.state=="attack":phase_attacks[e.move_id]=true
        var hp:int=g.s.hp
        var enemy_hp:int=e.hp
        var mp:float=g.s.energy
        var c:float=g.counter_left
        step(pad)
        if c>0 and g.counter_left<=0 and not e.dead:
            counters+=1
            if g.player.position.y<=792 or absf(g.player.position.x-g.counter_x)>=g.COUNTER_RANGE:safe+=1
        if e.hp<enemy_hp:hits+=1
        if g.s.hp<hp:lost+=hp-g.s.hp
        if g.s.hp>hp and not e.dead:
            heals+=1
            heals_seen+=1
            check(is_equal_approx(g.s.energy,mp-30.0),"Normal heal must debit 30 MP")
        low=mini(low,g.s.hp)
    print("FIGHT %s won=%s ticks=%d power=%d initial=%d lost=%d min=%d healed=%d attacks=%d hits=%d jumps=%d hp_left=%d avoided=%d/%d moves=%s" % [kind,e.dead,ticks-start,g.s.power,initial_hp,lost,low,heals,attacks,hits,jumps,e.hp,safe,counters,phase_attacks.keys()])
    if kind in ["rat","moto","car"]:
        check(counters==0 and not g.has("saw_counter"),"Early enemies should not counter "+kind)
    else:
        check(counters>0 and safe>0 and g.has("saw_counter"),"Did not evade a ground counter "+kind)
    check(g.s.hp>0 and e.dead and g.enemies.is_empty() and g.s.gold>reward,"Defeat by real inputs "+kind)
    check(first_phase and (not e.is_boss or second_phase),"Phase transition "+kind)
    check(hits>0 and hits<=attacks and g.s.energy>0,"Melee feedback "+kind)
    if kind=="rat":
        check(hits==3 and is_equal_approx(g.s.energy,45.0),"Blue charm: 3 hits should give 45 MP")
    else:
        check(g.has(kind) and not g.danger_lock and g.mode=="dialogue","Boss reward "+kind)
        if g.mode=="dialogue":g.next_line(true)

func rescue()->void:
    g.enter_room("1-19","rest")
    step({"interact":true})
    if not check(g.mode=="rest" and g.s.camp=="1-19","Berth lamp"):return
    g.close_menu()
    var ore:int=g.s.ore
    var gold:int=g.s.gold
    if not enter_car():return
    check(g.has("rescue_shard") and g.s.ore==ore+1,"First shard")
    var before:=ticks
    for i in LIMIT:
        if g.mode!="play":break
        step()
    if not check(g.mode=="dead" and not g.has("car") and not g.has("map") and g.s.deaths==1,"Idle death should not rescue"):return
    g.revive()
    check(g.s.hp==5 and g.s.energy==0 and g.s.gold==gold and g.gear(1),"Respawn retains money and equipped gear, no energy")
    print("FIGHT car idle death ticks=",ticks-before," camp=",g.s.room," shard=",g.s.ore-ore)
    if not enter_car():return
    if not check(g.s.ore==ore+1 and not g.has("dash") and not g.has("double") and g.s.power==1 and g.s.max_hp==5,"Retry should not award another shard or late skills"):return
    fight("car")
    check(g.has("fire") and not g.has("lit") and not g.has("map") and g.s.ore==ore+1,"Return to chapel still required")

func run()->Array[String]:
    var tree:=Engine.get_main_loop() as SceneTree
    g=Session.new()
    g.sandbox=true
    g.store=preload("res://core/save_store.gd").new("user://tests/fight-"+str(Time.get_ticks_usec()))
    tree.root.add_child(g)
    g.set_physics_process(false)
    idle=g.keys.gamepad()
    for k in idle:idle[k]=false
    idle.x=0.0
    g.begin(1)
    g.next_line(true)
    g.p.gain("blade","1-1.0")
    g.p.gain("c1","1-4.0")
    g.p.toggle(1)
    g.p.gain("soul","1-7.0")
    g.enter_room("1-5","left")
    fight("rat")
    await tree.process_frame
    g.enter_room("1-17","left")
    fight("moto")
    await tree.process_frame
    rescue()
    await tree.process_frame
    # Compare the initial attack strength with a +2 upgrade. These are isolated
    # arena starts, not a claim that a fresh character can bypass the map gates.
    for power in [1,3]:
        for id in LATE:
            g.begin(1)
            g.next_line(true)
            g.p.gain("blade","1-1.0")
            g.s.power=power
            if id=="6-30":g.p.gain("dive","6-3.0")
            g.enter_room(id,"left")
            if g.mode=="dialogue":g.next_line(true)
            fight(LATE[id])
            await tree.process_frame
    check(heals_seen>0,"No healing observed")
    print("FIGHT heals=",heals_seen," checks_failed=",errors.size())
    g.free()
    await tree.create_timer(.4).timeout
    return errors
