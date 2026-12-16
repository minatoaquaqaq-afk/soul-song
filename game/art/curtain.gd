extends "res://art/ink.gd"

## The dawn score runs at 125 bpm. Six bars from the last lamp to the bow.
const Ink = preload("res://art/ink.gd")
const Resident = preload("res://art/resident.gd")
const Soul = preload("res://player/hero_art.gd")
const BEAT := 60.0/125.0
const END := BEAT * 24
const BAND := ["珈乐","贝拉","嘉然","向晚","乃琳"]
const RAYS := [Color("cfa4ff"),Color("ff916b"),Color("ffd4bd"),Color("85faff"),Color("d9ecff")]
const GOLD := Color("ffc784")
const WHITE := Color("fff5d3")
const WINE := Color("391a3a")
const INDIGO := Color("13132d")
const VIOLET := Color("603351")
const NIGHT := Color("090d20")
const SCREEN := Rect2(0,0,1920,1080)
const EYE := Vector2(960,385)

var g
var _film := Node2D.new()
var _cast: Array[Node2D] = []
var _hero := Soul.new()
var _arc := Ink.new()
var _front := Ink.new()
var _jets := Ink.new()
var _actors:Array[Node2D]=[]
var _cel:=0.
var _veil := Ink.new()
var _body := SystemFont.new()
var _serif := SystemFont.new()
var _rng := RandomNumberGenerator.new()
var _elapsed := 0.0
var _lights := []
var _ending_line := ""

func _ready()->void:
    z_index=34
    _body.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","SimHei"])
    _serif.font_names=PackedStringArray(["STZhongsong","STSong","SimSun","Microsoft YaHei UI"])
    _serif.font_weight=600
    _ending_line="走过 %d 处　 ·　 收集 %d 枚护符　 ·　 旅程 %02d 时 %02d 分"%[g.s.visited.size(),g.s.charms.size(),int(g.s.time/3600),int(g.s.time/60)%60]
    add_child(_film)
    _build_hall()
    _layer(_arc,_moving_lights)
    _layer(_jets,_sparks)
    for i in BAND.size():
        var spot:=_spot(i)
        var person:=_person(BAND[i],spot,1 if i<=2 else -1,1.58)
        _cast.append(person)
    _layer(Ink.new(),_stands)
    _layer(_front,_fans)
    _person("阿草",Vector2(702,1030),1,1.03)
    _person("小阿草",Vector2(840,1034),1,1.19)
    _person("小阿草",Vector2(965,1024),-1,1.35)
    _hero.position=Vector2(1124,1024)
    _hero.scale=Vector2.ONE*1.33
    _film.add_child(_hero)
    add_child(_veil)
    _veil.draw.connect(_fade)
    _process(0.)

# Compose the static vector layers once at the design resolution. The live
# spotlights and characters use the same camera transforms above this pass.
func _build_hall()->void:
    var hall:=SubViewport.new()
    hall.size=Vector2i(1920,1080)
    hall.disable_3d=true
    hall.render_target_update_mode=SubViewport.UPDATE_ONCE
    add_child(hall)
    for handler in [_stadium,_dais]:
        var node:=Ink.new()
        hall.add_child(node)
        node.draw.connect(handler.bind(node))
    var set_piece:=Sprite2D.new()
    set_piece.texture=hall.get_texture()
    set_piece.centered=false
    _film.add_child(set_piece)

func _draw()->void:
    draw_rect(SCREEN,NIGHT)

func _layer(node:Node2D,fn:Callable)->void:
    _film.add_child(node)
    node.draw.connect(fn.bind(node))

func _person(id:String,at:Vector2,face:int,size_:float)->Node2D:
    var p:=Resident.new()
    p.position=at
    p.who=id
    p.facing=face
    p.scale=Vector2.ONE*size_
    _film.add_child(p)
    p.set_process(false)
    _actors.append(p)
    return p

func _spot(i:int)->Vector2:
    return Vector2(960+(i-2)*265,687-abs(i-2)*18)

func finish()->bool:
    if _elapsed>=END:return true
    _elapsed=END
    _process(0.)
    return false

func _process(delta:float)->void:
    _elapsed+=delta
    var beat:=_elapsed/BEAT
    # Change the drawings on twos while the camera and the light show move continuously.
    _cel+=delta
    if _cel>=1./30. or delta==0:
        for actor in _actors:actor._process(_cel)
        _hero.step(_cel,Vector2.ZERO,true,-1)
        _cel=0.
    var zoom:=lerpf(1.42,1,smoothstep(3.,15.,beat))
    _film.scale=Vector2.ONE*zoom
    _film.position=Vector2(960,533)*(1.-zoom)
    _film.visible=beat>=3.45
    for i in _cast.size():
        var beat_angle:float=beat*PI-.23*i
        var amp:=sin(beat_angle)
        var bow:=smoothstep(17.,18.5,beat)-smoothstep(19.5,21.,beat)
        _cast[i].rotation=.028*amp+.09*bow*signf(2.5-i)
        _cast[i].scale=Vector2.ONE*(1.60 if i!=2 else 1.75)+Vector2(0,-.022*amp-.16*bow)
    _arc.queue_redraw()
    _jets.queue_redraw()
    _front.queue_redraw()
    _veil.queue_redraw()

func _star(a,at:Vector2,r:float,tone:Color)->void:
    var v:=Vector2(r,r)*.18
    var h:=Vector2(r,0)
    var k:=Vector2(0,r*1.5)
    var w:=Vector2(v.x,-v.y)
    a.draw_colored_polygon(PackedVector2Array([at-k,at+w,at+h,at+v,at+k,at-w,at-h,at-v]),tone)

func _stadium(a)->void:
    _rng.seed=20220306
    a.gradient(Vector2.ZERO,Vector2(1920,590),Color("191632"),Color("eb7f73"))
    a.glow(EYE,790,Color("ff9861"),.86,Vector2(1.2,.94))
    for i in 310:
        var pt:=Vector2(_rng.randf_range(0,1920),_rng.randf_range(5,530))
        if i%9==0:_star(a,pt,_rng.randf_range(2,9),Color(WHITE,.72))
        else:a.draw_circle(pt,_rng.randf_range(.5,2.6),Color(WHITE,_rng.randf_range(.3,.95)),true,-1,true)
    # The outer rim of the stadium is a crossed steel lattice.
    var ribs:Array[Vector2]=[]
    for i in 91:
        var x:=i*24.-120.
        var y:=-14.+.000245*(x-960)*(x-960)
        ribs.append(Vector2(x,y))
    for i in range(5,ribs.size()):
        a.draw_line(ribs[i]-Vector2(0,69),ribs[i-5],INDIGO,10,true)
        a.draw_line(ribs[i-5]-Vector2(0,69),ribs[i],INDIGO,8,true)
        a.draw_line(ribs[i-5]-Vector2(0,65),ribs[i],VIOLET,1.4,true)
    for j in [0,69]:
        var path:=PackedVector2Array()
        for point in ribs:path.append(point-Vector2(0,j))
        a.draw_polyline(path,INDIGO,23,true)
        a.draw_polyline(path,Color("94506a"),2,true)
    for i in ribs.size():
        if i%2!=0:continue
        var pt:=ribs[i]+Vector2(0,9)
        a.glow(pt,71,GOLD,.6)
        a.draw_circle(pt,5,WHITE,true,-1,true)
    # A five-petal light window carries the colours of the rescued voices.
    a.glow(EYE,520,Color("ffbc71"),.87)
    a.draw_circle(EYE,276,Color("ffc47c"),true,-1,true)
    for r in [142,194,218,266,286,312]:
        a.draw_arc(EYE,r,0,TAU,124,Color(WHITE,.76),3.4,true)
    for j in 60:
        var d:=Vector2.from_angle(TAU*j/60.)
        a.draw_line(EYE+d*288,EYE+d*(341 if j%3==0 else 300),Color(WHITE,.9),2.8,true)
        if j%3==0:_star(a,EYE+d*348,6,WHITE)
    for j in 5:
        a.draw_set_transform(EYE,TAU*j/5.)
        a.shape([[0,-26],[-81,-80,-109,-163,0,-257],[109,-163,81,-80,0,-26]],Color(RAYS[j],.56),5,WHITE)
        a.shape([[0,-43],[-58,-93,-38,-154,0,-199],[38,-154,58,-93,0,-43]],Color(WHITE,.81),3,WHITE)
        a.draw_set_transform(EYE,TAU*(j+.5)/5.)
        a.shape([[0,-128],[-7,-158,-18,-185,0,-240],[18,-185,7,-158,0,-128]],WHITE)
    a.draw_set_transform(Vector2.ZERO)
    _star(a,EYE,29,WHITE)
    # Winding tiers of distant seats and coloured light sticks, cached at rest.
    for side in [-1,1]:
        a.draw_set_transform(Vector2(960,0),0,Vector2(side,1))
        for j in 4:
            var u:=j*90
            var edge:=[[320,538+u],[511,523+u,782,372+u,980,321+u]]
            a.shape(edge+[[982,845+u],[320,845+u]],INDIGO.lerp(VIOLET,.69-j*.21))
            a.stroke(edge,WINE,22)
            a.stroke(edge,GOLD,3.5)
            var sticks:Array[PackedVector2Array]=[]
            for _j in 15:sticks.append(PackedVector2Array())
            for i in 109:
                var mark:=Vector2(320,538+u).bezier_interpolate(Vector2(511,523+u),Vector2(782,372+u),Vector2(980,321+u),i/109.)
                var accent:=_rng.randi()%5
                for z in 3:
                    var p:=mark+Vector2(_rng.randf_range(-4,4),_rng.randf_range(16,77))
                    var end:=p+Vector2(_rng.randf_range(-2,2),-5)
                    var batch:=accent*3+_rng.randi_range(0,2)
                    sticks[batch].append(p)
                    sticks[batch].append(end)
                if i%9==0:a.glow(mark,49,GOLD,.34)
            for i in 15:
                a.draw_multiline(sticks[i],Color(RAYS[i/3],.34+.31*(i%3)),2,true)
        for j in 3:
            var x:=633+j*148.
            var b:=52+j*68.
            a.draw_line(Vector2(x,b),Vector2(x,337),INDIGO,4,true)
            a.draw_rect(Rect2(x-32,252,64,22),INDIGO)
            for i in 3:
                var y:=272+i*61.
                a.draw_rect(Rect2(x-25,y,50,58),INDIGO)
                a.draw_circle(Vector2(x,y+28),18,VIOLET)
                a.draw_circle(Vector2(x,y+28),12,WINE)
    a.draw_set_transform(Vector2.ZERO)
    a.glow(Vector2(960,624),826,Color("fff0b2"),.7,Vector2(1,.24))
    for i in 5:
        a.glow(_spot(i)-Vector2(0,170),241,RAYS[i],.52)
    for i in 8:
        var x:=960.+(1 if i<4 else -1)*(458+(i%4)*149)
        var top:=Vector2(x,.000245*(x-960)*(x-960))
        a.glow(top,105,WHITE,.69)
        _star(a,top,17,WHITE)

func _moving_lights(a)->void:
    var beat:=_elapsed/BEAT
    var flash:=pow(.5+.5*cos(beat*TAU),2)
    for i in 8:
        var sign_x:=1 if i<4 else -1
        var j:=i%4
        var x:=960.+sign_x*(458+j*149)
        var top:=Vector2(x,.000245*(x-960)*(x-960))
        var base:=Vector2(x-sign_x*(240+211*sin(_elapsed*1.48+.71*j)),606)
        var c:Color=RAYS[i%5]
        var v:=Vector2(104+j*19,0)
        var off:=Vector2(7,0)
        a.draw_polygon(PackedVector2Array([top-off,top+off,base+v,base-v]),PackedColorArray([Color(c,.48),Color(c,.48),Color(c,0.),Color(c,0.)]))
    a.glow(EYE,412,WHITE,.23+flash*.22)

func _sparks(a)->void:
    var beat:=_elapsed/BEAT
    var flare:=smoothstep(5.,8.,beat)*(1.-smoothstep(17.,20.,beat))
    if flare<=0:return
    for j in 4:
        var x:float=[87.,274.,1646.,1833.][j]
        var fire:=Vector2(x,612)
        a.glow(fire,171,Color("ff9b39"),.55*flare,Vector2(1,1.8))
        for i in 33:
            var spark:=fposmod(i*.647+_elapsed*1.16+.17*j,1.)
            var speed:=Vector2(sin(i*31+j*55)*115,-(321+(i*97)%425))
            var q:=fire+speed*spark+Vector2(0,202*spark*spark)
            var c:=Color(WHITE,flare*(1-spark))
            a.draw_line(q,q-(speed+Vector2(0,404*spark))*.035,c,2.8,true)
            if i%4==0:_star(a,q,5,c)

func _dais(a)->void:
    a.draw_rect(Rect2(0,634,1920,446),INDIGO)
    a.gradient(Vector2(0,623),Vector2(1920,998),Color("53233e"),NIGHT)
    a.ellipse(Vector2(960,713),Vector2(1100,137),WINE,4.5,GOLD)
    a.ellipse(Vector2(960,685),Vector2(1100,128),Color("6a3443"),3,GOLD)
    a.ellipse(Vector2(960,663),Vector2(1100,119),Color("9b5260"),3,WHITE)
    a.ellipse(Vector2(960,661),Vector2(1004,99),Color("592445"),3,GOLD)
    a.ellipse(Vector2(960,658),Vector2(953,88),Color("2d1c3e"),2,GOLD)
    for i in 5:
        var pt:=_spot(i)
        var c:Color=RAYS[i]
        a.glow(pt,201,c,.56,Vector2(1,.24))
        a.ellipse(pt,Vector2(108,13),Color(c,.45),2,c)
        a.ellipse(pt,Vector2(89,9),Color(WHITE,.43))
    for j in range(-13,14):
        var q:=Vector2(960,707)+Vector2.from_angle(PI/2+.078*j)*Vector2(1090,119)
        a.draw_circle(q,5,WHITE,true,-1,true)
        a.glow(q,48,GOLD,.61)
    for side in [-1,1]:
        for j in 2:
            var x:float=960.+side*(753+116*j)
            var y:=680.-14*j
            a.shape([[x-59,y],[x-39,y-51],[x+48,y-51],[x+68,y],[x+62,y+8],[x-51,y+8]],INDIGO,5,NIGHT)
            a.draw_line(Vector2(x-44,y-43),Vector2(x+48,y-43),VIOLET,3,true)
    # The front rail is broken into a small, warm island for the old friends.
    a.ellipse(Vector2(960,1042),Vector2(634,77),Color("452844"),3,GOLD)
    a.glow(Vector2(960,988),512,GOLD,.24,Vector2(1,.31))
    _rng.seed=204
    _lights.clear()
    for row in 4:
        for j in 39:
            var x:=j*51.+_rng.randf_range(-13,14)
            if absf(x-960)<269+row*66:continue
            var y:=848.+row*66+_rng.randf_range(-23,26)-absf(x-960)*.045
            var c:=INDIGO.lerp(Color("04091b"),row*.33)
            var size:=_rng.randf_range(24,38)+row*4.
            var pos:=Vector2(x,y)
            a.ellipse(pos+Vector2(0,size*1.73),Vector2(size*1.36,size*1.61),c)
            a.draw_circle(pos,size,c,true,-1,true)
            a.draw_arc(pos,size,-PI*.76,-PI*.23,16,Color(VIOLET,.8),2.8,true)
            if j%4!=1:
                _lights.append([pos+Vector2(size*.85,-4),RAYS[_rng.randi()%5],36.+row*6.,row])

func _stands(a)->void:
    for i in 5:
        var face:=1 if i<=2 else -1
        var origin:=_spot(i)+Vector2(91*face,3)
        a.draw_set_transform(origin,0,Vector2(face,1))
        a.ellipse(Vector2.ZERO,Vector2(26,5),NIGHT,2,GOLD)
        a.draw_line(Vector2.ZERO,Vector2(0,-158),NIGHT,8,true)
        a.draw_line(Vector2(-1,-2),Vector2(-1,-153),GOLD,2,true)
        a.draw_line(Vector2(18,-143),Vector2(-24,-159),NIGHT,8,true)
        a.draw_line(Vector2(15,-145),Vector2(-24,-161),GOLD,1.8,true)
        a.draw_circle(Vector2(0,-150),6,GOLD,true,-1,true)
        a.ellipse(Vector2(-28,-160),Vector2(13,10),VIOLET,3,NIGHT,.33)
        a.draw_line(Vector2(-27,-168),Vector2(-33,-152),WHITE,2,true)
    a.draw_set_transform(Vector2.ZERO)

func _fans(a)->void:
    var beat:=_elapsed/BEAT
    for i in _lights.size():
        var l:Array=_lights[i]
        var q:Vector2=l[0]
        var c:Color=l[1]
        var v:Vector2=Vector2.from_angle(-PI/2+.65*sin(beat*PI+i*.15+l[3]*.36))*l[2]
        a.draw_line(q+v*.19,q+v,Color(c,.18),14,true)
        a.draw_line(q+v*.19,q+v,c,7,true)
        a.draw_line(q+v*.19,q+v,Color(WHITE,.84),2,true)
        if i%9==1:_star(a,q+v*.8,7,WHITE)
    # Tumbled shards of foil. Their projected width changes sign on each turn.
    for i in 126:
        var t:=beat*.48
        var life:=fposmod(i*.76+t*(.11+.007*(i%9)),1.)
        var side:float=sin(i*91+2.3*t)
        var x:=fposmod(i*425.1+side*55,1970)-25
        var y:=life*964-82
        if y>335 and y<670 and x>332 and x<1580:continue
        var c:Color=RAYS[i%5]
        var w:=absf(side)*8+.3
        a.draw_set_transform(Vector2(x,y),side*PI+t)
        a.draw_rect(Rect2(-w*.5,-6,w,12),Color(c,.87))
    a.draw_set_transform(Vector2.ZERO)

func _label(line:String,y:float,px:int,col:Color,title:=false)->void:
    var f:Font=_serif if title else _body
    var w:=f.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
    var at:=Vector2(roundf(960-w*.5),roundf(y))
    _veil.draw_string(f,at+Vector2(0,3),line,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color(NIGHT,col.a*.9))
    _veil.draw_string(f,at,line,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)

func _fade()->void:
    var beat:=_elapsed/BEAT
    var pad:bool=g.keys.pad_mode
    if beat<6.:
        var k:=smoothstep(3.45,5.1,beat)
        var alpha:=1.-k
        var pos:=Vector2(960,584-158*smoothstep(0.,4.,beat))
        _veil.draw_rect(SCREEN,Color(NIGHT,alpha))
        if alpha>.01:
            _veil.glow(pos,410,RAYS[3],alpha*.18)
            for i in 5:
                var u:=clampf(beat*.32-.07*i,0.,1.)
                var c:Color=RAYS[i]
                var points:=PackedVector2Array()
                u=1.-pow(1.-u,2)
                for j in 18:
                    var f:=maxf(0,u-j*.009)
                    var d:=Vector2.from_angle(TAU*i/5.+f*2.3)*Vector2(826,597)
                    points.append(pos+d*(1.-f))
                    if f==0:break
                if points.size()>1:
                    _veil.draw_polyline(points,Color(c,.38*alpha),3,true)
                _star(_veil,points[0],16,Color(c,alpha))
                _veil.glow(points[0],137,c,.65*alpha)
            _veil.glow(pos,124.+1291*smoothstep(2.6,4.7,beat),GOLD,.89*alpha)
            _star(_veil,pos,8.+118*smoothstep(2.8,4.1,beat),Color(WHITE,alpha))
            _label("灯光亮起前，先听见了你们的声音。",804,36,Color(WHITE,alpha*smoothstep(0.,1.,beat)),true)
        var burst:=smoothstep(3.12,3.94,beat)*(1-smoothstep(3.94,5.8,beat))
        if burst>.01:_veil.draw_rect(SCREEN,Color(WHITE,burst*.96))
    if beat>20:
        var t:=smoothstep(20.,24.,beat)
        _veil.gradient(Vector2.ZERO,Vector2(1920,450),Color(NIGHT,t),Color(NIGHT,0))
        _veil.glow(Vector2(960,164),329,NIGHT,.93*t,Vector2(3.55,1.18))
        var warm:=Color(WHITE,t)
        var brass:=Color(GOLD,t)
        var y:float=27*(1.-t)
        _label("明 天 见",150+y,89,warm,true)
        for side in [-1,1]:
            var q:=Vector2(960+side*233,119+y)
            _star(_veil,q,12,brass)
            _veil.draw_line(q+Vector2(side*24,0),q+Vector2(side*162,0),brass,1.6,true)
        _label(_ending_line,224+y,30,warm)
        if beat>=24:
            var opacity:=.92+.08*sin(_elapsed*2.4)
            _veil.glow(Vector2(960,282),122,NIGHT,.66,Vector2(2,.42))
            _label(("A" if pad else "Enter")+"　返回标题",292,27,Color(GOLD,opacity))
