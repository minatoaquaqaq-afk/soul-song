extends SceneTree

const Hero := preload("res://player/hero_art.gd")
const Ink := preload("res://art/ink.gd")
var font := SystemFont.new()

func _initialize() -> void:
    call_deferred("show_poses")

func label(s: String,x: int,y: int,pt: int,c: Color) -> void:
    var t := Label.new()
    root.add_child(t)
    t.add_theme_font_override("font",font)
    t.add_theme_font_size_override("font_size",pt)
    t.position=Vector2(x,y)
    t.text=s
    t.modulate=c

func show_poses() -> void:
    font.font_names = PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei"])
    var bg := Ink.new()
    root.add_child(bg)
    bg.draw.connect(func():
        bg.gradient(Vector2.ZERO,Vector2(1920,1080),Color("112334"),Color("396078"))
        for i in range(24):
            var x := i*88
            var y := 910+sin(i*5.0)*75
            bg.draw_rect(Rect2(x,y,85,260),Color("1e3749"))
            for j in range(4):
                bg.draw_rect(Rect2(x+14+j*15,y+15,7,13),Color("39546a"))
        for i in range(4):
            bg.glow(Vector2([259,644,1045,1640][i],476),275,Color("99cbd7"),0.57)
            bg.ellipse(Vector2([259,644,1045,1640][i],625),Vector2(89,8),Color("182e40"))
        bg.draw_line(Vector2(102,765),Vector2(1818,765),Color("668492"),1.7)
        bg.draw_line(Vector2(100,1000),Vector2(1818,1000),Color("84aeb7"),3)
        bg.draw_rect(Rect2(0,1003,1920,80),Color("0c1a2a"))
    )
    label("魂 灵 之 歌     /     一 个 魂",100,62,46,Color("fff4d9"))
    label("GODOT     2D    /    02",1478,80,27,Color("9fced8"))
    var states := ["待 机","奔 跑","起 跳","挥 击"]
    for i in range(4):
        var art:=Hero.new()
        root.add_child(art)
        art.scale=Vector2.ONE*1.99
        art.position=Vector2([259,644,1045,1640][i],625 if i!=2 else 554)
        art.has_blade=i>0
        art.speed=1.0 if i==1 else (0.62 if i==2 else 0.0)
        art.gait=1.1
        art.floating=i==2
        art.lift=-0.9 if i==2 else 0.0
        art.scarf_fly=art.speed
        art.scarf_y=32 if i==2 else 0
        art.cut=0.125 if i==3 else 0.0
        art.look=-1.0 if i==3 else 1.0
        label(states[i],[216,602,1003,1598][i],663,29,Color("d8edf1"))
    label("游 玩 比 例",104,813,28,Color("d8edf1"))
    for i in range(6):
        var small:=Hero.new()
        root.add_child(small)
        small.position=Vector2(503+231*i+(55 if i==5 else 0),998 if i!=3 else 937)
        small.has_blade=i>0
        small.speed=1.0 if i in [1,2,3] else 0.0
        small.gait=2.55*i
        small.floating=i==3
        small.scarf_fly=small.speed
        small.lift=-0.9 if i==3 else 0.0
        small.cut=0.112 if i==4 else 0.0
        small.casting=i==5
    for frame in range(6): await process_frame
    await RenderingServer.frame_post_draw
    quit(root.get_texture().get_image().save_png(OS.get_environment("SOULSONG_SCREEN_DIR").path_join("主角动作-魂焰.png")))
