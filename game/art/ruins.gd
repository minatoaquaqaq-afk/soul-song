extends "res://art/ink.gd"

var biome := "city"
var variation := 0
var layer := 0
var lit := false
var rng := RandomNumberGenerator.new()
const EDGE := Color("122332")
const ABYSS := Color("070f1e")
const PALE := Color("99e0ed")
const GOLD := Color("f9d88b")

func _draw() -> void:
    rng.seed=variation+layer*57
    if layer==0:
        _distance()
    elif layer==1:
        if biome=="shelter": _vault()
        elif biome=="chapel": _chapel()
        elif biome=="ship": _zeppelin()
        else: _bridge()
    else:
        _frame()

func box(x:float,y:float,w:float,h:float,col:Color) -> void:
    draw_rect(Rect2(x,y,w,h),col)

const VERDIGRIS := Color("508b95")
const COPPER := Color("a57058")
const LAMP := Color("ffc68a")
const RAIL := Color("0e1e32")
const TOWERS := ["1-3","1-4","1-5","1-14","1-side"]
const HEIGHTS := ["1-11","1-12","1-13","1-16","1-19"]
const WATER := ["1-22","1-23","1-24"]

func _district() -> String:
    return str(get_meta("id",""))

func _distance() -> void:
    var id := _district()
    var top := Color("0b1934")
    var sky := Color("74bad0")
    var glow_color := Color("99f6ef")
    if id in WATER:
        top=Color("152441")
        sky=Color("739eb9")
    elif id in ["1-13","1-14","1-20","1-21"]:
        top=Color("201e3d")
        sky=Color("e3a384")
        glow_color=Color("ffd19a")
    elif id in ["1-9","1-15","1-17","1-18","1-side"]:
        sky=Color("9989af")
        glow_color=Color("e7aec2")
    elif id in HEIGHTS:
        top=Color("15214b")
        sky=Color("67bdd2")
    elif biome=="chapel" or biome=="shelter":
        sky=Color("355278")
        glow_color=Color("7dd6ea")
    var high := id in HEIGHTS or id=="1-21"
    var focus := 1183.0 if id=="1-3" else 560.0+float(variation%6)*147
    var sun := Vector2(focus,358 if not high else 311)
    gradient(Vector2.ZERO,Vector2(1920,535),top,sky)
    gradient(Vector2(0,535),Vector2(1920,1050),sky,EDGE)
    if biome=="shelter":
        return
    glow(sun,809,glow_color,.72)
    if biome!="chapel":
        _under_sky(sun,glow_color,top,high)
    for depth in 3:
        var x:float=-100
        var c:Color=[Color("30557882"),Color("243e62ba"),Color("142c47ec")][depth]
        if id in ["1-21","1-14","1-13","1-20"]:
            c=c.lerp(Color("573f62"),.25)
        while x<1960:
            var w:=rng.randf_range(33,83)*(1+0.44*depth)
            var y:=535+depth*125-rng.randf_range(10,206)-absf(x-960)*.19+(103 if high else 0)
            _highrise(x,y,w,c,depth,glow_color)
            x+=w+rng.randf_range(1,15)
        glow(Vector2(940,504+126*depth),1360,sky,.56,Vector2(1,.133))
        if depth==1:
            if id in TOWERS or id=="":
                _spire(focus,149 if id=="1-3" else 107)
            elif id in HEIGHTS or id=="1-21":
                _airship(Vector2(1226,385) if id=="1-21" else sun+Vector2(-118,-19),1.06 if id=="1-19" else (.47 if id=="1-21" else .67))
            elif biome=="city":
                _wheel(sun+Vector2(0,100))
    if biome!="chapel":
        _roofs(glow_color)
    gradient(Vector2(0,685),Vector2(1920,1020),Color(EDGE,0),Color(ABYSS,.96))

func _under_sky(sun:Vector2,light:Color,cloud:Color,high:bool) -> void:
    for i in 144:
        var p:=Vector2(rng.randf_range(0,1920),rng.randf_range(0,480))
        draw_circle(p,rng.randf_range(.5,1.9),Color(light,rng.randf_range(.18,.65)))
        if i%13==0:
            stroke([[p.x,p.y-5],[p.x,p.y+5]],Color(light,.75),1.3)
            stroke([[p.x-3,p.y],[p.x+3,p.y]],Color(light,.75),1.1)
            glow(p,27,light,.23)
    # A broken rain halo hangs over the point from which the city is lit.
    for k in range(3):
        var r:=149+k*13
        draw_arc(sun,r,3.16+k*.63,6.20-k*.18,54,Color(light,.16+k*.035),2.0,true)
    glow(sun,330,light,.42)
    for i in range(27):
        var point:=Vector2(rng.randf_range(-220,2010),rng.randf_range(73,470))
        var tone:=Color(cloud,rng.randf_range(.055,.20))
        if i%3==0: tone=Color(light,.10)
        draw_set_transform(point,rng.randf_range(-.037,.027),Vector2(rng.randf_range(.7,2.5),rng.randf_range(.3,1.9)))
        shape([[-222,0],[-126,-6,-98,-17,-74,-12],[-56,-26,45,-21,76,-10],[82,-12,123,-2,231,0]],tone)
        stroke([[-135,1],[-34,0],[34,1]],Color(light,.25),1.15)
        stroke([[53,6],[128,5]],Color(light,.17),1.0)
    draw_set_transform(Vector2.ZERO,0)
    for i in range(7):
        var cx:=sun.x+(-362 if sun.x>880 else 411)+i*32
        var cy:=rng.randf_range(147,232)+(54 if high else 0)
        stroke([[cx-15,cy-4],[cx-9,cy-4,cx-3,cy,cx,cy+6],[cx+3,cy,cx+10,cy-2,cx+15,cy]],Color("182e49c0"),2.3)

func _highrise(x:float,y:float,w:float,c:Color,depth:int,light:Color) -> void:
    var h:=931-y
    box(x,y,w,h,c)
    box(x+w*.72,y,w*.28,h,Color(ABYSS,.19))
    box(x+w*.13,y-11,w*.6,11,c)
    var antenna:=rng.randf_range(10,80)
    box(x+w*.22,y-antenna,2.7,antenna,c)
    if depth==0: return
    if rng.randf()<.38:
        box(x+w*.12,y-antenna+7,w*.34,2.7,c)
        box(x+w*.12,y-antenna+13,w*.34,2,c)
        draw_circle(Vector2(x+w*.22,y-antenna),1.9,Color(LAMP,.8))
    var lit_window:=rng.randi_range(2,8)
    var stripe:=rng.randf()<.45
    for k in range(9):
        var yy:=y+15+k*23
        if stripe: box(x+w*.08,yy,w*.57,12,Color(ABYSS,.20))
        for j in range(4):
            if rng.randf()>.48:continue
            var tint:=Color(light,.55) if lit_window==k and rng.randf()<.45 else Color(PALE,.123)
            box(x+w*(.13+j*.135),yy,w*.085,11,tint)
    if rng.randf()<.28:
        box(x+w*.86,y+6,1.8,h*.62,Color(light,.19))

func _roofs(light:Color) -> void:
    var x:float=-44
    while x<1960:
        var y:=rng.randf_range(648,798)-absf(x-960)*.118
        var c:=Color("122a45")
        var w:=rng.randf_range(98,180)
        shape([[x,y],[x+w*.42,y-71],[x+w,y],[x+w,944],[x,944]],c)
        stroke([[x-8,y+2],[x+w*.42,y-76],[x+w+11,y+1]],Color("314f65"),5)
        stroke([[x+7,y+6],[x+w*.42,y-58],[x+w-7,y+6]],Color("0d213a"),6)
        for k in 3:
            var left:=x+w*(.11+k*.29)
            var tint:=Color(light,.52) if rng.randf()<.37 else Color("0b1d33")
            box(left,y+12,16,39,tint)
            if tint.a<1:
                glow(Vector2(left+9,y+28),47,light,.21)
            box(left+7,y+12,2,39,c)
            box(left,y+26,17,2,c)
        if rng.randf()<.6:
            box(x+w*.2,y-71,19,47,c)
        x+=w*.9
    glow(Vector2(958,808),1088,Color("87d1de"),.26,Vector2(1,.132))

func _spire(x:float,y:float) -> void:
    draw_set_transform(Vector2(x,y))
    var walls:=Color("1e3b56")
    var tile:=Color("12283f")
    var shaft:=Color("396080")
    var c:=Color("69cdd3") if not lit else GOLD
    for side:int in [-1,1]:
        draw_set_transform(Vector2(x,y),0,Vector2(side,1))
        shape([[47,308],[225,419],[242,644],[57,644]],walls)
        stroke([[49,298],[225,410]],tile,12)
        stroke([[53,292],[227,408]],Color("4d7790"),2)
        for k in 3:
            var a:=78+35*k
            var b:=370+k*21
            shape([[a,b+84],[a,b],[a+10,b-17],[a+19,b],[a+19,b+84]],Color(c,.56),2.9,tile)
            box(a+8,b-3,2,80,walls)
        box(166,284,76,403,walls)
        box(206,290,36,357,Color("183450"))
        box(158,282,93,17,tile)
        shape([[151,282],[188,239,198,188,203,126],[209,192,218,244,255,282]],tile,2,shaft)
        shape([[198,272],[203,176],[220,272]],shaft)
        box(199,108,5,77,tile)
        box(189,123,26,4,tile)
        for k in 2:
            var a:=178+k*28
            shape([[a,382],[a,328],[a+9,312],[a+19,328],[a+19,382]],c,3,tile)
            box(a+8,323,2.4,60,tile)
        box(161,391,86,9,tile)
        stroke([[173,302],[235,302]],shaft,3)
        box(181,396,7,124,shaft)
    draw_set_transform(Vector2(x,y))
    box(-89,182,178,489,walls)
    box(0,189,82,450,Color("1a3452"))
    shape([[-97,191],[-48,164,-25,100,0,0],[23,106,51,164,97,191]],tile,3,shaft)
    shape([[0,26],[5,157],[37,181],[14,103]],Color("324f6c"))
    stroke([[-86,190],[0,145],[86,190]],Color("4d7994"),4)
    stroke([[0,37],[0,-37]],tile,6)
    stroke([[-14,-18],[14,-18]],tile,5)
    draw_arc(Vector2(0,-18),11,0,TAU,28,tile,2.3,true)
    for s:int in [-1,1]:
        box(s*82-8,194,17,369,tile)
        box(s*78-2,201,4,329,shaft)
        shape([[s*98,195],[s*81,129],[s*67,195]],tile,2.1,shaft)
    rose(Vector2(0,260),55,c,tile)
    glow(Vector2(0,260),160,c,.49)
    box(-87,336,174,6,tile)
    for k in range(-2,3):
        var a:=k*26
        var b:=372+absi(k)*17
        shape([[a-10,517],[a-10,b],[a,b-21],[a+10,b],[a+10,517]],Color(c,.80),3,tile)
        box(a-1,b-6,2,132,tile)
        box(a-10,b+24,20,4,tile)
    draw_set_transform(Vector2.ZERO,0)

func _airship(pos:Vector2,size:float) -> void:
    draw_set_transform(pos,-.086,Vector2.ONE*size)
    var c:=Color("213653")
    shape([[-174,-2],[-192,-80,-11,-110,117,-54],[190,-28,213,-15,233,-6],
        [184,7,112,66,28,72],[-110,76,-167,52,-174,-2]],c)
    shape([[-139,-40],[-50,-99,56,-74,144,-36],[35,-58,-28,-59,-139,-40]],Color("4e5573"))
    for i in 4:
        stroke([[-148,-19+i*8],[-23,-43+i*15,117,-22+i*9,202,-7]],Color("3f5270"),2.2)
    shape([[135,-13],[219,-91],[195,-8],[223,63],[140,14]],c,2.2)
    for k in 4:
        var x:float=k*33-84
        box(x,58,4,38,c)
        box(x+2,96,7,6,GOLD)
    box(-105,88,153,25,c)
    for i in 9: box(-93+i*15,95,7,8,LAMP)
    stroke([[-149,23],[-138,148,-109,108,-101,119]],c,2.4)
    draw_set_transform(Vector2.ZERO,0)

func _wheel(pos:Vector2) -> void:
    draw_set_transform(pos)
    var c:=Color("223d58df")
    for k in range(3):
        draw_arc(Vector2.ZERO,159+k*10,0,TAU,80,c,4.0,true)
    for k in 18:
        var dir:=Vector2.from_angle(k*TAU/18)
        draw_line(Vector2.ZERO,dir*160,c,2.4,true)
        var p:=dir*179
        if k%5==0:continue
        box(p.x-12,p.y,24,19,c)
        box(p.x-7,p.y+5,14,6,Color(LAMP,.56))
    for side:int in [-1,1]:
        draw_line(Vector2.ZERO,Vector2(side*119,401),c,14,true)
    draw_circle(Vector2.ZERO,29,c)
    rose(Vector2.ZERO,20,VERDIGRIS,c)
    draw_set_transform(Vector2.ZERO,0)

func rose(at:Vector2,r:float,light:Color,grid:Color) -> void:
    draw_circle(at,r+7,grid,true,-1,true)
    draw_circle(at,r,light,true,-1,true)
    for i in 12:
        var a:=TAU*i/12
        var d:=Vector2.from_angle(a)
        ellipse(at+d*r*.59,Vector2(r*.38,r*.15),light.lerp(Color("b8f7ed"),float(i%3)*.24),r*.05,grid,a)
        draw_line(at+d*r*.8,at+d*r,grid,r*.035,true)
    draw_circle(at,r*.24,grid,true,-1,true)
    draw_circle(at,r*.16,light.lightened(.4),true,-1,true)
    draw_arc(at,r*1.09,0,TAU,56,light,.028*r,true)

func _bridge() -> void:
    var id:=_district()
    var station:=id=="1-21" or id=="1-25"
    if id not in HEIGHTS:
        _viaduct(650 if station else 592+variation%4*27)
    if station:
        _terminal()
    elif id in WATER:
        _aqueduct()
    else:
        for side:float in [1,-1]:
            var spread:=1.0
            if id in HEIGHTS:spread=.54
            if id in ["1-6","1-15"]:spread=1.41
            _tenement(side, spread)
        var cable:=Color("0f1c31b5")
        var sag:=rng.randf_range(88,320)
        for k in 2:
            var t:=float(k*24)
            stroke([[-60,-12+t],[540,sag+t+20,1394,sag*.79+t,1980,-67+t]],cable,3+k)
        if id in TOWERS:
            _streetlamp(384,683,1)
            _streetlamp(1558,578,-1)
            if id in ["1-4","1-side"]:
                _clock(Vector2(484,302),.8)
        if id in ["1-9","1-10","1-11","1-17","1-18","1-20"]:
            _signal(Vector2(396,612),-.094)
            _signal(Vector2(1510,513),.1)
            _carriage(312,738,Color("22344c"))
        if id in HEIGHTS:
            _pylon(320 if variation%2 else 1547,256)
        if id in ["1-6","1-15","1-side"]:
            for k in 3:
                _chain(354+k*380,rng.randf_range(91,285))
    glow(Vector2(889,750),1135,Color("90d2e1"),.18,Vector2(1,.144))
    gradient(Vector2(-30,678),Vector2(1950,956),Color(ABYSS,0),Color(ABYSS,.78))

func _viaduct(y:float) -> void:
    var c:=Color("142b42")
    var stone:=Color("28435b")
    for i in 7:
        var x:=float(i*334-108)
        if i==variation%3+2:
            for s:int in [-1,1]:
                draw_set_transform(Vector2(x+(334 if s==-1 else 0),y),0,Vector2(s,1))
                shape([[-3,0],[67,0],[61,10],[75,17],[40,20],[18,78],[-3,94]],c)
                stroke([[4,-28],[58,-28],[93,18]],c,3)
                stroke([[16,12],[120,44]],c,3)
                stroke([[0,31],[83,72]],c,3)
                _ivy(Vector2(26,24),93,5)
            draw_set_transform(Vector2.ZERO,0)
            continue
        box(x,y,338,28,c)
        box(x,y+4,338,3,stone)
        for k in 13:
            box(x+27*k,y-29,3,31,c)
            if k%4==0:
                box(x-4+27*k,y-38,10,39,c)
        box(x,y-28,339,3,c)
        box(x,y-21,339,2,c)
        shape([[x,y+17],[x+334,y+17],[x+334,y+361],[x+303,y+358],[x+288,y+15,x+44,y+15,x+31,y+359],[x,y+360]],c)
        stroke([[x+26,y+260],[x+61,y-6,x+270,y-6,x+307,y+260]],stone,5.5)
        box(x-14,y+15,26,288,c)
        box(x+9,y+21,6,256,stone)
        box(x-29,y+83,58,18,stone)
        box(x-26,y+88,52,23,c)
        if i%2==0:
            _ivy(Vector2(x+103,y+39),75,4.0)
            _ivy(Vector2(x+113,y+32),46,6.0)

func _tenement(side:float,spread:float) -> void:
    var h:=rng.randf_range(103,307)
    if _district() in HEIGHTS: h+=220
    var length:=219+rng.randf_range(-5,69)
    draw_set_transform(Vector2(0 if side>0 else 1920,0),0,Vector2(side*spread,1))
    var wall:=Color("172c40")
    var face:=Color("294559")
    var bricks:=Color("375566")
    shape([[-68,h-34],[36,h-28],[49,h-40],[85,h-38],[113,h-7],[143,h-19],
        [153,h+19],[177,h+8],[202,h+31],[length,h+27],[length,954],[-68,954]],wall,4,ABYSS)
    shape([[length,h+27],[length+54,h+59],[length+54,945],[length,945]],face)
    stroke([[36,h-28],[48,h-14],[64,h-21],[103,h+9],[142,h-4],[155,h+37],[208,h+44],[length,h+40]],bricks,5)
    for k in 5:
        var top_x:=95+24*k
        var top_y:=h-rng.randf_range(32,124)
        stroke([[top_x,h+22],[top_x+4,h-29],[top_x+38,top_y]],Color("112337"),4)
    stroke([[143,h-11],[202,h-33],[216,h-80]],wall,3.0)
    var step:=105
    for i in 7:
        var base:=h+66+i*step
        if base>903:break
        for j in 4:
            var w:=length*.177
            var x:=length*(.03+j*.238)
            box(x,base,w,75,Color("08182a"))
            var light:=rng.randf()<.17
            var tint:=Color("a88568") if light else Color("31495d")
            var glass:=Color("4d687a")
            shape([[x+3,base+69],[x+3,base+21],[x+w*.5,base+5],[x+w-3,base+21],[x+w-3,base+69]],tint)
            shape([[x+4,base+20],[x+8,base+49],[x+w*.58,base+12]],Color(LAMP,.72) if light else glass)
            if (i+j)%3==0:
                shape([[x+4,base+69],[x+4,base+26],[x+9,base+34],[x+22,base+21],[x+19,base+46],[x+w-5,base+50],[x+w-5,base+69]],ABYSS)
            box(x+w*.49,base+11,3,61,RAIL)
            box(x,base+34,w,4,RAIL)
            box(x-4,base+71,w+7,5,face)
            if light: glow(Vector2(x+w*.45,base+29),74,LAMP,.27)
        var band:=base+67
        if (variation+i)%4!=0:
            box(-30,band,length+49,17,ABYSS)
            box(-30,band,length+54,3,bricks)
            for k in 12:
                box(length/11*k,band-32,2.3,36,ABYSS)
            box(-30,band-33,length+42,4,ABYSS)
        else:
            stroke([[-28,band],[64,band],[82,band+9],[115,band+5],[168,band+33]],ABYSS,9)
        for j in 6:
            var x:=length+1+rng.randf_range(0,26)
            var y:=base+rng.randf_range(2,90)
            box(x,y,23,8,wall if j%2==0 else bricks)
        box(length+44,base+58,8,22,bricks)
        if i%2==0:
            stroke([[length+42,base],[length+17,base+20],[length+28,base+35],[length+13,base+67]],EDGE,3.3)
            _rust(length+3,base+78,21)
    stroke([[length+52,h+69],[length+52,874]],Color("578398"),3)
    for i in 7:
        _ivy(Vector2(length+36-rng.randf_range(0,79),h+rng.randf_range(27,54)),rng.randf_range(69,289),6)
    if variation%2==0:
        stroke([[length+59,h+130],[length+53,h+465],[length+31,h+543],[length+29,934]],ABYSS,12)
        for k in range(5):
            box(length+39,h+123+k*69,29,11,Color("603f3e"))
            box(length+39,h+123+k*69,29,3,COPPER)
    draw_set_transform(Vector2.ZERO,0)

func _rust(x:float,y:float,w:float) -> void:
    var r:=Color("835b4eaa")
    shape([[x,y],[x+w,y],[x+w*.94,y+11],[x+w*.86,y+4],
        [x+w*.71,y+28],[x+w*.55,y+6],[x+w*.23,y+10],[x+w*.12,y+4]],r)
    for j in 4:
        var p:=x+rng.randf()*w
        var v:=y+rng.randf_range(0,14)
        stroke([[p,v],[p-.8,v+rng.randf_range(3,24)]],Color(COPPER,.45),rng.randf_range(.7,2.5))

func _streetlamp(x:float,y:float,side:int) -> void:
    draw_set_transform(Vector2(x,y),0,Vector2(side,1))
    box(-12,-260,18,498,RAIL)
    box(2,-256,3,422,VERDIGRIS)
    for k in 3:
        box(-15,-224+144*k,27,15,Color("102035"))
        box(-13,-222+144*k,24,4,COPPER)
    shape([[-16,-253],[-4,-297],[9,-253]],RAIL)
    stroke([[1,-189],[86,-262,117,-209,111,-193]],RAIL,7.4)
    stroke([[0,-168],[41,-212,87,-183,84,-225]],RAIL,4)
    draw_arc(Vector2(39,-192),16,1.1,TAU,20,RAIL,4,true)
    draw_set_transform(Vector2.ZERO,0)
    _hanging_light(Vector2(x+side*111,y-174),.83)

func _hanging_light(p:Vector2,s:float) -> void:
    draw_set_transform(p,0,Vector2.ONE*s)
    glow(Vector2(0,23),149,LAMP,.44)
    shape([[-18,28],[18,28],[105,345],[-159,346]],Color(LAMP,.045))
    shape([[-32,-4],[-8,-21],[0,-37],[7,-23],[32,-4],[24,1],[13,41],[5,44],[0,56],
        [-8,43],[-16,42],[-24,1]],RAIL,2,ABYSS)
    stroke([[-26,-6],[-5,-18],[20,-8]],COPPER,2.2)
    shape([[-18,0],[17,0],[8,35],[-8,35]],LAMP)
    stroke([[-3,1],[0,34]],Color("a87050"),3)
    glow(Vector2(0,12),63,GOLD,.63)
    draw_set_transform(Vector2.ZERO,0)

func _pylon(x:float,y:float) -> void:
    draw_set_transform(Vector2(x,y))
    for k in 7:
        var a:=12+k*10
        var b:=k*98
        stroke([[-a,b],[a+10,b+98]],RAIL,6)
        stroke([[a,b],[-a-10,b+98]],RAIL,6)
        stroke([[-a,b],[a,b]],RAIL,8)
    for s:int in [-1,1]:
        stroke([[0,-99],[s*82,689]],RAIL,10)
        stroke([[0,-74],[s*155,-8],[0,0]],RAIL,10)
        stroke([[0,-1],[s*90,51],[0,57]],RAIL,7)
        stroke([[s*144,-9],[s*144,17]],RAIL,5)
        for k in range(4):box(s*144-8,13+8*k,16,5,RAIL)
        stroke([[s*144,39],[s*431,217,s*900,207,s*1620,-69]],RAIL,3.2)
    draw_set_transform(Vector2.ZERO,0)

func _signal(p:Vector2, tilt:float) -> void:
    draw_set_transform(p,tilt)
    box(-10,0,17,388,RAIL)
    box(3,0,3,344,Color("39526a"))
    shape([[-34,-51],[-24,-63],[20,-63],[31,-49],[31,43],[22,53],[-22,53],[-34,43]],RAIL,4,ABYSS)
    for k in range(2):
        var q:=Vector2(-1,-32+k*53)
        var c:=Color("ed885e") if k==0 else Color("305368")
        ellipse(q,Vector2(17,18),c,4,ABYSS)
        if k==0: glow(q,79,c,.47)
    _rust(-20,46,32)
    draw_set_transform(Vector2.ZERO,0)

func _carriage(x:float,y:float,c:Color) -> void:
    draw_set_transform(Vector2(x,y),-.033)
    shape([[0,187],[0,22],[17,4],[462,4],[495,17,524,57,537,108],[537,186]],c,5,RAIL)
    stroke([[7,25],[464,25],[483,34]],Color("5e7280"),3)
    for i in range(8):
        var left:=22+i*57
        box(left,38,45,64,EDGE)
        box(left+4,43,37,54,Color("54677b") if i%4 else Color("a77860"))
        box(left+4,59,37,4,c)
        if i%3==1:
            shape([[left+4,47],[left+25,70],[left+32,58],[left+41,73],[left+41,99],[left+4,99]],RAIL)
    stroke([[2,117],[531,117]],Color("804d45"),9)
    stroke([[2,126],[531,126]],COPPER,2)
    _rust(25,126,70)
    _rust(442,126,54)
    draw_set_transform(Vector2.ZERO,0)

func _chain(x:float,n:float) -> void:
    stroke([[x,-9],[x,n]],RAIL,3)
    for i in range(int(n/19.0)):
        ellipse(Vector2(x,6+i*19),Vector2(7 if i%2==0 else 3,14),Color.TRANSPARENT,3.8,RAIL)

func _clock(p:Vector2,amount:float) -> void:
    draw_set_transform(p,-.085,Vector2.ONE*amount)
    glow(Vector2.ZERO,156,LAMP,.39)
    draw_circle(Vector2.ZERO,90,ABYSS,true,-1,true)
    draw_circle(Vector2.ZERO,82,Color("986950"),true,-1,true)
    draw_circle(Vector2.ZERO,75,RAIL,true,-1,true)
    draw_circle(Vector2.ZERO,68,Color("edca91"),true,-1,true)
    for k in range(48):
        var d:=Vector2.from_angle(k*TAU/48)
        if k%4==0:
            draw_line(d*48,d*64,RAIL,5,true)
            draw_circle(d*78,2.4,GOLD,true,-1,true)
        else:draw_line(d*59,d*64,COPPER,2,true)
    stroke([[-34,-17],[0,0],[-7,-48]],RAIL,6)
    draw_circle(Vector2.ZERO,7,RAIL,true,-1,true)
    stroke([[33,-57],[17,-32],[31,-21],[15,-2]],Color("924f45"),2)
    stroke([[30,-22],[44,-20],[61,-6]],Color("924f45"),1.5)
    draw_arc(Vector2.ZERO,87,3.26,5.39,42,Color("ca8766"),2.1,true)
    _rust(-41,68,42)
    draw_set_transform(Vector2.ZERO,0)

func _terminal() -> void:
    var steel:=Color("17283b")
    var iron:=Color("304459")
    # A double arched iron-and-glass roof, with rosettes at the truss joints.
    var p:=Vector2(960,838)
    for s:int in [-1,1]:
        draw_set_transform(Vector2(960,0),0,Vector2(s,1))
        shape([[0,-30],[1024,-30],[1024,662],[753,662],[693,303,345,139,0,136]],Color("11172998"))
    draw_set_transform(Vector2.ZERO,0)
    for i in 26:
        var a:=PI+PI*i/26.0
        var b:=a+PI/26.0
        var u:=Vector2.from_angle(a)
        var v:=Vector2.from_angle(b)
        var tone:=Color("703e45a2") if i%3 else Color("976451a0")
        var pane:=PackedVector2Array([p+u*740,p+v*740,p+v*906,p+u*906])
        if i not in [6,7,11,18,20]:
            draw_colored_polygon(pane,tone)
        draw_line(p+u*736,p+u*912,steel,11,true)
        draw_line(p+u*688,p+v*736,steel,6,true)
        draw_line(p+u*736,p+v*688,steel,6,true)
        var joint:=p+u*716
        draw_circle(joint,8.5,steel,true,-1,true)
        draw_circle(joint,3.4,COPPER,true,-1,true)
    for j in [681,744,824]:
        draw_arc(p,j,PI,TAU,144,steel,16.0,true)
        draw_arc(p,j-7,PI,TAU,144,Color("a8715a"),2.7,true)
    for s:int in [-1,1]:
        draw_set_transform(Vector2(0 if s==1 else 1920,0),0,Vector2(s,1))
        var dark:=Color("0c192a")
        shape([[-67,-40],[306,-40],[352,123],[455,164],[509,209],[566,227],[606,248],[491,257],[497,271],[-67,271]],dark)
        shape([[-24,264],[526,264],[388,292,322,369,309,539],[223,539],[221,403,148,285,-24,276]],steel)
        stroke([[306,447],[338,305,405,288,474,269]],Color("9c624b"),4.3)
        draw_arc(Vector2(350,300),26,0,TAU,36,dark,7,true)
        box(-33,230,590,23,iron)
        box(-33,236,590,5,COPPER)
        box(-33,257,547,6,COPPER)
        for k in 12:
            var x:=42*k
            draw_circle(Vector2(x,248),3,Color("ae7e59"))
            if k%4==3:_rust(x,263,43)
        box(229,285,77,649,dark)
        box(236,294,56,649,iron)
        box(257,293,12,647,steel)
        box(294,291,6,600,COPPER)
        for k in range(3):
            var y:=312+k*225
            box(207,y,114,39,steel)
            box(205,y+2,118,4,COPPER)
            box(217,y+10,97,7,iron)
        shape([[0,628],[99,459],[124,497],[157,424],[220,623],[230,933],[0,933]],dark)
        for k in 4:
            _ivy(Vector2(128+k*31,249),rng.randf_range(84,304),7.5)
        draw_set_transform(Vector2.ZERO,0)
        var cx:=960+s*542
        stroke([[cx,263],[cx,377]],steel,4)
        _hanging_light(Vector2(cx,399),1.1)
    # Keep the middle clear for the upper door and its traversal platform.
    _chain(660,200)
    _clock(Vector2(660,264),.83)
    _chain(1182,220)
    _chain(1384,216)
    draw_set_transform(Vector2(1283,258),-.036)
    shape([[-139,-29],[-119,-42],[118,-42],[139,-28],[139,28],[118,42],[-118,42],[-139,28]],steel,6,ABYSS)
    stroke([[-125,-25],[-114,-32],[114,-32],[128,-23],[128,21],[114,32],[-115,32],[-125,22],[-125,-25]],COPPER,2.8)
    var stop:=Color("deb983")
    # The evacuation line on this sign matches the ticket at the lost-property office.
    stroke([[-101,-2],[-72,-2],[-51,-13],[-12,-13],[19,5],[48,5],[60,-5],[98,-5]],stop,4)
    for q:Vector2 in [Vector2(-99,-2),Vector2(-51,-13),Vector2(-12,-13),Vector2(48,5),Vector2(98,-5)]:
        draw_circle(q,6,stop,true,-1,true)
        draw_circle(q,2,steel)
        box(q.x-9,q.y+13,18,3,COPPER)
    _rust(14,35,38)
    draw_set_transform(Vector2.ZERO,0)
    _carriage(1115,698,Color("3a3b51"))
    _signal(Vector2(306,592),-.065)
    for k in range(6):
        var x:=479+37*k
        box(x,844,29,9,iron)
        box(x,803,29,37,steel)
    box(466,813,236,11,iron)
    box(466,827,236,9,iron)
    box(462,852,241,12,steel)
    for x:int in [487,659]: box(x,860,10,50,steel)
    glow(Vector2(1001,713),913,Color("eda673"),.18,Vector2(1,.34))

func _aqueduct() -> void:
    var dark:=Color("12233a")
    for i in range(4):
        var x:=i*624-2
        for j in range(3):
            draw_arc(Vector2(x,642),float(317-j*35),PI,TAU,71,dark,23,true)
            draw_arc(Vector2(x,642),float(305-j*35),PI,TAU,71,VERDIGRIS,3,true)
        box(x+244,622,123,308,dark)
        box(x+227,624,157,29,ABYSS)
        box(x+226,631,159,4,COPPER)
        _ivy(Vector2(x+167,454),201,6)
    for k in 4:
        box(-40,146+33*k,2040,27,dark)
        box(-40,149+33*k,2040,3,VERDIGRIS)
    for x:int in [394,1520]:
        _chain(x,292)
        _hanging_light(Vector2(x,307),.69)
    glow(Vector2(910,746),986,PALE,.34,Vector2(1,.22))
    gradient(Vector2(0,771),Vector2(1920,920),Color("3d7094aa"),Color("0c152e"))
    for j in 86:
        var x:=rng.randf_range(-5,1890)
        box(x,rng.randf_range(770,920),rng.randf_range(7,70),1.5,Color(PALE,.22))

func _ivy(p:Vector2,length:float,w:float) -> void:
    var last:=p
    for j in 11:
        var cur:=p+Vector2(sin(j*.74+p.x)*w,j*length/10)
        draw_line(last,cur,EDGE,2,true)
        var s:=1 if j%2 else -1
        ellipse(cur+Vector2(s*w,w),Vector2(w*.54,w*1.65),Color("102538"),0,INK,-s*.64)
        last=cur

func _vault() -> void:
    var well:=_district()=="1-2"
    var cx:=742 if well else 993
    var p:=Vector2(cx,553)
    var haze:=Color("94dfdd") if not well else Color("adebfd")
    var lead:=Color("192e40")
    var rim:=Color("456879")
    var back:=Color("0f1c2c")
    box(-76,-12,2072,932,ABYSS)
    glow(p,863,haze,.37)
    if well:
        gradient(Vector2(cx-276,-40),Vector2(cx+276,740),Color("4998be"),Color("132b3f"))
        glow(Vector2(cx,74),487,PALE,.84)
    # Smaller vaults and inset jambs approach the same point in the haze.
    for lane in range(6):
        var r:float=[105,169,257,387,556,791][lane]
        var depth:float=lane/5.0
        var wall:=Color("345162").lerp(Color("101f30"),depth)
        var start:=Vector2(cx,618-lane*15)
        var width:=18+r*.056
        if lane>0:
            var rs:float=[105,105,169,257,387,556][lane]
            for j in range(24):
                var a:=PI+j*PI/24
                var b:=PI+(j+1)*PI/24
                var past:=start+Vector2(0,15)
                var q0:=start+Vector2.from_angle(a)*r
                var q1:=start+Vector2.from_angle(b)*r
                var v0:=past+Vector2.from_angle(a)*rs
                var v1:=past+Vector2.from_angle(b)*rs
                var c:=wall.lerp(ABYSS,rng.randf_range(.16,.48))
                draw_colored_polygon(PackedVector2Array([q0,q1,v1,v0]),c)
                draw_line(q0,v0,Color(ABYSS,.64),3.5,true)
                draw_line(q0+Vector2(4,0),v0+Vector2(1,0),Color(rim,.53),1.8,true)
                if lane>=3 and j%4==0:
                    draw_line(q0.lerp(q1,.24),v0.lerp(v1,.24),Color(ABYSS,.60),8.2,true)
                    draw_line(q0.lerp(q1,.31),v0.lerp(v1,.31),Color(VERDIGRIS,.26),3.0,true)
        draw_arc(start,r,PI,TAU,94,wall,width,true)
        draw_arc(start,r+width*.4,PI,TAU,94,Color(back,.75),6,true)
        draw_arc(start,r-width*.47,PI,TAU,94,rim,3.6,true)
        for j in range(17):
            var v:=Vector2.from_angle(PI+j*PI/16)
            draw_line(start+v*(r-width*.47),start+v*(r+width*.50),Color(ABYSS,.7),2.2,true)
            if j>0 and j<16:
                for n in [-1,1]:
                    var rivet:Vector2=start+v*r+v.orthogonal()*n*width*.22
                    draw_circle(rivet,width*.084,back,true,-1,true)
                    draw_circle(rivet-Vector2.ONE,width*.05,rim,true,-1,true)
        for side:int in [-1,1]:
            var left:=cx+side*r-width*.5
            box(left,start.y-1,width,485,wall)
            box(left+5,start.y+21,width*.26,413,Color(back,.54))
            box(left+4,start.y,width*.095,383,rim)
            box(left-width*.2,start.y+14,width*1.4,24,back)
            box(left-width*.2,start.y+14,width*1.4,3,rim)
            if lane>=3: _rust(left,start.y+39,width*.7)
            if lane>0:
                var base:=Vector2(left,900)
                draw_line(base,Vector2(cx,652),Color(ABYSS,.36),8,true)
    _grate(p+Vector2(0,37),haze)
    glow(p+Vector2(0,48),393,haze,.46)
    if well:
        shape([[cx-160,-10],[cx+186,-10],[cx+52,876],[cx-300,876]],Color(PALE,.115))
        glow(Vector2(cx,73),529,PALE,.50)
    # Corroded conduits, cuffs, lacquered valve wheels and hanging cable.
    for side:int in [-1,1]:
        draw_set_transform(Vector2(0 if side==1 else 1920,0),0,Vector2(side,1))
        for j in range(3):
            var x:=133+j*82
            var y:=251+j*81
            var pipes:=[[x,959],[x,y+66],[x,y,x-30,y,x-74,y],[-92,y]]
            stroke(pipes,ABYSS,58)
            stroke(pipes,Color("23344b"),47)
            stroke(pipes,Color("334861"),24)
            stroke([[x+12,933],[x+12,y+66],[x+10,y,x-10,y-12,x-71,y-12],[-92,y-12]],Color("527280"),3.8)
            for k in range(3):
                var dy:=y+105+156*k
                box(x-33,dy,66,28,back)
                box(x-35,dy,70,7,Color("657886"))
                box(x-29,dy+14,57,7,Color("875c4f"))
                _rust(x-23,dy+23,45)
        var gate:=Vector2(231,611)
        draw_arc(gate,42,0,TAU,40,ABYSS,13,true)
        draw_arc(gate,42,0,TAU,40,Color("925a4f"),7,true)
        for k in 6:
            draw_line(gate,gate+Vector2.from_angle(k*TAU/6.)*41,Color("784d43"),6,true)
        draw_circle(gate,13,ABYSS)
        draw_circle(gate,7,COPPER)
        box(339,-110,61,1083,back)
        box(345,0,7,908,Color("355268"))
        box(385,0,9,908,rim)
        for j in 3:
            var y:=204+240*j
            box(313,y,114,32,ABYSS)
            box(320,y+4,98,5,rim)
            box(326,y+16,86,6,Color("875849"))
            _rust(351,y+26,50)
        stroke([[-60,51],[195,220,462,247,783,-60]],ABYSS,11)
        stroke([[-60,76],[143,391,447,111,765,-40]],lead,6)
        stroke([[0,81],[159,427,521,154,800,-20]],ABYSS,4.5)
        _ivy(Vector2(324,221),125,5.5)
        _ivy(Vector2(416,227),82,5.5)
        draw_set_transform(Vector2.ZERO,0)
        var lx:=960-468*side
        var ly:=374 if side>0 else 317
        _chain(lx,ly-26)
        _hanging_light(Vector2(lx,ly),.81)
    # Shattered ceiling plates follow the slope of the broken shaft.
    for j in range(13):
        var x:float=j*164-42
        var y:=maxf(1,absf(x-cx)*.19+rng.randf_range(-27,30))
        if absf(x-cx)<122:continue
        shape([[x,-28],[x+176,-28],[x+176,y],[x+92,y-20],[x+73,y+5],[x+34,y+13],[x,y+6]],ABYSS)
        stroke([[x+15,y+8],[x+34,y+13],[x+70,y+8],[x+90,y-13]],lead,4)
        stroke([[x+38,y],[x+56,y+33],[x+45,y+58]],ABYSS,4)
        if j%3==1:_ivy(Vector2(x+30,y),113,7)
    for i in range(6):
        var x:=cx-80+i*46
        var y:=10 if absf(x-cx)<130 else 38
        var s:=rng.randf_range(15,73)
        shape([[x,y],[x+s,y],[x-202+s*3,895],[x-299,895]],Color(haze,.019 if i%2 else .045))
    for k in range(108):
        var mote:=Vector2(rng.randf_range(cx-409,cx+321),rng.randf_range(39,872))
        draw_circle(mote,rng.randf_range(.5,2.7),Color(haze,rng.randf_range(.19,.68)),true,-1,true)
        if k%8==0: glow(mote,20,haze,.32)
    _debris()
    glow(Vector2(cx-61,789),869,haze,.26,Vector2(1,.18))
    gradient(Vector2(-30,738),Vector2(1950,949),Color(ABYSS,0),Color(ABYSS,.7))

func _grate(p:Vector2,hue:Color) -> void:
    draw_set_transform(p)
    glow(Vector2.ZERO,241,hue,.63)
    draw_circle(Vector2.ZERO,91,Color("6e9bad"),true,-1,true)
    draw_arc(Vector2.ZERO,95,0,TAU,62,RAIL,12,true)
    for i in 10:
        draw_line(Vector2.ZERO,Vector2.from_angle(i*TAU/10)*86,Color("29495e"),6,true)
    draw_arc(Vector2.ZERO,51,0,TAU,46,Color("29495e"),5,true)
    draw_circle(Vector2.ZERO,18,RAIL)
    glow(Vector2.ZERO,149,hue,.28)
    draw_set_transform(Vector2.ZERO,0)

func _debris() -> void:
    for i in 27:
        var x:=rng.randf_range(-52,1982)
        var y:=rng.randf_range(801,907)+46*(1.-absf(960.-x)/971.)
        var w:=rng.randf_range(45,135)
        draw_set_transform(Vector2(x,y),rng.randf_range(-.28,.28))
        shape([[-w,86],[-w*.83,24],[-w*.46,-2],[w*.29,-15],[w,12],[w,112]],Color("182c3f"),2,RAIL)
        shape([[-w*.83,24],[-w*.46,-2],[w*.29,-15],[w,12],[-w*.22,9]],Color("2c4253"))
        stroke([[-w*.49,1],[w*.1,-8]],Color("3d5968"),2.4)
        if i%3==0:
            stroke([[w*.1,-10],[w*.23,-1],[w*.12,34],[w*.35,54]],Color("0b2136"),3)
            stroke([[w*.27,-15],[w*.32,-58],[w*.27,-81]],RAIL,6)
            stroke([[w*.39,-9],[w*.55,-60]],RAIL,3)
    draw_set_transform(Vector2.ZERO,0)

func _effigy(j:int) -> void:
    var shade:=Color("34536a")
    var light:=Color("87a2b5")
    var stone:=Color("608395")
    var tint:Color=[Color("cfb5fd"),Color("ffb07d"),Color("d4f1ff"),Color("8ce7f2"),Color("ffbace")][j]
    var relic:=tint if lit else Color("58738a")
    match j:
        0:
            shape([[-32,-40],[-62,-40,-66,-68,-65,-84],[-58,-69,-46,-69,-44,-66],[-46,-79,-44,-87,-41,-94],[-15,-68]],light,3,EDGE)
            shape([[-27,-62],[-11,-90,11,-78,26,-76],[10,-93,-17,-105,-29,-79]],shade)
            ellipse(Vector2(-29,-62),Vector2(7,9),relic,2,EDGE)
        1:
            shape([[-35,-110],[-68,-95,-57,-49,-23,-56],[-48,-65,-52,-83,-35,-110]],relic,3,EDGE)
            shape([[-31,-73],[-36,-97,18,-107,29,-66],[18,-75,4,-75,-2,-85],[-8,-73,-18,-70,-31,-68]],stone,2,EDGE)
        2:
            shape([[-31,-66],[-50,-22,-29,-6,-56,25],[-30,12,-14,-11,-26,-42]],light,3,EDGE)
            var p:=Vector2(-27,-77)
            for k in 6:
                var d:=Vector2.from_angle(k*TAU/6)
                draw_line(p,p+d*19,shade,8,true)
                draw_line(p,p+d*17,relic,4,true)
            draw_circle(p,6.2,light)
            stroke([[14,-85],[45,-67,19,-14,53,7]],shade,8)
        3:
            for side:int in [-1,1]:
                shape([[24*side,-74],[61*side,-108,69*side,-67,40*side,-29],
                    [32*side,-16,51*side,-12,51*side,-22],[61*side,4,34*side,10,29*side,-9],
                    [24*side,-24,55*side,-70,27*side,-64]],stone,3,EDGE)
                ellipse(Vector2(side*29,-69),Vector2(6.7,9.2),relic,1.6,EDGE)
        4:
            for side:int in [-1,1]:
                ellipse(Vector2(side*32,-80),Vector2(15,17),light,3,EDGE)
            var p:=Vector2(-27,-73)
            for k in 5:
                var a:=k*TAU/5.
                ellipse(p+Vector2.from_angle(a)*11,Vector2(8,6),relic,1.5,EDGE,a)
            draw_circle(p,6,shade)
    stroke([[-25,-20],[-19,-6,15,-7,23,-19]],shade,4)
    stroke([[-24,34],[0,60],[22,33]],shade,3)
    shape([[0,27],[7,38],[0,50],[-7,38]],relic)
    if lit: glow(Vector2(0,4),73,tint,.30)

func _chapel() -> void:
    box(-50,-15,2050,1120,Color("0b1525ce"))
    for idx in 5:
        var x:=float(960+308*(idx-2))
        var y:=52+absf(idx-2)*89
        draw_set_transform(Vector2(x,y))
        var c:=Color("66b6d2") if idx==2 else Color("456796")
        if lit: c=c.lerp(GOLD,.4)
        shape([[-111,600],[-111,186],[-110,102,-48,45,0,0],[48,45,110,102,111,186],[111,600]],c,22,EDGE)
        for j in range(7):
            var u:=200+j*56
            for k:int in [-1,0,1]:
                var a:=k*66
                var col:Color=[Color("305a8b"),Color("204367"),Color("66afc0"),Color("467cac")][(k+j+5+idx)%4]
                shape([[a-31,u],[a,u-27],[a+31,u],[a,u+27]],col,3.6,EDGE)
        for k in [-1.0,1.0]:
            stroke([[0,17],[k*69,93,k*102,102,k*101,187],[k*101,602]],PALE,2)
            box(34*k-4,187,7,415,EDGE)
        rose(Vector2(0,145),68,c.lightened(.22),EDGE)
        gradient(Vector2(-112,277),Vector2(112,603),Color(EDGE,0),EDGE)
        glow(Vector2(0,196),302,c,.39,Vector2(1,1.35))
        draw_set_transform(Vector2.ZERO,0)
    for j in 6:
        var x:=float(190+308*j)
        box(x-21,-20,42,860,ABYSS)
        box(x-14,0,6,803,Color("253852"))
        box(x-42,360,84,23,ABYSS)
        box(x-26,382,52,64,ABYSS)
        box(x-39,366,78,4,Color("4d6f81"))
        stroke([[x-20,386],[x,418],[x+20,386]],Color("233a57"),4)
        for side:int in [-1,1]:
            stroke([[x+side*23,355],[x+side*27,300,x+side*36,223,x+side*37,169]],EDGE,5.2)
            stroke([[x+side*21,440],[x+side*19,789]],Color("2c3f54"),2.2)
        if j in [0,5]:
            for k in 3:_ivy(Vector2(x+k*16-17,373),135+k*47,6.7)
    for j in range(6):
        box(147+j*47,888-j*19,1626-j*94,18,Color("172c41"))
    for j in 5:
        var x:=float(422+j*269)
        draw_set_transform(Vector2(x,709+absf(j-2)*12),0,Vector2.ONE*.88)
        var marble:=Color("607f92")
        shape([[-56,107],[-34,61,-33,-22,-20,-47],[20,-47],[34,-20,28,50,57,107]],marble,5,EDGE)
        ellipse(Vector2(0,-57),Vector2(32,39),Color("84a1af"),4,EDGE)
        stroke([[-44,98],[-29,75,-16,6,1,-16],[-6,99]],Color("365171"),8)
        for s:int in [-1,1]:
            stroke([[s*2,18],[s*28,31],[s*24,1]],Color("344d64"),7)
            draw_line(Vector2(s*13,-55),Vector2(s*5,-53),EDGE,3,true)
        _effigy(j)
        draw_circle(Vector2.ZERO,8,PALE if lit else EDGE)
        draw_arc(Vector2(0,-64),50+j*2.0,0,TAU,54,Color(GOLD,.72 if lit else .28),3,true)
        for k in range(j+1):
            draw_circle(Vector2.from_angle(1.5*PI+.31*(k-j*.5))*57+Vector2(0,-64),4.2,GOLD)
        box(-70,103,140,18,EDGE)
        box(-56,121,112,76,Color("182f49"))
        box(-50,132,100,4,Color("304962"))
        for i in range(4):box(-43+i*24,146,12,34,Color("10213b"))
        draw_set_transform(Vector2.ZERO,0)
    glow(Vector2(960,719),430,GOLD if lit else PALE,.34)

func _zeppelin() -> void:
    for k in 6:
        var x:=k*395-34
        stroke([[x-219,-18],[x,76],[x+219,-18]],EDGE,20)
        box(x-8,66,16,835,EDGE)
        box(x-36,636,72,17,ABYSS)
    for i in range(70):
        box(i*30,757,6,156,EDGE)
    box(-45,750,2080,12,EDGE)
    for side in [0,1]:
        var p:=Vector2(180+side*1560,740)
        for i in range(16):
            draw_line(p,p+Vector2.from_angle(i*TAU/16)*137,EDGE,11,true)
        for i in range(4):
            draw_arc(p,67+i*25,0,TAU,80,EDGE,8,true)
        draw_circle(p,53,ABYSS)
        draw_circle(p,33,GOLD)

func _frame() -> void:
    for s:float in [-1,1]:
        draw_set_transform(Vector2(0 if s>0 else 1920,0),0,Vector2(s,1))
        shape([[-66,0],[483,0],[403,24],[346,21],[320,44],[217,52],[96,98],[56,189],[32,234],[10,385],[-62,385]],ABYSS)
        for j in range(13):
            var x:=rng.randf_range(32,403)
            if j%2==0: _ivy(Vector2(x,-8),rng.randf_range(70,252),9.5)
            else:
                draw_line(Vector2(x,-2),Vector2(x-42,103),ABYSS,rng.randf_range(5,12),true)
        draw_set_transform(Vector2.ZERO,0)
