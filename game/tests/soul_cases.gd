extends RefCounted

# Loads and money are explicit fixtures. Combat runs through the session's
# normal input dictionary, not by changing a target's hit points.
const Session=preload("res://world/session.gd")
const DT:=1.0/60.0
var g
var idle:Dictionary
var issues:Array[String]=[]
var count:=0
func check(ok:bool,msg:String)->void:
    count+=1
    if not ok:issues.append(msg)
func step(action:Dictionary={},frames:=1)->void:
    var pad:=idle.duplicate()
    pad.merge(action,true)
    for i in frames:g.play_tick(DT,pad)
func start()->void:
    g.begin(1)
    g.next_line(true)
    g.p.gain("blade","1-1.0")
    g.player.facing=1
func foe(dx:float,kind:="crusher"):
    g.spawn(kind,g.player.position.x+dx)
    return g.enemies.back()
func pick(index:int)->void:
    g.cursor=index
    g.choose()

func energy()->void:
    start()
    g.s.energy=85.0
    step({"attack":true})
    step({},20)
    check(g.s.energy==85.0,"Whiff should leave 85 energy")
    var e=foe(112)
    var old:int=e.hp
    step({"attack":true})
    step({},18)
    check(g.s.energy==95.0 and e.hp==old-1,"One ordinary swing restores 10 only once")
    check(g.p.gain("c1","1-4.0") and not g.p.gain("c1","1-4.0") and g.s.charms==[1],"Duplicate charm pickup")
    g.open_page("bag")
    pick(0)
    g.close_menu()
    check(g.gear(1),"Equip blue charm")
    g.p.gain("c3","extra")
    g.p.toggle(3)
    check(g.s.worn==[1],"Blue slot cap")
    g.s.energy=85.0
    step({"attack":true})
    step({},18)
    check(g.s.energy==100.0 and e.hp==old-2,"Blue bonus should top 85 up to 100")
    g.open_page("bag")
    pick(0)
    g.close_menu()
    check(not g.gear(1),"Unequip blue charm")
    g.s.energy=85.0
    step({"attack":true})
    check(g.s.energy==95.0,"Unequipped strike should only restore 10")
    g.enter_room("1-2","left")
    g.p.gain("fire","1-21.0")
    g.s.energy=100.0
    step({"heal":true},50)
    check(g.s.energy==100.0,"Full health cannot spend energy")
    g.s.hp-=1
    step({"heal":true},45)
    check(g.s.energy==70.0 and g.s.hp==5,"Heal debits exactly 30")
    step({"toggle":true})
    check(g.form()=="" and g.s.energy==70.0,"Cannot start fire at 70")
    g.p.gain("c30","1-9.0")
    g.p.toggle(30)
    check(not g.gear(30),"Enhancement cannot occupy a slot without its base")
    g.p.gain("ice","5-25.0")
    g.p.toggle(30)
    check(g.gear(30),"Acquired base unlocks enhancement")
    print("SOUL energy whiff=85 normal=95 blue=100 unequipped=95 healed=",g.s.energy," failures=",issues.size())

func form(id:String)->void:
    start()
    g.p.gain(id,"fixture/"+id)
    g.s.energy=100.0
    if id!="ice":
        step({"toggle":true})
        check(g.form()==id,"Cannot activate "+id)

func powers()->void:
    form("fire")
    var a=foe(340)
    for i in 119:step({"attack":i in [0,39,79]})
    check(is_equal_approx(g.s.energy,60.) and a.dead,"Fire should cost 3x10 plus 2x5 and reach a distant target")
    print("SOUL fire energy after 120 ticks / 3 attacks=",g.s.energy)
    step({"toggle":true})
    check(g.form()=="","Early exit from fire")
    form("shadow")
    var b=foe(252)
    step({"attack":true})
    check(b.hp==b.max_hp-3 and is_equal_approx(g.s.energy,90.-10.*DT),"Shadow reach, damage and cost")
    g.s.energy=0.05
    step()
    check(g.form()=="" and g.s.energy==0.0,"Forced exit at zero")
    form("arc")
    var c=foe(-155)
    var d=foe(231)
    g._hostile(g.player.origin()+Vector2(-120,0),Vector2.ZERO,Color.WHITE)
    step({"attack":true})
    check(c.hp==3 and d.hp==3 and g.bullets.is_empty(),"Arc must hit front and rear and remove projectile")
    check(is_equal_approx(g.s.energy,90.-10.*DT),"Arc received ordinary recovery")
    form("chain")
    var e=foe(-128)
    var f=foe(124)
    step({},3)
    check(g.forms_targets==[e,f] and e.hp==6 and f.hp==6,"Distinct chain targets")
    step({"toggle":true})
    check(e.dead and f.dead and g.forms_targets.is_empty(),"Chain burst failed")
    form("chain")
    var h=foe(130)
    step()
    check(g.forms_targets==[h],"Chain did not mark before travel")
    g.enter_room("1-2","left")
    check(g.forms_targets.is_empty() and g.form()=="" and h.hp==6 and g.bullets.is_empty(),"Room exit detonated or retained chain")
    form("ice")
    var near=foe(164)
    var far=foe(402)
    step({"toggle":true})
    check(g.form()=="ice" and near.hp==3 and far.hp==6,"Ice must attack nearest only")
    g.s.hp=4
    step({"heal":true},46)
    check(g.s.hp==4 and g.s.energy>95,"No healing during ice")
    g.enter_room("1-2","left")
    check(g.form()=="" and g.enemies.is_empty(),"Room exit did not remove summons")
    print("SOUL five forms attacks, active healing lock and room cleanup failures=",issues.size())

func lamp_save(index:int)->void:
    g.player.reset(g.lamp)
    step({"interact":true})
    check(g.mode=="rest","Rest menu")
    pick(0)
    check(g.mode=="save","Save menu")
    pick(index-1)

func leftover()->void:
    # Trigger charm 19 from a real takedown. Switching saves, even with the same
    # session instance, should discard timed buffs and the old energy popup.
    for route in ["load","begin"]:
        start()
        g.p.gain("c19","4-30.0")
        g.p.toggle(19)
        var r=foe(85,"rat")
        for i in 3:
            step({"attack":true})
            if i<2:step({},18)
        check(r.dead and g.temporary>7 and g.charge_time>0 and g.attack_idle>0,"Trigger temporary charm before "+route)
        if route=="load":
            check(g.load_game(1),"Load earlier save with no temporary charm")
        else:
            g.begin(3)
            g.next_line(true)
            g.p.gain("blade","1-1.0")
            g.player.facing=1
        print("SOUL ",route," attack bonus timer=",g.temporary," idle=",g.attack_idle," popup=",g.charge_time)
        check(g.temporary<=0 and g.charge_time<=0 and g.attack_idle<=0,"Timers leaked across "+route)
        var target=foe(100)
        step({"attack":true})
        check(target.hp==target.max_hp-1,"Temporary damage leaked across "+route)

func records()->void:
    start()
    g.p.mark("leaving")
    g.p.mark("shop")
    g.s.gold=125
    g.s.ore=1
    g.enter_room("1-19","rest")
    lamp_save(1)
    check(g.mode=="play" and g.valid_save(g.store.read_slot(1)),"Pre-rescue slot")
    g.open_page("shop")
    pick(2)
    check(g.mode=="shop" and g.s.power==1,"Forging must be locked before lighting")
    g.close_menu()
    g.enter_room("1-21","up")
    g.player.reset(Vector2(538,906))
    step({"interact":true})
    g.next_line(true)
    check(g.boss!=null and g.boss.kind=="car","Protect A-Cao before lighting")
    # Boss combat itself is covered by fight_cases. Fast-forward only its damage.
    if g.boss:g.strike(g.boss,g.boss.hp,false)
    g.next_line(true)
    g.enter_room("1-8","right")
    if g.mode=="dialogue":g.next_line(true)
    check(g.has("car") and not g.has("lit") and not g.has("map"),"Victory alone should not award map")
    g.player.reset(Vector2(776,906))
    step({"interact":true})
    check(g.after=="light","A-Cao lighting dialogue")
    g.next_line(true)
    check(g.has("lit") and g.has("map") and not g.locked("down"),"Map and lower exit after lighting")
    g.player.reset(Vector2(776,906))
    step({"interact":true})
    g.next_line(true)
    check(g.mode=="shop","A-Cao shop")
    var gold:int=g.s.gold
    var ore:int=g.s.ore
    pick(2)
    pick(0)
    check(g.s.power==1 and g.s.ore==ore and g.s.gold==gold,"Cancel forge should not spend")
    pick(2)
    pick(1)
    check(g.s.power==2 and g.s.gold==gold-100 and g.s.ore==ore-1,"Forge spends 100 gold and one ore")
    pick(2)
    pick(1)
    check(g.s.power==2 and g.s.gold==gold-100 and g.s.ore==ore-1,"Insufficient gold cannot buy another upgrade")
    g.close_menu()
    g.close_menu()
    lamp_save(1)
    check(g.mode=="overwrite","Must ask before overwrite")
    pick(0)
    check(g.mode=="save" and g.store.read_slot(1).room=="1-19","Cancel overwrite preserves slot")
    pick(1)
    check(g.mode=="play" and g.store.read_slot(2).room=="1-8","Post-light slot")
    for i in [1,2,1,2]:
        g.title_screen()
        g.open_page("load")
        pick(i-1)
        check(g.mode=="play" and g.slot==i and g.has("lit")== (i==2) and g.has("map")== (i==2) and g.has("car")== (i==2),"Load flags slot "+str(i))
        check(g.s.gold==(125 if i==1 else gold-100) and g.s.power==i and g.s.room==("1-19" if i==1 else "1-8"),"Load amount and location "+str(i))
    print("SOUL slots 1/2/1/2, cancel overwrite, lit=",g.has("lit")," forge gold=",gold,"->",g.s.gold," ore=",ore,"->",g.s.ore," power=",g.s.power)

func run()->Array[String]:
    var tree:=Engine.get_main_loop() as SceneTree
    var path:="user://tests/soul-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
    g=Session.new()
    g.sandbox=true
    g.store=preload("res://core/save_store.gd").new(path)
    tree.root.add_child(g)
    g.set_physics_process(false)
    idle=g.keys.gamepad()
    for k in idle:idle[k]=false
    idle.x=0.0
    energy()
    await tree.process_frame
    powers()
    await tree.process_frame
    records()
    await tree.process_frame
    leftover()
    g.free()
    for i in [1,2]:
        DirAccess.remove_absolute(path.path_join("slot_%d.sav"%i))
    DirAccess.remove_absolute(path)
    await tree.create_timer(.4).timeout
    print("SOUL checks=",count," failures=",issues.size())
    return issues
