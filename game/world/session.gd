extends "res://world/room.gd"

const Store:=preload("res://core/save_store.gd")
const Lines:=preload("res://world/lines.gd")
const InputPlan:=preload("res://core/control.gd")
var store:=Store.new()
var keys:=InputPlan.new()
var ui_layer:=CanvasLayer.new()
var curtain
var ui
var chart
var clock:=0.0
var slot:=1
var cursor:=0
var items:Array=[]
var context:=""
var page:=""
var return_to:=""
var texts:Array=[]
var speaker:=""
var after:=""
var talk_clock:=0.0
var music_level:=0.63
var sounds_level:=0.75
var shake_enabled:=true
var minimap:=false
var slot_cache:={}
var old_mode:=""
var had_input:=false
var override_controls:={}
var sandbox:=false
var booted:=false
var chart_mini:=false
var memory_menu:Array=[]
var status_armed:=false
var game_time:=0.0
var assist:=false

func _ready()->void:
    add_child(world)
    add_child(audio)
    var preferences:=ConfigFile.new()
    if preferences.load("user://preferences.cfg")==OK:
        music_level=preferences.get_value("settings","music",music_level)
        sounds_level=preferences.get_value("settings","sounds",sounds_level)
        shake_enabled=preferences.get_value("settings","shake",true)
    audio.set_levels(music_level,sounds_level)
    add_child(ui_layer)
    ui=load("res://ui/interface.gd").new()
    ui.g=self
    ui_layer.add_child(ui)
    if ResourceLoader.exists("res://ui/chart.gd"):
        chart=load("res://ui/chart.gd").new()
        chart.g=self
        chart.visible=false
        ui_layer.add_child(chart)
    title_screen()
    booted=true

func _input(event:InputEvent)->void:
    if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value)>.46):
        keys.pad_mode=true
    if event is InputEventKey and event.pressed:keys.pad_mode=false
    if event is InputEventMouseMotion and is_instance_valid(ui):
        ui.mouse_pos=get_viewport().get_mouse_position()
        var idx:int=ui.hover()
        if idx>=0 and cursor!=idx:
            cursor=idx
            audio.sfx("select")
    if event is InputEventMouseButton and event.pressed and is_instance_valid(ui) and event.button_index==MOUSE_BUTTON_LEFT:
        ui.mouse_pos=get_viewport().get_mouse_position()
        var idx:int=ui.hover()
        if idx>=0 and idx<items.size():
            cursor=idx
            choose()
        elif mode=="dialogue":next_line(false)

func _reset_runtime()->void:
    temporary=0
    charge_time=0
    attack_idle=0
    last_charge=""
    sealed_timer=0
    minimap=false
    texts.clear()
    after=""
    items=[]
    player.art.flinch=0
    player.art.land=0
    player.art.modulate=Color.WHITE

func title_screen()->void:
    _reset_runtime()
    mode="title"
    if is_instance_valid(curtain):curtain.queue_free()
    curtain=null
    world.show()
    p=Progress.new()
    s=p.s
    _build_room("1-8","begin")
    s.visited.clear()
    for n in residents: n.node.hide()
    terrain.hide()
    player.hide()
    layers[1].modulate=Color(.8,.91,1)
    slot_cache.clear()
    for i in range(1,4):
        var data:=store.read_slot(i)
        if valid_save(data):slot_cache[i]=data
    items=["新的旅程","读取旅程","设置","离开"]
    cursor=1 if slot_cache.size()>0 else 0
    context=""
    fade=0
    audio.play_music("opening")

func valid_save(data:Dictionary)->bool:
    if data.get("schema",0)!=1 or not atlas.rooms.has(data.get("room","")) or not atlas.rooms.has(data.get("camp","")):return false
    for k in s:
        if not data.has(k) or typeof(s[k])!=typeof(data[k]):return false
    return true

func begin(index:int)->void:
    _reset_runtime()
    slot=index
    p=Progress.new()
    s=p.s
    minimap=false
    mode="play"
    player.show()
    _build_room("1-1")
    say("枝江　·　长夜",["封印碎裂的那天，五位光之魂灵陷入沉眠。","一百年过去，废城里只剩下歌声。","这一次，从梦里醒来的人是你。"],"intro")

func load_game(index:int)->bool:
    var data:=store.read_slot(index)
    if not valid_save(data):
        tip("这个位置还没有可读取的旅程")
        audio.sfx("reject")
        return false
    _reset_runtime()
    slot=index
    p=Progress.new()
    p.s=data
    s=p.s
    mode="play"
    player.show()
    _build_room(s.room,"rest")
    tip("已回到　"+room.name)
    return true

func write_game(index:int)->void:
    var code:=store.write_slot(index,s.duplicate(true))
    if code==OK:
        slot=index
        slot_cache[index]=s.duplicate(true)
        audio.sfx("save")
        mode="play"
        tip("旅程已保存　·　存档 %d"%index)
        return
    tip("未能写入存档，旧进度已保留")
    audio.sfx("reject")

func enter_room(id:String,entry:String)->void:
    var first:bool=not s.visited.has(id)
    mode="play"
    _build_room(id,entry)
    if id=="1-3" and has("c1") and not has("shop"):
        p.mark("shop")
        if has("leaving"):tip("教堂的商店已经开放")
        else:say("阿草",["捡到啦？戴上试试。命中时，吊坠会比以前更亮。","往左边去吧。我也得出门一趟。"],"shop")
    elif id=="1-9" and first:
        say("压在石头下的纸条",["灯快灭了。我去找点魂石，别告诉小的们。","要是我回来晚了，记得给它们热饭。　——阿草"])
    elif id=="1-8" and first:
        say("小阿草",["她说灯还亮着，就总有人能找回来。","我眼睁睁地看着我的兄弟们被黑暗一点点吞噬，却无能为力。","你能去劝劝阿草吗？"],"chapel")
    elif id=="1-2" and first:tip("地上也没有天亮。　长按 K 跳高，靠近上方的门按 F。",5)
    elif id=="1-5" and first:tip("下方通往祭祀场。　横穿长街，右边的升降台旁也有微光。",4.5)
    elif id=="1-6" and first:tip("站在升降台上随它上升。　S + K 可以穿过脚下的平台。",4)
    elif room.needs.get("up","")=="wall" and has("wall") and first:tip("向高处攀登　·　起跳后贴紧有金纹的一侧，按住方向和 W",5)
    elif id=="1-15" and first:tip("封锁战　·　击退两波敌人。站稳后长按 C，消耗能量治疗。",5)
    elif id=="1-7" and first:tip("靠近悬浮的魂石，按 F 吸收")
    elif id=="1-21" and not has("car"):tip("S + K 跳下平台　·　靠近左侧的阿草，按 F 护住她",5)
    elif id=="1-8" and has("car") and not has("lit"):tip("找到阿草，一起点亮魂灯。",5)
    elif id=="ship" and first:say("远航飞艇",["云层上面是雪。云层下面是海。","往左去找雪夜的白猫，往右跟着渔火下潜。"])
    elif id=="final" and not has("evil"):
        say("最后的渡口",["身后的脚步声全都停了。","先把纳福兽从黑暗里带回来。剩下的，我们一起面对。"])
    elif first and room.boss=="" and room.danger==4 and danger_lock:tip("封锁房　　击退两波敌人以开门")
    if chart and mode=="map":chart.center_current()
    if id=="final":_darken_stage()

func _darken_stage()->void:
    for scene in layers:scene.modulate=Color(.36,.32,.53)
func say(name_:String,lines:Array,then:="")->void:
    texts=lines.duplicate()
    speaker=name_
    after=then
    mode="dialogue"
    items.clear()
    talk_clock=0
    audio.sfx("talk")

func next_line(skip:bool)->void:
    if texts.is_empty():return
    if not skip and talk_clock<minf(texts[0].length()*.024,.92):
        talk_clock=5
        return
    texts.pop_front()
    if skip:texts.clear()
    talk_clock=0
    if not texts.is_empty():
        audio.sfx("talk")
        return
    var action:=after
    after=""
    mode="play"
    match action:
        "intro":tip("A / D 移动　　K 跳跃　　F 拾取　　左上方有一点微光",6)
        "chapel":tip("祭祀场左侧的捷径已打开　·　回到守灯路口",5)
        "shop":open_page("shop")
        "defend":
            if not has("car") and not boss:
                p.mark("defending")
                spawn("car",1540)
                player.invul=1.0
                for a in residents:a.node.hide()
        "light":
            p.mark("lit")
            p.mark("map")
            p.mark("shop")
            p.rest()
            _build_room("1-8","rest")
            audio.sfx("save")
            tip("世界地图已展开　·　M 地图　 Tab 小地图　 魂灯可回传",5)
        "end":
            mode="end"
            world.hide()
            curtain=preload("res://art/curtain.gd").new()
            curtain.g=self
            ui_layer.add_child(curtain)
            items.clear()
            audio.play_music("dawn")
            game_time=0
        "memory":open_page("notes")

func _victory(id:String)->void:
    _place_loot()
    _actors()
    _return_music()
    audio.sfx("save")
    if id=="car" and not has("fire"):
        p.gain("fire","1-21.0")
        _place_loot()
    if id=="evil":
        for scene in layers:
            scene.create_tween().tween_property(scene,"modulate",Color.WHITE,1.8)
        say("回到明天",Lines.rescue(id),"end")
    else:
        var title:String={"moto":"鸦群散去","car":"最后一班车","knight":"珈乐","bird":"贝拉","whale":"乃琳","fish":"向晚","beast":"嘉然"}[id]
        say(title,Lines.rescue(id))

func _knocked_out()->void:
    game_time=0
    items.clear()

func revive()->void:
    _reset_runtime()
    s.hp=s.max_hp
    s.energy=0.0
    mode="play"
    _build_room(s.camp,"rest")
    tip("魂灯尚在　·　已经取得的物品和能力仍然保留",3.3)

func collect(item:Dictionary)->void:
    if item.id.begins_with("memory") and (recent_gate!="dream" or gate_time<=0):
        tip("在记忆旁按 U 唤醒梦剑")
        return
    if not p.gain(item.id,item.key):return
    loot.erase(item)
    audio.sfx("pickup")
    fx(player.origin(),Color("e1ffff"),18)
    if item.id in ["coin","ore","hp","mp","blue","purple","blue_plus"]:
        tip(p.title(item.id)+"　"+p.hint(item.id))
    elif item.id=="lore":say("魂石里的回声",[Lines.memory(room.id)])
    elif item.id.begins_with("memory"):
        var k:int=int(item.id[-1])
        say(p.title(item.id),[["散场后，有人还在走廊里哼着最后一小节。","她退了半步，等队友一起踩到拍子上。","熄灯之前，她数了四遍身边的手。","台下的声音先到了。然后，她看见了你。"][k-1]])
    else:
        var msg:=p.hint(item.id)
        if item.id=="c1":msg+="　初始蓝槽已可用。"
        if item.id=="blade":msg="它只剩短短一截。胸口的吊坠暖了起来。\n"+msg
        say(p.title(item.id),[msg])

func speak(who:String)->void:
    var id:String=room.id
    if id=="1-21" and not has("car"):
        if not has("rescue_shard"):
            p.mark("rescue_shard")
            s.ore+=1
        say("阿草",["你带着小阿草们离开啊，我还能帮你……再挡一阵……","你接过她手里的魂石碎片，挡在了她身前。"],"defend")
        return
    if id=="1-8" and who=="aco" and has("car") and not has("lit"):
        say("阿草",["一个魂大人，欢迎回来……","快看，灯还认得这块魂石。现在，再远的路也能找回来了。","这是枝江的地图。带上它，去找她们吧。矿石和金币送到我这里，我替你重铸。"],"light")
        return
    if room.boss in AllBoss and has(room.boss) and has("beast") and room.boss not in s.cleansed:
        s.cleansed.append(room.boss)
        p.refresh()
        var parting:String={"car":"发动机又转了起来。最后一班车，送走了所有走不动的人。","knight":"他们摘下面具，守到最后一扇窗前的蜡烛熄灭。","bird":"那只大鸟第一次从塔顶起飞，没有回头阻拦任何人。","whale":"云鲸俯下身，让整座小镇坐上了它的背。","fish":"黑刺一根根收起。鱼群跟着灯，游过最后一道闸。","beast":"年兽不再挽留春天。它只带走了一片花瓣。"}[room.boss]
        _actors()
        fx(player.origin(),Color("fff1a4"),46)
        say("告别　·　%d / 6"%s.cleansed.size(),[parting,"去飞艇上吧，大家在等你。" if has("ready") else "灯火已经移到集结点。还要再接一些朋友。"])
        return
    var lines:=Lines.meet(who,s.flags)
    if room.special=="gift":
        var idx:int=room.rewards.size()-1
        var reward:String=room.rewards[idx]
        if p.gain(reward,id+"."+str(idx)):
            lines.append("收下了「"+p.title(reward)+"」。")
            audio.sfx("pickup")
    var shop:bool=(who in ["aco","阿草"] or (who=="little" and has("leaving") and not has("car"))) and has("shop")
    say({"aco":"阿草","little":"小阿草"}.get(who,who),lines if lines.size()>0 else ["……"],"shop" if shop else "")

func interact()->void:
    if near.is_empty():
        if room_clock>1:tip(p.goal(),2.6)
        return
    match near.tag:
        "pickup":collect(near.data)
        "talk":speak(near.data)
        "door":_pass(near.data)
        "rest":
            p.rest()
            audio.sfx("heal")
            fx(lamp-Vector2(0,90),Color("dcffdd"),24)
            open_page("rest")

func open_page(key:String,index:=0)->void:
    var prior:=mode
    mode=key
    cursor=index
    items=[]
    match key:
        "pause":
            items=["继续旅程","行囊与护符","地图","旅途记录","设置","返回标题"]
        "bag":
            for c in s.charms:
                items.append(("◆  " if gear(c) else "◇  ")+p.title("c"+str(c)))
            if items.is_empty():items=["还未找到护符"]
        "shop":
            items=["护符与行囊","旅途补给　·　40","重铸帷幕之末","告别"]
        "buy":items=["先等等","用 40 金币增加 1 格临时护盾"]
        "forge":items=["先等等","消耗 1 矿石和 100 金币"]
        "rest":items=["保存旅程","魂灯回传","查看护符","起身"]
        "travel":
            if s.ways.is_empty():
                mode="play"
                tip("先在一盏魂灯旁休息")
            for id in s.ways:items.append(atlas.rooms[id].name)
        "notes":
            items=["正在寻找"]
            for n in s.notes:items.append(atlas.rooms[n].name+" · 回响")
            items.append("已经掌握")
        "controls":
            if prior in ["pause","title"]:return_to=prior
            items=["音乐     %d%%"%roundi(music_level*100),"音效     %d%%"%roundi(sounds_level*100),"镜头震动     "+("开" if shake_enabled else "关"),"操作说明","返回"]
        "help":items=["返回"]
        "save","load","new":
            for i in range(1,4):
                var line:="空白"
                if slot_cache.has(i):
                    var d:Dictionary=slot_cache[i]
                    line=atlas.rooms[d.room].name+"   %02d:%02d"%[int(d.time/3600),int(d.time/60)%60]
                items.append("0%d     %s"%[i,line])
        "overwrite","restart","exit":items=["取消","确认"]
        "map":
            if not chart or not has("map"):
                mode=prior
                tip("与获救的阿草点灯后可取得地图。")
            else:
                chart.set_mini(false)
                chart.visible=true
                chart.center_current()
    cursor=clampi(cursor,0,maxi(0,items.size()-1))
    if key not in ["controls","bag"]:audio.sfx("select")

func close_menu()->void:
    match mode:
        "load","new","exit":title_screen()
        "restart":open_page("new",slot-1)
        "overwrite":open_page("save",slot-1)
        "controls":
            if return_to=="title":title_screen()
            else:open_page("pause",4)
        "help":open_page("controls",3)
        "save","travel":open_page("rest")
        "buy","forge":open_page("shop")
        "map":
            mode="play"
            if chart:chart.visible=false
        _:mode="play"
    audio.sfx("select")

func adjust(d:int)->void:
    if mode!="controls":return
    match cursor:
        0:music_level=clampf(snappedf(music_level+d*.1,.1),0,1)
        1:sounds_level=clampf(snappedf(sounds_level+d*.1,.1),0,1)
        2:shake_enabled=not shake_enabled
        _:return
    audio.set_levels(music_level,sounds_level)
    var pref:=ConfigFile.new()
    pref.set_value("settings","music",music_level)
    pref.set_value("settings","sounds",sounds_level)
    pref.set_value("settings","shake",shake_enabled)
    if not sandbox:pref.save("user://preferences.cfg")
    open_page("controls",cursor)
    audio.sfx("select")

func choose()->void:
    audio.sfx("confirm")
    match mode:
        "title":open_page(["new","load","controls","exit"][cursor])
        "exit":
            if cursor==1: _quit_clean()
            else:title_screen()
        "new":
            slot=cursor+1
            if slot_cache.has(slot):open_page("restart")
            else:begin(slot)
        "load":load_game(cursor+1)
        "restart":
            if cursor==1: begin(slot)
            else:close_menu()
        "pause":
            match cursor:
                0:mode="play"
                1:open_page("bag")
                2:open_page("map")
                3:open_page("notes")
                4:open_page("controls")
                5:
                    items=["保留本次游玩","放弃未存进度并返回"]
                    cursor=0
                    mode="home"
        "home":
            if cursor==1:title_screen()
            else:mode="play"
        "bag":
            if s.charms.is_empty():mode="play"
            else:
                tip(p.toggle(s.charms[cursor]),1.55)
                open_page("bag",cursor)
        "rest":
            match cursor:
                0:open_page("save",slot-1)
                1:
                    if has("lit"):open_page("travel")
                    else:tip("教堂的魂灯还没有点亮")
                2:open_page("bag")
                3:mode="play"
        "save":
            slot=cursor+1
            if slot_cache.has(slot):open_page("overwrite")
            else:write_game(slot)
        "overwrite":
            if cursor==1:write_game(slot)
            else:close_menu()
        "travel":
            if has("lit") and cursor>=0 and cursor<s.ways.size():
                var dest:String=s.ways[cursor]
                enter_room(dest,"rest")
                p.rest()
        "shop":
            match cursor:
                0:open_page("bag")
                1:open_page("buy")
                2:
                    if has("lit"):open_page("forge")
                    else:tip("点亮魂灯后，阿草才能替你重铸。")
                3:mode="play"
        "buy":
            if cursor==0:open_page("shop")
            elif s.gold<40:tip("还缺 %d 枚金币"%(40-s.gold))
            elif s.shield>=3:tip("临时护盾已经满了")
            else:
                s.gold-=40
                s.shield+=1
                open_page("shop")
                tip("临时护盾 +1，休息后重置")
        "forge":
            if cursor==0:open_page("shop")
            elif s.power>=4:tip("已经是最好的状态")
            elif s.ore<1 or s.gold<100:tip("矿石或金币不足")
            else:
                s.gold-=100
                s.ore-=1
                s.power+=1
                open_page("shop")
                tip("重铸完成　·　普通攻击 %d"%s.power)
                audio.sfx("soul")
        "controls":
            if cursor==4:close_menu()
            elif cursor==3:open_page("help")
            else:adjust(1)
        "help":close_menu()
        "notes":
            if cursor>0 and cursor<=s.notes.size():
                say("回响",[Lines.memory(s.notes[cursor-1])],"memory")
            else:mode="play"
        _:mode="play"

func _quit_clean()->void:
    mode="quit"
    audio.queue_free()
    await get_tree().create_timer(.25).timeout
    get_tree().quit()

func _menu_tick(dt:float)->void:
    if mode=="dialogue":
        talk_clock+=dt
        if keys.tap("accept") or keys.tap("back") or keys.tap("interact"):next_line(keys.tap("back"))
        return
    if mode in ["dead","end"]:
        game_time+=dt
        if game_time>.6 and (keys.tap("accept") or keys.tap("back")):
            if mode=="dead":revive()
            elif not is_instance_valid(curtain) or curtain.finish():title_screen()
        return
    if mode=="map":
        if keys.tap("map") or keys.tap("back"):close_menu()
        return
    if keys.tap("back") or (mode=="bag" and keys.tap("bag")):
        if mode!="title":close_menu()
        return
    if keys.tap("up") or keys.tap("down"):
        cursor=posmod(cursor+(-1 if keys.tap("up") else 1),maxi(1,items.size()))
        audio.sfx("select")
    if keys.tap("right") or keys.tap("left"):adjust(1 if keys.tap("right") else -1)
    if keys.tap("accept") or (mode=="bag" and keys.tap("song")):choose()

func _physics_process(dt:float)->void:
    if not booted or mode=="quit":return
    clock+=dt
    toast_left=maxf(0.,toast_left-dt)
    ui.queue_redraw()
    if chart:
        var want:bool=mode=="play" and minimap and has("map")
        if mode!="map":
            if want!=chart_mini or (want and not chart.visible):
                chart.set_mini(want)
                chart_mini=want
            chart.visible=want
    if mode!="play":
        if mode=="title":
            t+=dt
            air.queue_redraw()
        _menu_tick(dt)
        return
    if hitstop>0:
        hitstop-=dt
        return
    if keys.tap("pause"):open_page("pause");return
    if keys.tap("bag"):open_page("bag");return
    if keys.tap("map"):open_page("map");return
    if keys.tap("mini"):
        minimap=not minimap
        if not has("map"):tip("点亮教堂魂灯后启用地图")
    var pad:Dictionary=keys.gamepad()
    if not override_controls.is_empty():pad.merge(override_controls,true)
    play_tick(dt,pad)

func play_tick(dt:float,pad:Dictionary)->void:
    t+=dt
    s.time+=dt
    var climbing:bool=pad.up and mechanisms.wall_side!=0 and pad.x*mechanisms.wall_side>0
    if pad.interact and not (pad.attack and pad.up):
        _find_near()
        if not near.is_empty() and not (climbing and near.tag=="door" and near.data in ["right","left"]):
            interact()
            return
    if pad.interact and near.is_empty() and room_clock>1.0 and not pad.up:tip(p.goal(),2.6)
    if pad.cycle:cycle_form()
    if pad.toggle:toggle_form()
    for move:String in ["song","dream","moon","dash"]:
        if not pad[move]:continue
        var key:=move
        if key=="moon":key="moonstep"
        if key=="dash" and (room.region==6 or room.id=="1-22") and has("swim"):key="swim"
        if not has(key):continue
        recent_gate=key
        gate_time=5
        if move in ["song","dream"]:
            audio.sfx("soul")
            ring(player.origin(),300,Color("afe8f8"),.76)
            if key=="dream" and near.get("tag")=="pickup" and near.data.id.begins_with("memory"):
                interact()
                return
        if move=="moon" and form_id=="chain" and gear(26):
            var target=nearest(player.origin(),900)
            if target:
                player.position=target.position-Vector2(87*player.facing,138)
                player.invul=.34
    mechanisms.advance(dt)
    if mode!="play":return
    player.tick(dt,self,pad)
    if mode!="play":return
    _fight(dt)
    if mode!="play":return
    _scene_tick(dt)
    if not shake_enabled:world.position=Vector2.ZERO
    _find_near()
    if near.get("tag")=="door" and room_clock>.48 and not danger_lock:
        var side:String=near.data
        if not climbing and ((side=="left" and pad.x<-.3 and player.position.x<54) or (side=="right" and pad.x>.3 and player.position.x>1866)):
            if not locked(side):_pass(side)
        elif side=="down" and keys.tap("down") and player.grounded:_pass(side)
