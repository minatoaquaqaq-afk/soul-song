extends "res://art/ink.gd"

## Position denotes the ground between the feet, irrespective of pose and facing.
var who: String = ""
var mood: String = ""
var facing: float = 1.0

const CREAM := Color("fff4cf")
const GOLD := Color("fac566")
const BRASS := Color("b57842")
const WOOL := Color("fff9ea")
const FELT := Color("bdced5")
const MOSS := Color("277769")
const SLATE := Color("293751")
const VOID := Color("090e1a")

var _time := 0.0
var _breath := 0.0
var _sway := 0.0
var _blink := false
var _flip := Vector2.ONE


func _ready() -> void:
    # Neighbours sharing the same animation still breathe and blink independently.
    _time = float(who.hash() % 983) * 0.013 + fposmod(position.x * 0.071, 4.0)
    _process(0.0)


func _process(delta: float) -> void:
    _time += delta
    _breath = sin(_time * (3.7 if mood == "hurt" else 2.38))
    _sway = sin(_time * 2.9) * 0.65 + sin(_time * 1.66) * 0.35
    var t := fposmod(_time, 8.9)
    _blink = t < 0.13 or (t > 3.7 and t < 3.84)
    queue_redraw()


func _at(p: Vector2, turn := 0.0, size := 1.0) -> void:
    draw_set_transform(p * _flip, turn * _flip.x, _flip * size)


func _draw() -> void:
    _flip = Vector2(-1.0 if facing < 0.0 else 1.0, 1.0)
    _at(Vector2.ZERO)
    match who:
        "aco", "little", "阿草", "小阿草":
            _alpaca()
        "珈乐", "贝拉", "乃琳", "向晚", "嘉然":
            _singer()
        "白猫":
            _snow_cat()
        "旧车灯":
            _headlight()
        _:
            _traveller()


func _gem(x: float, y: float, r: float, tint: Color) -> void:
    shape([[x,y-r*1.35],[x+r*.8,y],[x,y+r*1.35],[x-r*.8,y]],tint)
    stroke([[x,y-r],[x-r*.51,y],[x,y+r*.75]],Color(CREAM,.9),maxf(1.0,r*.23))


func _flower(p: Vector2, r: float, tint: Color, angle := 0.0) -> void:
    for i in 5:
        var a := angle+i*TAU/5
        ellipse(p+Vector2(sin(a),-cos(a))*r*.54,Vector2(r*.34,r*.53),tint,1.3,INK,a)
    draw_circle(p,r*.32,GOLD,true,-1,true)
    draw_circle(p-Vector2.ONE*r*.09,r*.16,CREAM,true,-1,true)


func _lamp() -> void:
    var fire := Color("ffb946")
    glow(Vector2.ZERO,45,fire,.4)
    draw_arc(Vector2(0,-15),6,PI,TAU,14,INK,3,true)
    shape([[-10,-11],[0,-17],[10,-11],[8,10],[0,16],[-8,10]],BRASS,2.6)
    shape([[-7,-8],[7,-8],[5,8],[0,11],[-5,8]],fire,1.8)
    shape([[-3,7],[-6,1,-1,1,0,-6-_sway*2],[5,2,4,11,-3,7]],CREAM)
    stroke([[-7,-11],[0,-14],[7,-11]],GOLD)
    glow(Vector2(0,2),30,fire,.45+.1*_breath)


func _alpaca() -> void:
    var small := who in ["little", "小阿草"]
    var hurt := mood == "hurt" and not small
    _flip *= .426 if small else 1.0
    var body := Vector2(-9 if not hurt else -23,(-68 if not hurt else -40)+_breath*1.35)
    var neck := Vector2(35,-117+_breath*1.9)
    var head := Vector2(38,-157+_breath*2.2)
    if small:
        neck.y += 19
        head.y += 18
    if hurt:
        neck = Vector2(30,-55+_breath*1.5)
        head = Vector2(71,-48+_breath*1.65)
    _at(Vector2.ZERO)
    ellipse(Vector2(0,-3),Vector2(99 if hurt else 75,7),Color(INK,.46))
    if not hurt:
        for i in [-1,1]:
            _at(Vector2(i*38+3,0))
            shape([[-9,-57],[11,-57],[5,-30,13,-18,10,-7],[1,-5],[-3,-12]],FELT,3)
            shape([[-5,-4],[-1,-12],[12,-12],[15,-6,15,-1,11,-1],[-4,-1]],INK,2)
    # A curled tail rises behind the blanket.
    _at(body+Vector2(-54,0),-.1+_sway*.09)
    shape([[1,10],[-13,5,-32,0,-28,-18],[-39,-22,-30,-37,-18,-32],[-5,-39,13,-19,1,10]],WOOL,3.1)
    shape([[-25,-27],[-14,-26,-18,-16,2,-17],[-8,-13,-5,-6,0,4],[-27,-1,-19,-12,-25,-27]],FELT)
    _at(body)
    shape([[-59,-17],[-56,-39,-37,-39,-33,-38],[-14,-50,3,-44,10,-42],
        [41,-50,61,-47,67,-24],[78,-10,71,8,64,12],[65,31,51,33,45,32],
        [36,45,17,41,13,37],[-1,45,-13,41,-16,38],[-30,44,-49,37,-49,31],
        [-59,32,-69,22,-65,10],[-79,-4,-69,-13,-59,-17]],WOOL,3.6)
    shape([[-67,-9],[-63,5,-53,8,-49,6],[-50,16,-43,21,-34,20],[-24,32,-8,32,-3,26],
        [10,35,22,30,28,22],[34,31,47,30,52,23],[51,30,48,31,44,30],
        [34,43,18,39,14,34],[-1,42,-13,38,-16,35],[-32,41,-48,34,-47,28],
        [-56,31,-67,19,-62,10],[-68,5,-70,-4,-67,-9]],FELT)
    if hurt:
        _at(Vector2.ZERO)
        for foot: Vector2 in [Vector2(-45,-9),Vector2(52,-9)]:
            _at(foot)
            ellipse(Vector2(20,2),Vector2(11,6),INK)
            shape([[-17,-18],[-1,-20,19,-10,19,-7],[18,1],[1,10,-15,7,-21,2],[-26,-4,-26,-15,-17,-18]],WOOL,3.2)
            stroke([[-22,-7],[-19,2,-12,5,13,3]],FELT,4)
    else:
        for x in [-57,17]:
            _at(Vector2(x,0))
            shape([[-10,-48],[-5,-46,0,-43,13,-47],[15,-42,15,-31,10,-28],[8,-16],[3,-7],[-7,-10],[-9,-32,-14,-41,-10,-48]],WOOL,3.3)
            shape([[-10,-43],[-5,-29,2,-28,4,-32],[-2,-24,1,-12,2,-10],[-6,-10]],FELT)
            shape([[-8,-13],[7,-12],[14,-7,14,-3,11,-1],[-9,-1]],INK,2.0)
            stroke([[-6,-9],[5,-9]],SLATE,2.1)
    # Long woolly neck, shortened and laid forward for the injured pose.
    _at(neck,1.28 if hurt else .035)
    shape([[-21,-33],[20,-37],[24,-17,20,7,27,20],[36,21,39,39,31,43],
        [36,52,27,67,16,65],[13,78,-3,74,-8,69],[-25,71,-31,61,-28,51],
        [-38,41,-32,25,-28,18],[-20,5,-24,-26,-21,-33]],WOOL,3.2)
    shape([[-19,-25],[2,-16,9,0,-5,17],[-14,27,-8,42,-1,47],[-11,46,-13,44,-17,40],
        [-22,58,-7,66,7,67],[-3,74,-6,68,-10,66],[-25,69,-28,58,-25,50],
        [-35,41,-29,25,-25,19],[-18,2,-23,-10,-19,-25]],FELT)
    if not small:
        _at(body, .15 if hurt else -.11)
        var end := -63+_sway*4
        shape([[-52,-29],[-23,-47,14,-38,33,-50],[24,-21,23,6,9,21],[-6,13,-26,30,-37,23],
            [end+4,17],[end,-6,-50,-22,-52,-29]],MOSS,3.4)
        shape([[-51,-27],[-40,-5,-31,3,-27,12],[-12,7,9,4,20,-18],[17,2,13,6,8,18],[-16,13,-21,32,end+6,15]],Color("19404a"))
        stroke([[end+5,11],[-34,23,-12,15,7,14],[19,2,21,-8,23,-19]],GOLD,2.0)
        stroke([[-49,-21],[-31,-26,-13,-24,11,-34]],Color("81debc"),2.5)
        for x in [-48,-5,7]:
            _gem(x,3,3.7,GOLD)
        _at(body+Vector2(-26,1 if hurt else 6),.55 if hurt else _sway*.09)
        _lamp()
    _at(neck,.95 if hurt else .035)
    var scarf := Color("79c5e5") if small else MOSS
    shape([[-26,0],[-14,13,1,34,11,35],[14,23,23,15,25,0]],scarf,3)
    stroke([[0,21],[9,28],[20,14]],GOLD,2.2)
    shape([[-29,-6],[-19,1,6,5,24,-6],[30,-3,30,4,27,10],[12,22,-19,15,-30,8]],scarf,3.1)
    stroke([[-24,5],[2,12,13,9,24,2]],Color("9ce8cb"),2.2)
    ellipse(Vector2(7,17),Vector2(7,8),GOLD,2.0)
    _gem(7,17,4.5,CREAM)
    _at(head,(.39 if hurt else .035)+_sway*.024,1.23 if small else 1.0)
    _alpaca_face(hurt, small)


func _alpaca_face(hurt: bool, small: bool) -> void:
    for side in [-1,1]:
        var dx: float = side * (46 if hurt else 31) + _sway*2.4
        var dy: float = (-33 if hurt else -62) + side*_breath
        var root_x: float = side*15-3
        shape([[root_x-side*7,-19],[root_x-side*8,-30,dx-side*13,dy-1,dx,dy],
            [dx+side*3,dy+20,root_x+side*14,-17,root_x+side*5,-11]],WOOL,3.2)
        shape([[root_x,-20],[root_x-side*4,-27,dx-side*7,dy+7,dx-side*3,dy+6],
            [dx-side*4,dy+14,root_x+side*8,-18,root_x,-20]],Color("edac91"))
    shape([[-31,-15],[-29,-39,18,-33,29,-20],[41,-15,36,-4,43,2],
        [51,10,46,24,37,26],[29,39,2,37,-6,31],[-20,40,-35,27,-34,20],
        [-45,16,-43,4,-39,0],[-43,-5,-40,-13,-31,-15]],WOOL,3.2)
    shape([[-35,0],[-34,15,-24,16,-17,14],[-20,21,-12,26,-5,24],
        [-3,31,16,33,27,29],[10,39,-1,30,-6,28],[-19,36,-32,27,-31,18],
        [-42,13,-40,4,-35,0]],FELT)
    ellipse(Vector2(23,15),Vector2(20,13),Color("f7ddbb"))
    shape([[17,10],[22,8,30,7,31,11],[27,15,25,16,23,15]],Color("5b3435"))
    if hurt:
        stroke([[25,13],[25,19]],INK,1.8)
        stroke([[16,23],[21,18,29,17,33,21]],INK,1.8)
    else:
        stroke([[25,13],[25,18],[23,22,18,22,15,18]],INK,1.8)
        stroke([[25,17],[28,21,31,21,34,17]],INK,1.8)
    for eye: Vector2 in [Vector2(1,3),Vector2(32,0)]:
        var r := 1.12 if small else 1.0
        r *= .78 if eye.x>5 else 1.0
        ellipse(eye+Vector2(-5,10),Vector2(8,3)*r,Color("f6b397"))
        if _blink or hurt:
            stroke([[eye.x-7*r,eye.y],[eye.x-3,eye.y+5,eye.x+4,eye.y+5,eye.x+6*r,eye.y]],INK,2.8)
        else:
            ellipse(eye,Vector2(5.6,7.2)*r,INK)
            ellipse(eye+Vector2(.8,3.6)*r,Vector2(3.5,2.0)*r,Color("997053"))
            draw_circle(eye+Vector2(1.4,-2.4)*r,2.05*r,WOOL,true,-1,true)
            stroke([[eye.x-3*r,eye.y-4],[eye.x-8*r,eye.y-7]],INK,2.4)
    # A single curly forelock and a pair of shoots tie the siblings together.
    shape([[-33,7],[-48,2,-48,-20,-36,-21],[-41,-33,-26,-40,-17,-34],[-16,-48,4,-45,10,-35],
        [22,-42,35,-32,32,-24],[43,-22,42,-10,33,-7],[26,-10,24,-15,24,-19],
        [20,-8,4,-6,-1,-12],[-4,-4,-15,-4,-18,-10],[-21,-4,-27,-6,-28,-8],
        [-32,-6,-29,2,-33,7]],WOOL,3)
    stroke([[-1,-12],[-8,-21,5,-26,8,-19],[9,-16,6,-15,4,-17]],FELT,2.4)
    shape([[-31,-11],[-43,-17,-53,-11,-58,-23],[-41,-28,-35,-22,-31,-11]],MOSS,2.0)
    shape([[-32,-10],[-30,-22,-24,-27,-17,-28],[-17,-17,-22,-12,-32,-10]],Color("7fc382"),2)
    _flower(Vector2(-31,-10),9 if not small else 11,GOLD)
    if hurt:
        stroke([[-20,7],[-10,11]],BRASS,2)
        stroke([[-19,12],[-14,14]],BRASS,2)
        shape([[-7,5],[-1,10,-3,16,-8,15],[-13,15,-9,7,-7,5]],Color("8fc2df"),1.0)


# The five singers are wind, moon, snow, tide and blossom spirits. Their
# different silhouettes extend to the hem, so they remain legible as statues.
const VOICES := {
    "珈乐": [Color("b598fc"), Color("6449a1"), Color("36285e"), Color("e4d2ff")],
    "贝拉": [Color("ff7962"), Color("c13342"), Color("661e3d"), Color("ffd68a")],
    "乃琳": [Color("fff9f1"), Color("94b3ce"), Color("405985"), Color("d3f6ff")],
    "向晚": [Color("76eced"), Color("238aa4"), Color("244476"), Color("95f5ff")],
    "嘉然": [Color("ffb6cc"), Color("e05b88"), Color("83356a"), Color("ffe2cf")],
}


func _singer() -> void:
    var palette: Array = VOICES[who]
    var silk: Color = palette[0]
    var mid: Color = palette[1]
    var deep: Color = palette[2]
    var shine: Color = palette[3]
    var shoulder := Vector2(0,-88+_breath*2)
    var head := shoulder+Vector2(1,-34+_breath*.35)
    var tilt := .045+_sway*.042 if who!="向晚" else -.118+_sway*.034
    if who=="嘉然":
        _flip *= .93
        _at(Vector2.ZERO)
    ellipse(Vector2(0,-3),Vector2(43,6),Color(INK,.52))
    glow(head,126,silk,.32)
    # An arc of stage light and motes float behind the clothing.
    var halo := Color(shine,.6)
    for k in range(5):
        var theta := _time*.16+k*TAU/5
        var pt := head+Vector2.from_angle(theta)*Vector2(61,65)
        _gem(pt.x,pt.y,2.7+sin(_time*2+k),shine)
    draw_arc(head,58,2.9,6.56,68,halo,1.35,true)
    draw_arc(head,63,4.12,5.32,30,Color(GOLD,.66),1.6,true)
    for side in [-1,1]:
        var toe: float = side*12+(5 if who=="贝拉" and side==1 else 0)
        draw_line(Vector2(side*8,shoulder.y+44),Vector2(toe,-7),INK,12,true)
        ellipse(Vector2(toe+2,-6),Vector2(10,5.4),INK)
        stroke([[toe-5,-15],[toe+1,-10],[toe+5,-15]],GOLD,2.3)
        stroke([[toe-4,-19],[toe+3,-17]],mid,2.5)
        if who=="贝拉":
            stroke([[toe-5,-27],[toe+5,-21],[toe-5,-18]],silk,1.5)
    _at(head,tilt)
    _hair_train(silk,mid,deep)
    _at(shoulder)
    _mantle(silk,mid,deep,shine)
    _at(head,tilt)
    # Bright, lash-shaped eyes against a hollow velvet face.
    shape([[-35,-13],[-30,-40,22,-47,36,-22],[55,5,28,31,7,34],[-22,34,-42,13,-35,-13]],VOID,3.5)
    stroke([[-27,14],[-15,27,6,35,27,23]],Color(deep,.9),2.3)
    for idx in range(2):
        var eye := Vector2(0,3) if idx==0 else Vector2(26,1)
        var w := 5.8 if idx==0 else 4.8
        glow(eye,19,shine,.37)
        ellipse(eye+Vector2(-6 if idx==0 else 5,12),Vector2(6.8,2.2),Color(silk,.33))
        if _blink:
            stroke([[eye.x-6,eye.y+2],[eye.x-1,eye.y+6,eye.x+5,eye.y+4,eye.x+7,eye.y-1]],shine,3)
        else:
            ellipse(eye,Vector2(w,9.3),shine,0,INK,-.06)
            ellipse(eye+Vector2(1.5,-3.5),Vector2(w*.6,4.1),WOOL)
            stroke([[eye.x,eye.y-6],[eye.x+(-8 if idx==0 else 7),eye.y-7.7]],shine,2.5)
    _fringe(silk,mid,deep,shine)
    _at(shoulder)
    shape([[-25,-7],[-12,1,5,4,23,-6],[27,-2,24,5,23,7],[11,14,-14,13,-23,6]],mid,2.8)
    stroke([[-22,0],[0,12,13,5,21,1]],silk,2.1)
    ellipse(Vector2(6,8),Vector2(7.4,9),GOLD,2.2)
    _gem(6,8,5.0,deep)
    glow(Vector2(6,9),17,shine,.36)


func _hair_train(silk: Color, mid: Color, deep: Color) -> void:
    var w := _sway*7
    match who:
        "珈乐":
            shape([[26,-22],[43,-16,36,17,53,28],[45,29,39,26,37,25],[35,36,24,44,20,44],
                [-12,37],[-36,59,-56,40,-62,22],[-55,26,-49,27,-45,24],[-53,-10,-34,-48,-16,-46]],deep,3.2)
            shape([[-25,-22],[-44,0,-30,31,-54,31],[-39,46,-17,21,-12,12]],mid)
            stroke([[-48,35],[-25,44,-31,18,-24,16]],silk,2.3)
        "贝拉":
            # A streaming plume, tied to a high half-moon clasp.
            shape([[-15,-31],[-14,-82,-75,-88,-70,-35],[-68,-9,-50,14,-78+w,28],
                [-65+w,29,-52+w,24,-46,14],[-40,25,-48,49,-70+w,63],
                [-35+w,58,-23,31,-28,5],[-20,-9,-19,-28,-15,-31]],mid,3.4)
            shape([[-65,-47],[-67,-74,-28,-76,-26,-42],[-51,-65,-59,-49,-52,-18],
                [-50,1,-53,16,-67+w,21],[-52,-2,-65,-28,-65,-47]],silk)
            shape([[-40,-27],[-26,17,-37,43,-54+w,54],[-41,40,-45,26,-41,12]],deep)
            stroke([[-60,-51],[-54,-62,-41,-64,-38,-56]],CREAM,2.2)
            ellipse(Vector2(-27,-43),Vector2(13,10),GOLD,2.6,INK,.83)
            shape([[-38,-19],[-41,-58,21,-60,35,-18],[52,7,41,31,48,45],[28,42,-29,34,-45,52],[-41,23,-51,-1,-38,-19]],deep,3)
        "乃琳":
            shape([[-40,-12],[-41,-48,25,-63,40,-11],[50,12,33,44,62+w,85],
                [48+w,84,41+w,78,36,71],[38,85,22,95,10,98],[-21,94,-46+w,102,-68+w,83],
                [-53+w,84,-47,76,-45,72],[-57,74,-67,69,-71+w,65],[-37,57,-52,13,-40,-12]],mid,3.2)
            shape([[-41,-10],[-48,26,-30,52,-61+w,65],[-43,72,-32,56,-30,30],[-16,58,-27,80,-51+w,85],
                [-23,96,7,66,-10,34],[-19,15,-31,12,-41,-10]],silk)
            shape([[34,-12],[45,7,36,44,53+w,77],[28,60,35,47,26,29]],silk)
            stroke([[-41,20],[-35,53,-46,58,-52+w,60]],Color("6897b3"),2)
        "向晚":
            # Two folded fins frame a pair of translucent trailing waves.
            for side in [-1,1]:
                var pt: float = side*64+w
                shape([[side*24,-19],[side*35,-47,side*72,-45,side*66,-18],
                    [side*58,17,side*45,21,pt,48],[pt-side*8,46,pt-side*14,41,pt-side*19,29],
                    [pt-side*26,48,pt-side*15,64,pt+side*7,58],[pt,94,side*18,66,side*22,28]],deep,3)
                shape([[side*38,-21],[side*57,-41,side*68,-24,side*57,-3],
                    [side*46,14,pt-side*13,22,pt-side*8,33],[side*28,16,side*51,-10,side*38,-21]],mid)
                stroke([[side*44,-23],[side*66,-36,side*50,0,side*48,7]],silk,2.4)
                stroke([[side*34,30],[side*32,62,pt-side*9,76,pt,65]],mid,3.3)
                ellipse(Vector2(side*31,-24),Vector2(6,12),GOLD,1.8,INK,side*.52)
        "嘉然":
            shape([[-42,-6],[-33,-63,46,-53,44,1],[38,22,60,29,43,38],[41,56,20,60,12,45],
                [-17,51,-29,64,-49,48],[-72,41,-56,22,-44,20]],mid,3.2)
            for side in [-1,1]:
                var x: float = side*38
                ellipse(Vector2(x,-32),Vector2(22,22),mid,3.2)
                ellipse(Vector2(x-2,-36),Vector2(17,15),silk)
                stroke([[x-13,-33],[x-18,-47,x+6,-52,x+8,-41]],CREAM,2.7)
                shape([[x,23],[x+side*6,41,x+side*21,30,x+side*12,26],
                    [x+side*29,32,x+side*10,55,x-side*3,44]],silk)


func _mantle(silk: Color, mid: Color, deep: Color, shine: Color) -> void:
    var w := _sway*6
    if who=="贝拉":
        shape([[-15,5],[-39,17,-62,26,-68+w,60],[-51+w,47],[-49+w,57],[-38,32,-24,44,-10,30]],mid,3.2)
        stroke([[-26,20],[-41,30,-52,29,-59+w,47]],GOLD,2.2)
    elif who=="向晚" or who=="乃琳":
        shape([[-17,6],[-33,35,-28,48,-63+w,65],[-38+w,72,-18,52,-8,57],
            [19,63,31,78,54+w,69],[31,53,41,23,10,6]],mid,3.0)
        stroke([[-47+w,65],[-14,51,21,53,45+w,67]],shine,2.1)
    else:
        shape([[-16,2],[-32,14,-50,16,-54+w,34],[-61+w,53],[-45+w,46],[-49+w,56],[-11,44,-3,14,-16,2]],mid,3.2)
        stroke([[-25,17],[-46,23,-43,32,-52+w,44]],silk,2.3)
    shape([[-19,2],[17,2],[15,28,25,39,38,55],[8,64,-6,68,-40,57],[-26,40,-20,29,-19,2]],SLATE,3.4)
    shape([[3,9],[24,18,19,37,33,50],[18,52,14,56,8,55],[-3,49,0,28,3,9]],deep)
    stroke([[-31,55],[-3,63,20,55,29,52]],GOLD,1.8)
    match who:
        "嘉然":
            for x in [-25,-8,9,26]:
                shape([[-1,12],[x+12,30,x+13,49,x,55],[x-13,54,x-12,24,-1,12]],mid if x>0 else deep,2)
                _gem(x,44,3.9,silk)
            _flower(Vector2(-12,26),9.0,silk)
        "向晚":
            shape([[0,4],[16,18,7,43,25,48],[15,56,6,51,2,47],[-9,60,-19,61,-28,48],
                [-7,51,-22,19,0,4]],mid,2.4)
            stroke([[-19,52],[-2,50,-5,31,1,23]],silk,2.5)
        "珈乐":
            shape([[-17,0],[15,3],[0,26,-1,43,-8,51],[-17,39,-25,22,-17,0]],mid,2.4)
            stroke([[-14,10],[-4,16],[-9,41]],silk,2.0)
            _gem(-8,35,4.3,GOLD)
        "乃琳":
            shape([[-8,3],[26,15,9,34,27,49],[10,50,-2,39,-3,28],[-5,48,-23,53,-29,51],
                [-11,40,-22,18,-8,3]],silk,2.1)
            stroke([[-5,22],[-3,37,-11,42,-17,44]],mid,2.2)
        "贝拉":
            shape([[-18,5],[19,9],[23,19,0,43,-29,48],[-18,31,-16,18,-18,5]],mid,2.3)
            stroke([[-16,40],[1,31,13,23,18,14]],silk,2.1)
            _gem(4,23,5,GOLD)
    # Sleeves open to different gestures. Their cuffs do not move the feet.
    var high := who=="珈乐" or who=="向晚" or who=="贝拉"
    var hand := Vector2(43,12+_sway*2) if high else Vector2(32,34+_sway*2)
    shape([[10,1],[28,3,22,hand.y-4,hand.x-6,hand.y-6],[hand.x-3,hand.y+11],
        [21,hand.y+9,17,24,10,15]],deep,2.7)
    ellipse(hand,Vector2(7,7),INK)
    stroke([[hand.x-8,hand.y-6],[hand.x-6,hand.y+7]],GOLD,3.2)
    shape([[-14,2],[-25,1,-28,15,-31,30],[-17,38],[-10,14]],deep,2.5)
    ellipse(Vector2(-22,34),Vector2(7.4,8),INK)
    stroke([[-30,27],[-16,33]],silk,3)
    if who=="向晚":
        for i in 3:
            var p := hand+Vector2(9+i*4+_sway*3,-16-i*13)
            draw_circle(p,5.7-i,Color(silk,.24),true,-1,true)
            draw_arc(p,5.7-i,0,TAU,16,shine,1.3,true)
            draw_circle(p-Vector2.ONE*2,1.6,WOOL,true,-1,true)
    if who=="珈乐":
        var x := hand.x+7
        var y := hand.y-16
        stroke([[x,y+11],[x,y-3]],GOLD,6)
        glow(Vector2(x,y-9),29,GOLD,.54)
        shape([[x,y-19],[x-1,y-13,x-9,y-13,x-5,y-6],[x,y+3,x+10,y-7,x,y-19]],GOLD,1.6)
        ellipse(Vector2(x,y-7),Vector2(2.3,4.5),CREAM)


func _fringe(silk: Color, mid: Color, deep: Color, shine: Color) -> void:
    match who:
        "珈乐":
            shape([[-27,29],[-49,26,-50,-5,-44,-15],[-43,-43,-14,-56,9,-46],
                [34,-42,46,-20,40,2],[33,-6,32,-19,25,-23],[21,-11,13,-9,8,-9],
                [14,-14,15,-20,14,-24],[8,-10,-14,-4,-22,3],[-17,-3,-16,-10,-16,-16],
                [-27,-5,-31,14,-27,29]],mid,3.1)
            shape([[-41,-10],[-43,-40,-9,-55,19,-39],[-6,-43,-23,-30,-27,-17],
                [-23,-24,-14,-25,0,-33],[-12,-23,-12,-13,-17,-8],[-17,-11,-16,-20,-17,-21],
                [-32,-9,-30,7,-32,15]],silk)
            stroke([[-11,-37],[-2,-40,22,-36,29,-27]],shine,2.7)
            # A gilded crest opens like the shutters of the old town.
            shape([[-36,-13],[-52,-16,-59,-23,-61,-40],[-51,-30,-43,-29,-40,-29],
                [-49,-38,-49,-45,-47,-50],[-30,-36],[-32,-19]],GOLD,2.2)
            stroke([[-55,-30],[-41,-20]],BRASS,2)
            ellipse(Vector2(-34,-17),Vector2(8,9),deep,2,INK)
            _gem(-34,-17,5,CREAM)
            _gem(-34,-1,3.5,GOLD)
            _gem(-34,10,2.6,CREAM)
        "贝拉":
            shape([[-32,24],[-48,7,-44,-21,-33,-35],[-14,-59,30,-47,38,-24],
                [41,-14,39,-7,38,-4],[28,-11,29,-17,22,-27],[23,-19,19,-14,17,-13],
                [14,-24,5,-27,2,-26],[3,-17,-8,-6,-18,-6],[-13,-12,-13,-16,-14,-19],
                [-30,-9,-24,14,-32,24]],mid,3.1)
            shape([[-38,-10],[-44,-41,4,-60,28,-31],[13,-39,0,-37,-6,-33],[-7,-23,-21,-25,-23,-17],
                [-25,-27,-14,-31,-16,-32],[-32,-25,-34,-9,-38,-10]],silk)
            stroke([[-7,-39],[12,-45,26,-31,30,-25]],shine,2.5)
            shape([[-45,-47],[-66,-25,-47,8,-21,-7],[-46,-8,-51,-23,-45,-47]],GOLD,2.0)
            stroke([[-49,-35],[-54,-24,-46,-10,-37,-9]],CREAM,2.5)
            _gem(-32,-16,6,shine)
            _gem(-30,4,4,GOLD)
        "乃琳":
            shape([[-30,31],[-58,9,-45,-36,-23,-44],[-1,-56,40,-47,41,-19],
                [50,0,35,12,45,23],[37,22,34,12,35,0],[36,-19,17,-21,13,-31],
                [12,-19,-1,-12,-9,-12],[-2,-17,1,-21,0,-27],[-27,-9,-17,6,-10,9],
                [-19,12,-27,5,-27,2],[-26,19,-17,30,-12,33]],silk,3.2)
            shape([[-27,-32],[-46,-14,-37,17,-24,25],[-32,11,-30,-10,-21,-20],
                [-30,-16,-31,-9,-32,-2],[-37,-16,-26,-25,-27,-32]],mid)
            stroke([[15,-35],[21,-19,43,-22,39,8]],mid,2.8)
            # A six-point rosette of ice, with a pearl suspended below.
            var p := Vector2(-34,-21)
            for i in 6:
                var v := Vector2.from_angle(i*PI/3+PI/6)
                var normal := v.orthogonal()*5
                draw_colored_polygon(PackedVector2Array([p,p+v*10+normal,p+v*19,p+v*10-normal]),deep)
                draw_line(p,p+v*15,shine,2.4,true)
            ellipse(p,Vector2(6,6),GOLD,1.7)
            draw_circle(p,3.5,CREAM,true,-1,true)
            stroke([[-40,-11],[-44,9]],GOLD,2)
            ellipse(Vector2(-44,11),Vector2(4.2,6.5),shine,1.6)
        "向晚":
            shape([[-34,15],[-50,-8,-38,-44,-11,-45],[19,-51,47,-36,40,-2],
                [34,-7,30,-13,29,-19],[24,-14,22,-12,19,-11],[21,-17,19,-20,17,-24],
                [6,-12,-9,-15,-14,-9],[-14,-12,-12,-16,-7,-20],
                [-20,-18,-24,4,-14,10],[-26,12,-29,-2,-29,-5]],deep,3.1)
            shape([[-37,-11],[-35,-51,23,-50,33,-27],[12,-39,4,-31,-7,-32],
                [2,-29,8,-28,15,-29],[-6,-19,-18,-31,-37,-11]],mid)
            stroke([[-30,-31],[-16,-43,6,-42,15,-38]],silk,2.6)
            # Scallop and pearl, like the listeners' signal sent up from below.
            shape([[-33,-9],[-53,-14,-64,-27,-51,-30],[-53,-39,-45,-41,-41,-38],
                [-36,-49,-27,-41,-28,-35],[-18,-33,-24,-25,-33,-9]],silk,2)
            for x in [-52,-45,-37,-30]:
                stroke([[-33,-12],[x,-31 if x==-52 or x==-30 else -36]],mid,1.8)
            ellipse(Vector2(-34,-10),Vector2(7.5,7.5),CREAM,2.0)
            draw_circle(Vector2(-32,-12),3.8,WOOL,true,-1,true)
            _gem(-35,5,4.1,GOLD)
        "嘉然":
            shape([[-29,23],[-54,22,-51,-27,-31,-36],[-7,-54,32,-47,39,-23],
                [50,-14,45,12,37,13],[42,3,38,-11,30,-15],[25,-10,19,-12,17,-18],
                [16,-9,5,-9,1,-14],[-9,-6,-15,-10,-19,-17],[-33,0,-13,14,-21,23],
                [-21,15,-29,16,-29,23]],silk,3.0)
            shape([[-37,-20],[-53,4,-31,25,-32,15],[-34,6,-28,6,-27,10],
                [-36,-7,-20,-21,-20,-26],[-30,-23,-34,-17,-37,-9]],mid)
            stroke([[0,-15],[-5,-22,2,-33,9,-35]],mid,2.3)
            stroke([[-18,-35],[-8,-43,15,-41,23,-33]],WOOL,3.0)
            shape([[-12,-43],[-38,-69,15,-83,10,-51],[8,-43,1,-45,1,-52],
                [4,-46,10,-61,0,-61],[-12,-60,-10,-49,-5,-42]],silk,2.1)
            _flower(Vector2(-40,-20),16.5,mid,.6)
            _flower(Vector2(-27,-9),8.2,shine)
            _flower(Vector2(36,-37),10.0,CREAM,.2)


func _headlight() -> void:
    ellipse(Vector2(0,-4),Vector2(58,7),Color(INK,.48))
    shape([[-43,-10],[-26,-22],[21,-21],[38,-7],[27,-2],[-38,-2]],SLATE,3)
    stroke([[-23,-12],[-25,-6],[29,-7]],FELT,3.1)
    _at(Vector2(0,-42),-.19)
    shape([[-13,-31],[-57,-31,-56,29,-12,30],[9,30],[10,-31]],SLATE,3.2)
    stroke([[-39,-7],[-38,-16,-22,-25,-8,-24]],FELT,2.1)
    ellipse(Vector2(10,0),Vector2(25,32),BRASS,3.4)
    ellipse(Vector2(13,0),Vector2(19,26),GOLD,3.1)
    for x in [4,13,22]:
        stroke([[x,-19],[x,19]],CREAM,2.8)
    glow(Vector2(16,0),92,GOLD,.4+_breath*.2)
    ellipse(Vector2(16,0),Vector2(14,18),Color(CREAM,.45+_breath*.28))
    _gem(16,0,7+_breath,CREAM)


func _snow_cat() -> void:
    var ice := Color("90c3e4")
    ellipse(Vector2(0,-2),Vector2(51,7),Color("172438c0"))
    glow(Vector2(0,-58),103,ice,.45)
    # The tail balances a head turned over the shoulder.
    var dx := _sway*9
    shape([[-20,-15],[-64,-7,-76,-45,-57+dx,-71],[-41+dx,-90,-34+dx,-66,-45+dx,-59],
        [-61,-43,-46,-23,-20,-31]],WOOL,3.2)
    stroke([[-47+dx,-71],[-68+dx,-47,-55,-29,-38,-29]],ice,3.2)
    shape([[-25,-3],[-48,-13,-28,-59,2,-66],[20,-73,33,-27,25,-5],[13,-1],[5,-6],[-6,-2]],WOOL,3.2)
    shape([[-34,-14],[-29,-36,-14,-52,0,-60],[14,-46,11,-33,-6,-32],[-24,-32,-30,-22,-34,-14]],ice)
    for x in [4,18]:
        ellipse(Vector2(x,-8),Vector2(8,7),WOOL,2.3)
        stroke([[x,-8],[x+1,-4]],ice,1.8)
    _at(Vector2(8,-55+_breath*1.3),-.1)
    shape([[-21,-5],[8,3],[20,0],[25,7,7,14,-19,6]],Color("4076a4"),2.2)
    ellipse(Vector2(6,10),Vector2(5,6),GOLD,2.1)
    _at(Vector2(10,-74+_breath*1.8),-.11+_sway*.04)
    shape([[-32,6],[-35,-14],[-33,-36],[-25,-36,-19,-32,-11,-24],[0,-27,12,-26,17,-23],
        [35,-34],[32,-4],[36,5],[30,4],[32,10],[23,25,-12,25,-25,11],[-36,13]],WOOL,3.0)
    shape([[-29,-30],[-17,-21],[-29,-13]],Color("e9a9a3"))
    shape([[29,-28],[28,-13],[22,-20]],Color("e9a9a3"))
    shape([[3,-1],[9,-1],[6,3]],INK)
    stroke([[-1,6],[4,9,5,5,6,3],[8,6,10,7,14,5]],INK,1.7)
    for i in [-1,1]:
        var x: int = i*14+5
        if _blink:
            stroke([[x-6,0],[x-3,-4,x+3,-4,x+6,0]],INK,2.4)
        else:
            ellipse(Vector2(x,-3),Vector2(5,7),Color("30698b"),1.8)
            draw_circle(Vector2(x-1,-5),2.6,WOOL,true,-1,true)
        stroke([[i*22,5],[i*41,2]],WOOL,1.6)
        stroke([[i*23,8],[i*38,12]],WOOL,1.6)
    _gem(5,-14,4.8,ice)


# Residents share a coat pattern. Local trims and tools identify the trade,
# including at the small scales used aboard the ship.
const COATS := {
    "邮差": Color("bc5749"), "修表匠": Color("a3764c"),
    "守灯居民": Color("645e9c"), "养花人": Color("438e85"),
    "见习骑士": Color("6175a0"), "领唱者": Color("9266a4"),
    "乌尔刚": Color("bc683c"), "磨镜人": Color("798db4"),
    "守塔人": Color("426693"), "索道工": Color("bb7949"),
    "木雕师": Color("a76655"), "潜水员": Color("528784"),
    "守钟人": Color("466a9b"), "渔村长者": Color("508996"),
    "报讯员": Color("37829f"), "采珠人": Color("7868a5"),
    "拾梦人": Color("cf6995"),
}


func _traveller() -> void:
    var coat: Color = COATS.get(who,SLATE)
    var trim := coat.lightened(.47)
    var dark := coat.darkened(.52)
    var mechanical := who == "乌尔刚"
    var short := who in ["守灯居民","养花人","采珠人","拾梦人","邮差"]
    var tall := who in ["领唱者","守塔人","渔村长者","见习骑士"]
    var uy := -74.0 if mechanical else (-60.0 if tall else -52.0)
    if short:
        _flip *= .90
        _at(Vector2.ZERO)
    var neck := Vector2(0,uy+_breath*1.7)
    ellipse(Vector2(0,-3),Vector2(39,5),Color(INK,.48))
    if mechanical:
        _running_braces()
    else:
        for x in [-11,11]:
            draw_line(Vector2(x,-26),Vector2(x,-6),INK,10,true)
            ellipse(Vector2(x+2,-5),Vector2(8,5),INK)
            stroke([[x-4,-11],[x+4,-10]],trim,1.7)
    _at(neck)
    var hem := 30.0 if mechanical else -uy-13
    var tail := _sway*6
    shape([[-13,1],[-30,13,-32+tail,24,-47+tail,30],[-29+tail,30],[-30+tail,35],[-8,27],[8,8]],dark,2.8)
    stroke([[-15,9],[-25,22,-25+tail,22,-37+tail,27]],coat,2.2)
    shape([[-17,-1],[16,0],[26,11,17,hem*.5,33,hem-2],[12,hem+5],[-3,hem],[-20,hem+4],
        [-32,hem-3],[-20,hem*.4,-26,11,-17,-1]],coat,3.3)
    shape([[-18,1],[-8,14,-9,hem*.7,-3,hem-2],[-20,hem+1],[-29,hem-4],[-17,hem*.35,-27,9,-18,1]],dark)
    stroke([[-25,hem-5],[-16,hem-1],[-2,hem-4],[13,hem],[26,hem-5]],trim,2.1)
    stroke([[5,1],[4,14,11,hem-6,16,hem-1]],dark,2.3)
    for y in [16,25]:
        draw_circle(Vector2(7,y),2.1,GOLD,true,-1,true)
    shape([[-14,3],[-25,8,-27,18,-29,24],[-17,28],[-9,7]],coat,2.5)
    ellipse(Vector2(-23,26),Vector2(6,6.2),INK)
    stroke([[-28,20],[-17,24]],trim,2.0)
    var crown := neck+Vector2(0,-25)
    var tilt := _sway*.05+.03
    _at(crown,tilt)
    ellipse(Vector2(0,-4),Vector2(36,33),dark,3.1)
    ellipse(Vector2(6,1),Vector2(29,26),VOID,2.3)
    for eye: Vector2 in [Vector2(0,-1),Vector2(21,-2)]:
        if _blink:
            stroke([[eye.x-4,eye.y],[eye.x,eye.y+2],[eye.x+5,eye.y]],CREAM,2.1)
        else:
            glow(eye,13,GOLD,.24)
            ellipse(eye,Vector2(3.6,7.3),CREAM,0,INK,-.08)
    var lifted := who in ["木雕师","守灯居民","守塔人","修表匠","渔村长者","养花人","见习骑士","领唱者","拾梦人","采珠人","磨镜人"]
    if lifted:
        _at(crown-Vector2(0,3),tilt)
    _hat(coat,trim,dark)
    _at(neck)
    shape([[-24,-8],[-11,-2,7,-1,23,-7],[24,2],[6,13,-4,13,-22,4]],dark,2.6)
    stroke([[-21,-3],[-8,3,8,4,21,-2]],trim,2.4)
    _gem(4,5,4.5,GOLD)
    if who in ["木雕师","渔村长者"]:
        _at(crown,tilt)
        var beard := WOOL if who=="渔村长者" else FELT
        shape([[-21,8],[-10,14,2,18,14,9],[21,14,24,12,30,8],
            [26,29,10,38,-14,39],[-9,34],[-26,32,-20,18,-21,8]],beard,2)
        stroke([[-12,19],[0,24,16,18,22,18]],trim,2)
    _trade(neck,coat,trim,dark)


func _running_braces() -> void:
    for side: int in [-1,1]:
        var top := Vector2(side*12,-52)
        var knee := Vector2(side*16+6,-32)
        var heel := Vector2(side*19-3,-11)
        var arch := PackedVector2Array([top,knee,heel,heel+Vector2(15,6)])
        draw_polyline(arch,INK,13,true)
        draw_polyline(arch,SLATE,8,true)
        draw_polyline(arch,FELT,2.2,true)
        var x := heel.x
        shape([[x-4,-23],[x-21,-15,x-15,-3,x,-1],[x+18,-1],[x+19,-8],[x,-6],[x-8,-8,x-9,-13,x,-19]],BRASS,2.4)
        ellipse(knee,Vector2(8,8),GOLD,2.4)
        ellipse(knee,Vector2(3.5,3.5),INK)
        stroke([[x-10,-15],[x-13,-8,x-6,-4,x+5,-4]],GOLD,1.7)


func _hat(coat: Color, trim: Color, dark: Color) -> void:
    match who:
        "邮差", "报讯员":
            shape([[-35,-10],[-50,-34,-34,-39,-21,-37],[12,-40,34,-39,30,-20],
                [51,-17],[42,-9],[7,-17,-7,-10,-35,-10]],coat,3)
            stroke([[-33,-16],[2,-24,24,-22,31,-18]],GOLD,2.6)
            if who=="邮差":
                shape([[-21,-21],[-44,-22,-46,-42,-57,-47],[-30,-45,-20,-36,-21,-21]],WOOL,2.1)
                stroke([[-44,-39],[-20,-21]],BRASS,1.6)
            else:
                ellipse(Vector2(-27,0),Vector2(9,13),GOLD,2.5)
                stroke([[-31,2],[-52,-37]],FELT,3.3)
                draw_circle(Vector2(-52,-37),4.0,CREAM,true,-1,true)
                glow(Vector2(-52,-37),24,GOLD,.5)
        "修表匠", "守塔人":
            shape([[-31,-12],[-25,-52],[18,-49],[25,-16],[41,-13],[39,-8],[-43,-5],[-44,-11]],coat,3)
            stroke([[-25,-20],[21,-22]],GOLD,3)
            if who=="修表匠":
                for i in 9:
                    var v := Vector2.from_angle(i*TAU/9.0)
                    draw_line(Vector2(-20,-30)+v*10,Vector2(-20,-30)+v*15,GOLD,4.0,true)
                ellipse(Vector2(-20,-30),Vector2(10,10),CREAM,2)
                stroke([[-21,-37],[-20,-30],[-15,-27]],INK,2.0)
                draw_arc(Vector2(0,-1),10,0,TAU,22,GOLD,1.8,true)
                stroke([[-10,0],[-16,9,-12,16,-25,25]],GOLD,1.4)
            else:
                shape([[-26,-52],[-6,-65],[19,-49]],dark,2.3)
                _gem(-4,-36,8.0,GOLD)
        "木雕师":
            shape([[-28,-5],[-42,-37,-20,-45,8,-45],[21,-45,28,-41,31,-13],[-2,-6],[-14,-8],[-24,9]],coat,3)
            stroke([[-29,-17],[-11,-13,11,-21,29,-20]],WOOL,7)
            ellipse(Vector2(-10,-48),Vector2(9,9),FELT,2.4)
        "养花人", "渔村长者":
            var straw := Color("d7a268")
            shape([[-54,-8],[-32,-29,-14,-31,1,-47],[18,-30,38,-26,51,-14],
                [28,-10,-7,-5,-54,-8]],straw,3)
            stroke([[-39,-12],[-20,-15,1,-22,34,-17]],CREAM,2)
            for i in range(-2,3):
                stroke([[0,-42],[i*14,-15]],BRASS,1.8)
            if who == "养花人":
                shape([[-31,-21],[-51,-18,-44,-47,-55,-51],[-36,-46,-26,-37,-31,-21]],MOSS,2.6)
                _flower(Vector2(-28,-22),15,Color("f595ad"))
                _flower(Vector2(-11,-14),8,CREAM)
        "见习骑士", "乌尔刚", "索道工":
            if who=="见习骑士":
                shape([[-4,-37],[-2,-67,-38,-71,-52,-32],[-31,-43,-23,-46,-17,-31]],Color("dc5864"),2.8)
                stroke([[-40,-43],[-24,-55,-12,-48,-12,-38]],Color("f8a779"),2.7)
            var metal := FELT if who=="见习骑士" else GOLD
            shape([[-39,-9],[-37,-53,28,-54,35,-21],[45,-17],[43,-11],
                [-18,-9],[-21,12],[-37,12]],metal,3.2)
            stroke([[-34,-14],[-15,-20,24,-17,38,-16]],BRASS if who!="见习骑士" else coat,3.1)
            stroke([[-15,-32],[3,-41,17,-29,20,-24]],CREAM,2.8)
            if who == "乌尔刚":
                stroke([[-35,-20],[26,-24]],INK,7.8)
                for x in [-8,15]:
                    ellipse(Vector2(x,-24),Vector2(11,11),SLATE,2.5)
                    ellipse(Vector2(x+1,-25),Vector2(7,7),Color("71c5c7"))
                    stroke([[x-4,-22],[x+2,-29]],CREAM,2.0)
            elif who == "索道工":
                ellipse(Vector2(4,-30),Vector2(9,9),CREAM,2.3)
                glow(Vector2(4,-30),37,GOLD,.5)
            else:
                _gem(4,-23,7.2,coat)
                shape([[-21,4],[1,12,21,9,34,5],[31,19],[9,26],[-17,18]],coat,2.1)
                for i in 4:
                    stroke([[-9+i*10,10],[-9+i*10,18]],INK,2)
        "潜水员", "守钟人":
            if who=="潜水员":
                draw_arc(Vector2(0,-3),34,0,TAU,36,BRASS,10,true)
                draw_arc(Vector2(0,-3),33,0,TAU,36,GOLD,3.0,true)
                ellipse(Vector2(-29,-1),Vector2(10,13),BRASS,2)
                ellipse(Vector2(-29,-1),Vector2(4,7),SLATE,2)
                shape([[-16,-40],[-16,-50],[11,-50],[11,-40]],BRASS,2.7)
                stroke([[-10,-15],[0,-27,12,-24,20,-20]],trim,3.0)
                for n in 3:
                    var t := fposmod(n/3.0+_time*.42,1.0)
                    draw_arc(Vector2(-30-9*t+sin(t*8.0)*5,-18-t*46),2.5+t*4,0,TAU,16,Color(CREAM,1-t),1.5,true)
            else:
                draw_arc(Vector2(-5,-42),7,PI,TAU,16,GOLD,4,true)
                shape([[-42,-7],[-25,-15,-38,-43,-6,-44],[28,-46,21,-20,41,-12],[42,-8],[-43,-3]],coat,3)
                stroke([[-36,-10],[0,-13],[32,-15]],GOLD,2.3)
                ellipse(Vector2(-28,0),Vector2(6,7),GOLD,2)
        "领唱者", "守灯居民", "拾梦人", "采珠人", "磨镜人":
            # A choir hood, moon wrap or an unfurling flower.
            shape([[-34,23],[-54,-2,-36,-42,-11,-43],[11,-44,39,-32,37,-11],
                [21,-18,9,-14,-12,-6],[-24,6,-19,15,-34,23]],coat,3)
            stroke([[-35,14],[-18,-19,11,-23,31,-19]],trim,2.5)
            match who:
                "领唱者":
                    shape([[-28,-34],[-32,-51],[-16,-43],[-7,-59],[2,-40],[14,-51],[11,-32]],GOLD,2)
                    _gem(-11,-32,6.0,dark)
                "守灯居民":
                    stroke([[-22,-32],[-13,-39],[2,-37]],GOLD,2.3)
                    _gem(-26,-19,6.0,CREAM)
                "拾梦人":
                    _flower(Vector2(-19,-36),15.8,Color("ffbcd1"),.52)
                    _flower(Vector2(-33,-21),9.8,WOOL)
                "采珠人":
                    for i in range(6):
                        ellipse(Vector2(-28+i*9,-16-(5-abs(i-3))*3),Vector2(4.7,4.7),WOOL,1.3)
                "磨镜人":
                    shape([[-17,-46],[-48,-45,-45,-13,-25,-12],[-35,-26,-29,-43,-17,-46]],FELT,2.0)
                    draw_arc(Vector2(1,-1),10,0,TAU,20,GOLD,1.8,true)


func _trade(neck: Vector2, coat: Color, trim: Color, dark: Color) -> void:
    _at(neck)
    var palm := Vector2(29,19+_sway*1.3)
    if who in ["养花人", "拾梦人", "守塔人", "渔村长者"]:
        palm = Vector2(39,20+_sway*1.3)
    stroke([[14,7],[palm.x,palm.y]],INK,13)
    stroke([[12,4],[palm.x-3,palm.y-1]],dark,8)
    _at(neck+palm,-.075+_sway*.048)
    match who:
        "邮差":
            shape([[-21,-5],[12,-8],[14,14],[-20,17]],BRASS,2.4)
            shape([[-17,-4],[9,-6],[11,9],[-15,11]],WOOL,1.5)
            stroke([[-17,-4],[-4,4],[9,-6]],BRASS,1.8)
            draw_circle(Vector2(-3,3),3.0,coat,true,-1,true)
        "修表匠", "磨镜人":
            stroke([[2,8],[10,-15]],GOLD,4.1)
            ellipse(Vector2(14,-19),Vector2(12,13),Color("78a9c0"),2.5,INK,.2)
            stroke([[6,-18],[9,-23,10,-25,17,-26]],CREAM,2.0)
        "守灯居民":
            stroke([[-3,-1],[9,-18]],GOLD,3)
            _at(neck+palm+Vector2(13,3),_sway*.15)
            _lamp()
        "守塔人", "渔村长者", "养花人", "拾梦人":
            var bottom := -neck.y-palm.y-1.3
            stroke([[9,-47],[2,bottom]],INK,6.4)
            stroke([[9,-47],[2,bottom-.5]],BRASS,3.1)
            if who=="养花人" or who=="拾梦人":
                _flower(Vector2(9,-44),11.0,trim)
            elif who=="守塔人":
                _gem(9,-43,10.0,GOLD)
            else:
                stroke([[9,-45],[28,-39],[28,7]],CREAM,1.4)
                ellipse(Vector2(28,10),Vector2(3,6),GOLD)
        "乌尔刚", "木雕师":
            stroke([[0,9],[13,-24]],BRASS,5.6)
            if who=="乌尔刚":
                shape([[2,-27],[6,-36],[10,-24],[18,-22],[24,-29],[21,-17],[10,-13]],FELT,2.2)
            else:
                shape([[6,-17],[5,-32],[19,-33],[17,-13]],FELT,2.0)
                stroke([[9,-29],[16,-30]],CREAM,2.4)
        "索道工":
            for j in 3:
                ellipse(Vector2(j*3,2),Vector2(11,16),Color.TRANSPARENT,2.9,GOLD,-.22)
        "见习骑士":
            shape([[-14,-11],[6,-19],[22,-12],[18,11,8,14,4,17],[-6,12,-10,8,-14,-11]],dark,3.0)
            _gem(5,-2,8.1,GOLD)
        "领唱者", "报讯员":
            shape([[-19,-10],[-1,-5],[17,-13],[17,7],[-3,13],[-17,9]],WOOL,2.5)
            stroke([[-1,-5],[-2,11]],BRASS,1.5)
            for j in [0,5]:
                stroke([[2,j-2],[12,j-6]],BRASS,1.3)
        "采珠人":
            glow(Vector2(7,-9),28,CREAM,.55)
            ellipse(Vector2(7,-8),Vector2(9.5,9.5),FELT,2)
            draw_circle(Vector2(10,-12),4.4,WOOL,true,-1,true)
        "守钟人", "潜水员":
            shape([[-6,1],[8,-8],[16,-4],[13,8],[2,11]],GOLD,2)
    _at(neck+palm)
    ellipse(Vector2(-3,2),Vector2(6.3,6.3),INK)
