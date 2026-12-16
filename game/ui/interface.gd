extends "res://art/ink.gd"

const PAPER:=Color("fcf8e9")
const GOLD:=Color("eecf91")
const SILVER:=Color("a4bfcb")
const ICE:=Color("a9faff")
const NIGHT:=Color("07101e")
const SECTIONS:=["","枝江废都","烛夜之林","永夜古堡","银月荒沙","雪上云海","蓝色深渊","四季树庭","远航飞艇","终曲"]
const TITLES:={"new":"开启旅程","load":"读取旅程","restart":"从梦中醒来？","save":"保存旅程","overwrite":"覆盖这段旅程？","exit":"离开枝江？","home":"返回标题？","pause":"稍作停留","controls":"设置","help":"操作说明","rest":"魂灯","shop":"守灯人的小店","forge":"重铸帷幕之末","buy":"旅途补给","bag":"行囊与护符","travel":"魂灯回传","notes":"旅途记录"}
const ROWS:=8
var g
var mouse_pos:Vector2
var body:=SystemFont.new()
var title:=SystemFont.new()

func _init()->void:
    body.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","SimHei"])
    title.font_names=PackedStringArray(["STZhongsong","STSong","SimSun","Microsoft YaHei UI"])
    title.font_weight=600

const PAD_WORDS={"S + K":"↓ + A","A / D":"左摇杆","左 Shift":"LB","Shift":"LB","Tab 小地图":"视图键开地图","M 地图":"视图键地图","按 F":"按 Y","F 拾取":"Y 拾取","按 W":"按 ↑","和 W":"和 ↑","按 K":"按 A","K 跳跃":"A 跳跃","J 挥击":"X 挥击","按 I":"按左摇杆","按 L":"按右摇杆","按 R":"按 RB","按 C":"按 B","按 U":"按住右摇杆 + →","按 N":"按住右摇杆 + ←","按 H":"按住右摇杆 + ↓","按 Q":"按住右摇杆 + A","按 Z":"按住右摇杆 + ↑","N 变猫":"右摇杆 + ← 变猫","H 下砸":"右摇杆 + ↓ 下砸","Q 碎月":"右摇杆 + A 碎月","U 梦剑":"右摇杆 + → 梦剑","Z 回声":"右摇杆 + ↑ 回声","Z 唱歌":"右摇杆 + ↑ 唱歌"}

func text(line:String,x:float,y:float,fs:int,col:=PAPER,limit:=1650.0,style:=false,anchor:=0)->void:
    if g.keys.pad_mode and g.mode in ["play","dialogue"]:
        for phrase:String in PAD_WORDS:
            if phrase in line:line=line.replace(phrase,PAD_WORDS[phrase])
    var f:=title if style else body
    var size:=f.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
    if size>limit:
        fs=floori(fs*limit/size)
        size=f.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
    var at:=Vector2(roundf(x-(anchor+1)*.5*size),roundf(y))
    draw_string(f,at+Vector2(0,maxf(2,fs*.038)),line,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,Color(NIGHT,.78*col.a))
    draw_string(f,at,line,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,col)

func gem(x:float,y:float,r:float,c:=GOLD)->void:
    shape([[x,y-r],[x+r*.54,y],[x,y+r],[x-r*.54,y]],c)

func ornament(x:float,y:float,w:float,inverted:=false)->void:
    for d in [-1,1]:
        draw_set_transform(Vector2(x,y),0,Vector2(d,-1 if inverted else 1))
        stroke([[11,0],[w*.3,-4,w*.72,3,w,0]],Color(GOLD,.55),1.5)
        stroke([[17,-4],[57,-43,109,9,138,-19],[153,-35,129,-39,133,-25]],Color(GOLD,.86),2.0)
        shape([[21,-9],[34,-23,49,-35,70,-32],[48,-24,49,-13,21,-9]],GOLD)
        shape([[68,-19],[90,-39,117,-16,124,-32],[124,-17,94,-15,68,-19]],Color(GOLD,.8))
        stroke([[21,-12],[37,-42,2,-48,26,-74],[19,-44,54,-51,35,-32]],GOLD,2)
        gem(163,-6,6)
        gem(w-14,0,5)
    draw_set_transform(Vector2.ZERO)
    gem(x,y-8*(-1 if inverted else 1),18)
    gem(x,y-42*(-1 if inverted else 1),6)

func rows_from()->int:
    return clampi(g.cursor-ROWS/2,0,maxi(0,g.items.size()-ROWS))

func row_y(index:int)->float:
    if g.mode=="title":return 649+index*73
    if g.mode=="help":return 860
    return 563+(index-rows_from()-(mini(ROWS,g.items.size())-1)*.5)*66
func split()->bool:
    return g.mode in ["notes","bag","pause","shop","travel","rest"]
func hover()->int:
    if g.mode not in TITLES and g.mode!="title":return -1
    if absf(mouse_pos.x-(625 if split() else 960))>(302 if split() else 375):return -1
    for i in range(rows_from(),mini(g.items.size(),rows_from()+ROWS)):
        if absf(mouse_pos.y-row_y(i))<=31:return i
    return -1

func options()->void:
    var x:=625 if split() else 960
    var extent:=250 if split() else (160 if g.mode=="title" else 334)
    var first:=rows_from()
    for i in range(first,mini(g.items.size(),first+ROWS)):
        var active:bool=g.cursor==i
        var y:=row_y(i)
        if active:
            glow(Vector2(x,y),70,GOLD,.17,Vector2(extent*.022,.87))
            for side in [-1,1]:
                draw_set_transform(Vector2(x+side*(extent+5*sin(g.clock*3)),y),0,Vector2(side,1))
                shape([[0,0],[12,-4,23,-11,40,-8],[28,-1,16,5,0,0]],GOLD)
                shape([[7,5],[24,4,29,12,55,0],[43,15,18,14,7,5]],Color(GOLD,.7))
                gem(-6,0,5)
            draw_set_transform(Vector2.ZERO)
        var c:=GOLD if active else Color("dae6e8")
        if g.mode=="load" and not g.slot_cache.has(i+1) and not active:c=Color(SILVER,.55)
        var label:String=g.items[i]
        if active and g.mode=="controls" and i<3:label="‹    "+label+"    ›"
        text(label,x,y+12,39 if g.mode=="title" else 33,c,extent*1.88,true)
    if g.items.size()>ROWS:
        text("%02d   /   %02d"%[g.cursor+1,g.items.size()],x,875,24,SILVER)

func _title_screen()->void:
    gradient(Vector2.ZERO,Vector2(1920,1080),Color(NIGHT,.07),Color(NIGHT,.69))
    glow(Vector2(960,504),723,NIGHT,.84,Vector2(1.34,1.22))
    glow(Vector2(960,365),410,Color("71dbef"),.20,Vector2(1.75,.8))
    ornament(960,230,464)
    for i in 4:
        text("魂灵之歌"[i],960+(i-1.5)*196,411,166,PAPER,186,true)
    text("S  O  N  G       O  F       S  O  U  L  S",960,482,24,GOLD)
    ornament(960,525,387,true)
    options()
    text("方向键  选择　　 A  确认" if g.keys.pad_mode else "W / S   选择　　 Enter   确认　　 F11   全屏",960,1024,23,SILVER)
    text("试玩版   0.2",1849,1024,21,Color(SILVER,.78),210,false,1)

func _page()->void:
    draw_rect(Rect2(0,0,1920,1080),Color(NIGHT,.87))
    glow(Vector2(962,403),608,Color("628eb2"),.17,Vector2(1.67,1))
    ornament(960,136,487)
    text(TITLES[g.mode],960,235,66,PAPER,1150,true)
    var sub:String={"new":"选择一个位置开始新旅程","restart":"旧的记录会保留到你手动存档时","load":"选择一盏曾经停留过的魂灯","overwrite":"确认后将写入第 %d 个位置"%g.slot,"exit":"未保存的旅程将会丢失","home":"只有在魂灯旁保存过的记录可以继续","controls":"左右调整音量与镜头震动","save":"选择保存位置","forge":"当前攻击力  %d    ·    金币  %d    ·    矿石  %d"%[g.s.power,g.s.gold,g.s.ore],"buy":"金币  %d    ·    临时护盾  %d / 3"%[g.s.gold,g.s.shield]}.get(g.mode,"")
    if sub!="":text(sub,960,319,28,SILVER)
    if g.mode=="help":
        var hints:=["A / D    移动     K 或空格    跳跃     S + K    落下     F / E / W    互动","J    挥击     W / S + J    上挑 / 空中下劈     长按 C    治疗","Shift    冲刺     N    白猫     H    下砸     Q    碎月     Z    回声     U    梦剑","L    切换形态     R    开启或结束形态     I    护符装配","M    地图     Tab    小地图     Esc    暂停     F11    全屏","在魂灯休息后选择「保存旅程」。战败会回到最后休息处。"]
        if g.keys.pad_mode:
            hints=["左摇杆    移动     A    跳跃     X    挥击     Y    互动     B    治疗","LB    冲刺     RB    开启或结束形态      按右摇杆    切换形态","按住右摇杆 + 上 / 下 / 左 / 右 / A    回声 / 下砸 / 白猫 / 梦剑 / 碎月","按左摇杆    护符     视图键    地图     菜单键    暂停","在魂灯旁手动保存，战败后回到最后休息处。"]
        for i in hints.size(): text(hints[i],960,362+i*76,32,PAPER,1420)
    if split():
        draw_line(Vector2(960,306),Vector2(960,842),Color(GOLD,.38),1.4,true)
        gem(960,315,9)
        gem(960,836,9)
        _details()
    options()
    ornament(960,917,496,true)
    text("A  确认　　 B  返回" if g.keys.pad_mode else "W / S   选择　　 Enter   确认　　 Esc   返回",960,1030,24,SILVER)

func _details()->void:
    var s:Dictionary=g.s
    var name_:String=g.room.name
    var line:String=g.p.goal()
    var meta:="踏足 %d 处　 ·　 魂灯 %d 盏"%[s.visited.size(),s.ways.size()]
    var c:=ICE
    var more:=""
    if g.mode=="bag":
        var used:=0
        for n in s.worn:
            if n in g.p.BLUE:used+=1
        meta="蓝槽  %d / %d　　 紫槽  %d / %d"%[used,s.blue,s.worn.size()-used,s.purple]
        name_="空荡荡的行囊"
        line="跟着微光寻找护符"
        if not s.charms.is_empty():
            var k:int=s.charms[g.cursor]
            name_=g.p.title("c"+str(k))
            c=ICE if k in g.p.BLUE else Color("e3b6ff")
            line=g.p.DESCR[k]
            more="确认卸下" if g.gear(k) else "确认装备"
        more+="\n花瓣  %d　 蝶翼  %d　 扩容碎片  %d / 3"%[s.petals,int((s.max_mp-100)/10),s.blue_plus%3]
    elif g.mode=="travel":
        var id:String=s.ways[g.cursor]
        name_=g.atlas.rooms[id].name
        meta=SECTIONS[g.atlas.rooms[id].region]
        line="你正在这里" if id==g.room.id else "回到这里的魂灯旁"
    elif g.mode=="notes":
        if g.cursor==0:name_="下一步"
        elif g.cursor<=s.notes.size():
            name_="魂石里的回声"
            line="确认重温记忆"
        else:
            name_="已经掌握"
            var owned:=PackedStringArray()
            for k in g.p.TIPS:
                if g.has(k) and k not in ["hp","mp","ore","blue_plus"]:owned.append(g.p.title(k))
            owned.append_array(PackedStringArray(s.forms.map(func(k):return g.p.title(k))))
            line="　".join(owned.slice(0,5))
            more="　".join(owned.slice(5,11))+"\n"+"　".join(owned.slice(11))
    elif g.mode=="rest":
        name_="魂灯已点亮"
        line=["休息只会更新复活点，请手动存档","可以回到休息过的魂灯" if g.has("lit") else "和阿草一起点亮教堂魂灯后解锁","调整护符，为下一段路做准备","继续出发"][g.cursor]
    elif g.mode=="shop":
        name_="阿草"
        line=["查看并更换护符","获得一格临时护盾，休息时重置","1 矿石与 100 金币换取 1 点攻击力","路上小心。"][g.cursor]
        meta="金币 %d　 矿石 %d　 攻击 %d"%[s.gold,s.ore,s.power]
    if g.mode=="pause":
        more="金币 %d　 矿石 %d　 攻击 %d"%[s.gold,s.ore,s.power]
    var x:=1323
    glow(Vector2(x,393),108,c,.18)
    draw_arc(Vector2(x,393),44,0,TAU,48,Color(c,.66),2,true)
    gem(x,393,29,c)
    text(name_,x,530,43,PAPER,620,true)
    text(line,x,612,30,c,628)
    var lines:=more.split("\n")
    for i in lines.size(): text(lines[i],x,675+46*i,26,PAPER,625)
    text(meta,x,790,27,GOLD,606)

func _bar(x:float,y:float,w:float,h:float,pct:float,c:Color)->void:
    draw_rect(Rect2(x-3,y-3,w+6,h+6),Color(NIGHT,.8))
    draw_rect(Rect2(x-3,y-3,w+6,h+6),Color(GOLD,.7),false,1.3)
    draw_rect(Rect2(x,y,w*clampf(pct,0,1),h),c)
    for d in [x-4,x+w+4]:gem(d,y+h/2,h+3)

func _hud()->void:
    var s:Dictionary=g.s
    gradient(Vector2.ZERO,Vector2(1920,214),Color(NIGHT,.72),Color(NIGHT,0))
    glow(Vector2(187,66),242,NIGHT,.7,Vector2(1.46,.73))
    for i in range(s.max_hp+s.shield):
        var x:=86+i*49
        var c:=Color("d5fbff") if i<s.hp else (GOLD if i>=s.max_hp else Color("213342"))
        if i<s.hp:glow(Vector2(x,69),50,ICE,.24)
        draw_set_transform(Vector2(x,71))
        shape([[0,20],[-25,7,-13,-3,-18,-15],[-10,-14,-8,-9,-6,-6],[-7,-12,-3,-22,0,-29],[5,-19,6,-12,6,-6],[11,-10,11,-15,18,-15],[15,-3,24,6,0,20]],c,2.4,Color("87afbf") if i>=s.hp else NIGHT)
        shape([[0,16],[-6,9,-7,3,0,-6],[8,4,5,7,0,16]],Color("588399" if i<s.hp else "496573"))
        draw_set_transform(Vector2.ZERO)
    var c:Color=ICE if g.form_id=="" else g.form_color()
    _bar(76,115,235,10,float(s.energy)/s.max_mp,c)
    text(str(int(s.energy))+" / "+str(s.max_mp),337,129,24,c,200,false,-1)
    if g.charge_time>0:text(g.last_charge,480,130-(.62-g.charge_time)*46,26,Color(ICE,minf(1,g.charge_time*3)))
    gem(82,164,14)
    text(str(s.gold),101,174,25,GOLD,190,false,-1)
    if s.active!="":
        var hint:String=("◇  " if g.form_id=="" else "◆  ")+g.p.title(s.active)
        if s.energy>=s.max_mp:hint+="   RB" if g.keys.pad_mode else "   R"
        text(hint,212,174,24,g.p.HUES[s.active],316,false,-1)
    text(SECTIONS[g.room.region],1840,66,23,GOLD,350,false,1)
    text(g.room.name,1840,106,36,PAPER,390,true,1)
    if g.prompt!="":
        var pt:Vector2=g.near.pos
        var x:=clampf(pt.x,270,1650)
        var y:=maxf(173,pt.y-(266 if g.near.tag=="talk" else 223))+4*sin(2.9*g.t)
        var prefix:="Y   " if g.keys.pad_mode else "F   "
        if g.near.tag=="door" and (g.locked(g.near.data) or g.danger_lock or " · " in g.prompt):prefix=""
        var label:String=prefix+g.prompt
        glow(Vector2(x,y),96,NIGHT,.97,Vector2(3.9,.80))
        glow(Vector2(x,y),68,NIGHT,.76,Vector2(4.1,.73))
        text(label,x,y+10,29,PAPER if prefix!="" else GOLD,505)
        gem(x,y+41,9)
    if is_instance_valid(g.boss):
        glow(Vector2(960,981),109,NIGHT,.83,Vector2(6.1,1))
        text(g.boss.title(),960,985,33,PAPER,630,true)
        _bar(615,1012,690,9,float(g.boss.hp)/g.boss.max_hp,Color("fda581") if g.boss.phase_index()==2 else GOLD)
    elif g.danger_lock:
        text("封  锁　　 %d / 2"%g.wave,960,76,30,GOLD)
    if g.fade>0:draw_rect(Rect2(0,0,1920,1080),Color(NIGHT,g.fade*2.8))

func _talk()->void:
    if g.texts.is_empty():return
    gradient(Vector2(0,504),Vector2(1920,816),Color(NIGHT,0),Color(NIGHT,.95))
    draw_rect(Rect2(0,816,1920,264),Color(NIGHT,.95))
    text(g.speaker,960,761,43,GOLD,1100,true)
    for d in [-1,1]:
        draw_line(Vector2(960+360*d,751),Vector2(960+671*d,751),Color(GOLD,.67),1.6,true)
        gem(960+352*d,751,12)
    var line:String=g.texts[0]
    var count:=floori(line.length()*minf(1,g.talk_clock/minf(maxf(line.length()*.024,.01),.92)))
    var lines:=line.left(count).split("\n")
    for i in lines.size():text(lines[i],960,864+63*i,36,PAPER,1514)
    text("A   继续　　 B   跳过" if g.keys.pad_mode else "F   继续　　 Esc   跳过",1570,1019,24,SILVER)
    gem(960,1006+5*sin(g.clock*4),11)

func _draw()->void:
    if not g or not g.booted:return
    match g.mode:
        "title":_title_screen()
        "map","end":return
        "dialogue":_talk()
        "play":_hud()
        "dead":
            draw_rect(Rect2(0,0,1920,1080),Color(NIGHT,.77))
            ornament(960,302,414)
            text("魂灯尚在",960,491,114,PAPER,1100,true)
            text("回到"+g.atlas.rooms[g.s.camp].name+"　·　已取得的物品和能力仍会保留",960,601,37,GOLD)
            if g.game_time>.6:text(("A" if g.keys.pad_mode else "Enter")+"　醒来",960,852,29,PAPER)
        "quit":return
        _: _page()
    if g.toast_left>0 and g.mode not in ["title","dialogue","dead","end"]:
        var y:=996 if g.mode=="play" else 943
        if g.boss and g.mode=="play":y=190
        var a:=minf(1,g.toast_left*3.5)
        glow(Vector2(960,y),104,NIGHT,.96*a,Vector2(8.25,.72))
        text(g.toast_line,960,y+9,28,Color(PAPER,a),1450)
