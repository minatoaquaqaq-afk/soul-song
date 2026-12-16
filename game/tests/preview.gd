extends SceneTree
# In-engine inspection. No production saves, no external images.
var g
var dest:=OS.get_environment("SOULSONG_SCREEN_DIR")
func _initialize()->void:
    call_deferred("show_game")
func snap(key:String)->void:
    g.ui.queue_redraw()
    await process_frame
    await RenderingServer.frame_post_draw
    var img:=root.get_texture().get_image()
    var result:=img.save_png(dest.path_join(key+".png"))
    print("FRAME ",key," ",img.get_size()," ",result)

func show_game()->void:
    if dest=="":quit(2);return
    g=load("res://world/session.gd").new()
    g.sandbox=true
    g.store=load("res://core/save_store.gd").new("user://test_preview")
    root.add_child(g)
    g.set_physics_process(false)
    g.clock=1.4
    await snap("标题")
    g.choose()
    g.choose()
    g.talk_clock=4.
    await snap("苏醒")
    g.next_line(true)
    for j in 64:g.play_tick(1.0/60,g.keys.gamepad())
    await snap("防空洞")
    g.p.gain("blade","1-1.0")
    for id in ["1-3","1-7","1-21","1-8","2-2","3-28","4-34","5-8","6-12","7-5","ship","final"]:
        if id=="1-8":
            for seen in ["1-2","1-4","1-5","1-6","1-9","1-10","1-11","1-12","1-13","1-14","1-15","1-17","1-18","1-19","1-20"]:
                g.s.visited[seen]=true
            g.s.ways=["1-3","1-8","1-14","1-19"]
            for unlocked in ["moto","soul","breach","leaving"]:g.p.mark(unlocked)
            g.p.gain("fire","1-21.0")
            g.p.mark("car")
            g.p.mark("lit")
            g.p.mark("map")
            g.p.gain("c1","1-4.0")
        g.mode="play"
        g._build_room(id)
        if id=="1-21":
            g.p.mark("moto")
            g.p.mark("leaving")
            g.s.gold=104
            g.s.energy=65.
            g.player.position.x=680
            g._find_near()
            g.fade=0
            await snap("救援")
            g.speak("aco")
            g.next_line(true)
        if id=="1-3":g.player.position.x=554
        if id=="final":g._darken_stage()
        if id=="5-8":g.p.mark("sky")
        if id=="1-8":g.player.position.x=522
        if id=="1-21":g.player.position.x=1040
        if id=="3-28":g.player.position.x=1175
        var pad:Dictionary=g.keys.gamepad()
        for j in 42:
            pad.attack=(j==39 and g.boss!=null)
            g.play_tick(1.0/60,pad)
        await snap(id)
    g.mode="play"
    g._build_room("1-8")
    for page in ["pause","bag","help","map"]:
        g.open_page(page)
        await snap(page)
        g.close_menu()
    g.mode="play"
    g._build_room("final")
    g._darken_stage()
    g.strike(g.boss,27,false)
    g.fade=0.
    for j in 72:g.play_tick(1.0/60,g.keys.gamepad())
    await snap("恶意")
    g.strike(g.boss,27,false)
    g.next_line(true)
    if g.mode!="end":push_error("credits missing")
    g.curtain._process(6.60)
    await process_frame
    await snap("终曲")
    if g.curtain.finish():push_error("too early")
    if not g.curtain.finish():push_error("not finished")
    g.title_screen()
    await process_frame
    g.free()
    await create_timer(.33).timeout
    quit()
