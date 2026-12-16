extends SceneTree
var g
var count:=0
var limit:=0
var issues:Array[String]=[]
func _initialize()->void:call_deferred("sweep")
func frame()->void:
    g.ui.queue_redraw()
    g.air.queue_redraw()
    await process_frame
    await RenderingServer.frame_post_draw
    count+=1
func sweep()->void:
    g=load("res://world/session.gd").new()
    g.sandbox=true
    g.store=load("res://core/save_store.gd").new("user://tests/render_sweep")
    root.add_child(g)
    g.set_physics_process(false)
    await frame()
    g.begin(1)
    g.next_line(true)
    for ability in ["blade","wall","light","dash","soul","dive","dream","double","moonstep","cat","map","car","lit","song","swim","slam","ice","chain","arc","shadow","fire"]:
        g.p.gain(ability,"test"+ability)
    for key in g.atlas.rooms:
        g.mode="play"
        g._build_room(key)
        var pad:Dictionary=g.keys.gamepad()
        for frame_index in [0,1]:
            g.mechanisms.clock=.1 if frame_index==0 else 2.11
            pad.attack=frame_index==0
            pad.dash=frame_index==1
            g.play_tick(.016667,pad)
            g.fade=0
            await frame()
        if g.room.rest:g.p.rest()
        var signs:Array=[]
        for loot in g.loot:
            if signs.has(loot.pos):issues.append(key+" stacked "+loot.id)
            signs.append(loot.pos)
        if g.room.exits.has("up"):
            var door:Vector2=g.doors.up
            if not g.platforms.any(func(r:Rect2):return absf(r.position.y-door.y)<2 and door.x>=r.position.x and door.x<=r.end.x):
                issues.append(key+" no upper landing")
        limit+=1
    g._build_room("1-8")
    for id in range(1,31):g.p.gain("c"+str(id),"testc"+str(id))
    for m in ["new","load","exit","home","pause","rest","bag","notes","help","shop","forge","buy","controls","save","overwrite","restart","travel","map"]:
        g.open_page(m)
        g.cursor=maxi(0,g.items.size()-1)
        await frame()
        if g.mode=="map":g.close_menu()
        g.mode="play"
    g.mode="play"
    for form in g.s.forms:
        g.s.active=form
        g.s.energy=100.
        g.toggle_form()
        var pad:Dictionary=g.keys.gamepad()
        pad.attack=true
        for i in 16:
            g.play_tick(.016667,pad)
            await frame()
        g.deactivate(true)
    if count!=345:issues.append("Missing render samples")
    for i in issues:printerr("FAIL "+i)
    print("RENDER rooms=",limit," frames=",count," problems=",issues.size())
    g.free()
    await create_timer(.35).timeout
    quit(0 if issues.is_empty() else 1)
