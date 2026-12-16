extends RefCounted
var tree:SceneTree

# Only engine keyboard events drive this playthrough, including menu navigation.
# Fixed FPS lets this exercise the real 60 Hz loop in CI or with a display.
var g
var errors:Array[String]=[]
var history:=PackedStringArray()
var target:Node
var seen:Dictionary={}
var held:Dictionary={}
var current_step:=""
var root_path:="user://walk_test_"+str(Time.get_ticks_usec())

func check(ok:bool,msg:String)->bool:
    if ok and msg in ["first ledge","pierce seal","revisit crossroads","equip charm"] and DisplayServer.get_name()!="headless":
        RenderingServer.frame_post_draw.connect(_shot.bind(msg),CONNECT_ONE_SHOT)
    history.append(("%s | %s | %s | %s | %s")%["PASS" if ok else "FAIL",msg,g.room.id,g.mode,str(g.player.position)])
    if not ok:
        errors.append(msg)
        printerr("FAIL ",msg," at ",g.room.id," ",g.mode," ",g.player.position," prompt=",g.prompt," tip=",g.toast_line)
    else:print("PASS ",msg," in ",g.room.id," ",g.player.position)
    return ok
func _shot(label:String)->void:
    if is_instance_valid(target):
        var img:=tree.root.get_texture().get_image()
        img.save_png("user://verification/"+label.replace(" ","_")+".png")
func key(k:Key,down:bool)->void:
    if held.get(k,false)==down:return
    held[k]=down
    var event:=InputEventKey.new()
    event.keycode=k
    event.pressed=down
    Input.parse_input_event(event)
    Input.flush_buffered_events()
func frames(n:int)->void:
    for i in n:
        await tree.physics_frame
        seen[g.room.id]=true
func press(k:Key)->void:
    key(k,true)
    await frames(2)
    key(k,false)
    await frames(2)
func run_to(x:float)->void:
    var right:bool=g.player.position.x<x
    var k:=KEY_D if right else KEY_A
    var sign_x:=1 if right else -1
    var id:String=g.room.id
    if absf(x-g.player.position.x)>17:
        key(k,true)
        for i in 290:
            if g.room.id!=id or g.mode!="play":break
            if (x-g.player.position.x)*sign_x<23:break
            await frames(1)
        key(k,false)
    await frames(9)
func cross(right:bool)->void:
    var id:String=g.room.id
    var k:=KEY_D if right else KEY_A
    key(k,true)
    for i in 290:
        if g.room.id!=id or g.mode!="play":break
        await frames(1)
    key(k,false)
    await frames(10)
func land(x:float)->void:
    key(KEY_K,true)
    await run_to(x)
    await frames(40)
    key(KEY_K,false)
    await frames(8)
func dismiss()->void:
    if g.mode=="dialogue":await press(KEY_ESCAPE)
func run(app:Node)->void:
    tree=app.get_tree()
    target=app
    DirAccess.make_dir_recursive_absolute("user://verification")
    target.set_process(false)
    g=target.get_node("Stage").get_child(0)
    g.sandbox=true
    g.store=load("res://core/save_store.gd").new(root_path)
    g.title_screen()
    await frames(5)
    await play()
    for k in held:key(k,false)
    print("Visited ",seen.keys()," failures ",errors.size())
    var log_path:="user://verification/first_walk.log"
    if log_path!="":
        var result:=FileAccess.open(log_path,FileAccess.WRITE)
        result.store_line("Engine %s | debug %s | executable %s | root %s"%[Engine.get_version_info().string,OS.is_debug_build(),OS.get_executable_path(),ProjectSettings.globalize_path("res://")])
        result.store_line("\n".join(history))
        result.store_line("checks=%s failures=%s"%[history.size(),errors.size()])
        result.close()
    target.queue_free()
    DirAccess.remove_absolute(root_path.path_join("slot_1.sav"))
    DirAccess.remove_absolute(root_path)
    await tree.create_timer(.5,true,false,true).timeout
    OS.delay_msec(350)
    await tree.process_frame
    tree.quit(1 if errors else 0)

func play()->void:
    await press(KEY_ENTER)
    await press(KEY_ENTER)
    if not check(g.mode=="dialogue","title to intro"):return
    await dismiss()
    await press(KEY_M)
    check(g.mode=="play" and not g.has("map"),"map locked")
    await run_to(829)
    await land(543)
    if not check(g.player.position.y==718,"first ledge"):return
    await land(204)
    await press(KEY_F)
    if not check(g.has("blade"),"blade from high ledge"):return
    await dismiss()
    await run_to(1746)
    await press(KEY_J)
    if not check(g.has("breach"),"cracked gate"):return
    await cross(true)
    await run_to(1230)
    await land(1468)
    await land(1115)
    await press(KEY_F)
    if not check(g.room.id=="1-3","climb well"):return
    await run_to(960)
    await land(960)
    check(g.player.position.y==906,"reject soul barrier")
    await run_to(1310)
    await press(KEY_F)
    if not check(g.mode=="rest","rest at lamp"):return
    await press(KEY_ENTER)
    await press(KEY_ENTER)
    if not check(g.valid_save(g.store.read_slot(1)),"manual save"):return
    await cross(true)
    await run_to(1022)
    await press(KEY_F)
    if not check(g.room.id=="1-7","reach altar through 1-5"):return
    await run_to(1100)
    await frames(40)
    await press(KEY_F)
    if not check(g.has("soul"),"obtain soul jump"):return
    await dismiss()
    await run_to(1705)
    await land(1735)
    if not check(g.player.position.y==699,"pierce seal"):return
    await cross(true)
    if not check(g.room.id=="1-8" and g.has("short"),"enter chapel"):return
    await dismiss()
    await cross(false)
    await cross(false)
    if not check(g.room.id=="1-2","open shortcut from chapel"):return
    await land(1467)
    await land(1114)
    await press(KEY_F)
    if not check(g.room.id=="1-3","revisit crossroads"):return
    await run_to(965)
    await land(965)
    await press(KEY_F)
    if not check(g.room.id=="1-4","opened upper door"):return
    await run_to(632)
    await land(414)
    await land(758)
    await press(KEY_F)
    if not check(g.has("c1"),"obtain first charm"):return
    await dismiss()
    await press(KEY_I)
    await press(KEY_ENTER)
    check(g.gear(1),"equip charm")
    await press(KEY_ESCAPE)
    key(KEY_S,true)
    await press(KEY_K)
    key(KEY_S,false)
    await frames(50)
    check(g.player.position.y==906,"drop from ledge")
    await run_to(1020)
    await press(KEY_F)
    await dismiss()
    check(g.mode=="shop","shop greeting on return")
    await press(KEY_ESCAPE)
    await press(KEY_ESCAPE)
    await press(KEY_W)
    await press(KEY_ENTER)
    await press(KEY_S)
    await press(KEY_ENTER)
    if not check(g.mode=="title","leave without saving"):return
    await press(KEY_ENTER)
    await press(KEY_ENTER)
    check(g.room.id=="1-3" and g.has("blade") and not g.has("soul") and not g.has("c1"),"load isolated earlier save")
