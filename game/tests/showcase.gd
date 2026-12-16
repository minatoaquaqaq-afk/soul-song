extends SceneTree

# Capture only. Each cut loads its own state. Frame simulation is identical to gameplay.
var g
var pad:Dictionary
var pilot=preload("res://tests/fight_cases.gd").new()
func _initialize()->void:call_deferred("run")
func seg(key:String,x:float)->void:
    g.mode="play"
    g.player.show()
    g._build_room(key)
    g.player.position.x=x
    g.audio.play_music("opening")
func show(n:int,act:Dictionary={},duel:=false)->void:
    for j in n:
        await physics_frame
        g.clock+=1./60
        g.ui.queue_redraw()
        g.toast_left=0
        if g.mode=="play":
            var step:=pad.duplicate()
            if duel and g.boss:step.merge(pilot.response(g.boss),true)
            else:
                step.merge(act,true)
                if j>0:
                    for a in ["jump","dash","cat","moon","toggle","attack","song","slam","interact"]:step[a]=false
            if g.hitstop>0:g.hitstop-=1./60
            else:g.play_tick(1./60,step)
        elif g.mode=="dialogue":g.talk_clock+=1./60
        else:
            g.t+=1./60
            g.air.queue_redraw()

func run()->void:
    g=load("res://world/session.gd").new()
    g.store=preload("res://core/save_store.gd").new("user://tests/showcase")
    g.sandbox=true
    root.add_child(g)
    pilot.g=g
    g.set_physics_process(false)
    g.audio.set_levels(.85,.49)
    pad=g.keys.gamepad()
    await show(117)
    g.begin(1)
    g.next_line(true)
    seg("1-1",931.)
    g.player.facing=-1
    await show(36)
    await show(14,{"x":-1.})
    await show(35,{"x":-1.,"jump":true,"jump_hold":true})
    await show(24,{"jump_hold":true})
    await show(35,{"x":-1.,"jump":true,"jump_hold":true})
    await show(26,{"jump_hold":true})
    g.p.gain("blade","1-1.0")
    seg("1-3",198.)
    await show(45,{"x":1.})
    await show(62)
    seg("1-7",1096.)
    g.p.mark("soul")
    g.s.energy=65.
    await show(48,{"x":1.})
    await show(26,{"x":1.,"jump":true,"jump_hold":true})
    await show(44,{"jump_hold":true})
    seg("1-21",925.)
    await show(36,{"x":-1.})
    await show(45)
    g.speak("aco")
    g.talk_clock=2
    await show(95)
    g.next_line(true)
    g.audio.play_music("opening")
    await show(323,{},true)
    g.p.mark("lit")
    g.p.mark("car")
    g.p.gain("fire","1-21.0")
    g.s.energy=100.
    seg("2-2",290.)
    await show(39,{"x":1.})
    await show(46,{"x":1.,"jump":true,"jump_hold":true})
    await show(32,{"x":1.})
    g.p.mark("dash")
    seg("3-28",580.)
    await show(32,{"x":1.})
    await show(20,{"toggle":true})
    await show(24,{"attack":true})
    await show(32,{"attack":true})
    await show(117,{},true)
    seg("4-34",445.)
    g.p.mark("moonstep")
    await show(44,{"x":1.})
    await show(27,{"moon":true,"x":1.})
    await show(55,{"x":1.})
    seg("5-8",320.)
    g.p.mark("cat")
    await show(39,{"x":1.})
    await show(51,{"cat":true,"x":1.})
    await show(32,{"x":1.,"jump":true,"jump_hold":true})
    seg("6-12",281.)
    g.p.mark("light")
    g.p.mark("dive")
    await show(28,{"x":1.})
    await show(34,{"x":1.,"jump":true,"jump_hold":true})
    await show(37,{"x":1.,"jump":true,"jump_hold":true})
    await show(39,{"x":1.,"dash":true})
    seg("7-5",214.)
    g.p.mark("dream")
    await show(48,{"x":1.})
    await show(39,{"x":1.,"jump":true,"jump_hold":true})
    await show(45,{"x":1.,"attack":true})
    g.title_screen()
    await show(102)
    g.free()
    await create_timer(.38).timeout
    quit()
