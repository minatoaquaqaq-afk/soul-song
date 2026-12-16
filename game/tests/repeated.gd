extends SceneTree

# Diagnostic only. Losses are data. This is an upper bound for a player who
# manages distance very precisely but never dodges, jumps or heals.
const BattleSession=preload("res://world/session.gd")
const Fights=preload("res://tests/fight_cases.gd")
const N=60*90
func _initialize()->void:
    call_deferred("run")

func run()->void:
    var driver=Fights.new()
    var g=BattleSession.new()
    driver.g=g
    g.sandbox=true
    g.store=preload("res://core/save_store.gd").new("user://tests/repeat-"+str(Time.get_ticks_usec()))
    root.add_child(g)
    g.set_physics_process(false)
    driver.idle=g.keys.gamepad()
    for k in driver.idle:driver.idle[k]=false
    driver.idle.x=0.0
    var cases:=0
    for interval in [22,30,40]:
        for power in [1,2,3]:
            var outcome:=PackedStringArray()
            var wins:=0
            for id in Fights.LATE:
                var kind:String=Fights.LATE[id]
                g.begin(1)
                g.next_line(true)
                g.p.gain("blade","1-1.0")
                g.s.power=power
                if id=="6-30":g.p.gain("dive","6-3.0")
                g.enter_room(id,"left")
                if g.mode=="dialogue":g.next_line(true)
                if not g.boss or g.boss.kind!=kind:
                    printerr("Missing target ",id)
                    quit(2)
                    return
                var e=g.boss
                var next:=0
                var start:int=driver.ticks
                var axis:=0.0
                for i in N:
                    if g.mode!="play" or e.dead:break
                    if i%6==0:
                        var dx:float=e.center().x-g.player.origin().x
                        axis=signf(dx) if absf(dx)>101 or g.player.facing*dx < -5 else 0.
                    var press:bool=driver.ticks-start>=next
                    if press:next=driver.ticks-start+interval
                    driver.step({"x":axis,"attack":press})
                if e.dead:wins+=1
                outcome.append("W" if e.dead else ("L" if g.mode=="dead" else "timeout"))
                cases+=1
                await process_frame
            print("interval=",interval," power=",power," won=",wins," /6  "," ".join(outcome))
    print("diagnostic cases=",cases," order=",Fights.LATE.values())
    g.free()
    await create_timer(.35).timeout
    quit(0)

