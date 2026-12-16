extends "res://art/ink.gd"

## Hand-drawn backdrops. Every layer can be redrawn independently, including
## after a room reload. Coordinates are in the 1920 x 1080 gameplay viewport.
var biome: String = ""
var variation: int = 0
var layer: int = 0
var _rng := RandomNumberGenerator.new()
var _room := 0
var _oval := PackedVector2Array()
var _halo := PackedVector2Array([Vector2.ZERO])
var _halo_tris := PackedInt32Array()
var _tints := {}

func _draw() -> void:
    if _oval.is_empty():
        for i in 12:
            _oval.append(Vector2.from_angle(TAU*i/12.0))
        _light_mesh()
    _room = posmod(variation, 4096)
    _rng.seed = variation + 5107 * layer
    match biome:
        "moon": _moon()
        "snow": _snow()
        "forest": _forest()
        "castle": _castle()
        "ocean": _ocean()
        "spring": _spring()
        "dawn": _dawn()
    draw_set_transform(Vector2.ZERO)

func _r(a: float, b: float) -> float:
    return _rng.randf_range(a, b)

func _place(at: Vector2, size := 1.0, mirror := 1.0, angle := 0.0) -> void:
    draw_set_transform(at, angle, Vector2(size * mirror, size))

# Instanced leaf silhouettes use a small polygon. Applying its scale and
# rotation natively avoids a trigonometry loop for every leaf in the grove.
func _leaf(p: Vector2, radius: Vector2, pigment: Color, a := 0.0) -> void:
    var tr := Transform2D(a,radius,0,p)
    draw_colored_polygon(tr*_oval,pigment)

# Use the ink glow falloff. Keep the ring topology and tints
# local to this layer so repeated windows need only a transform.
func _light_mesh() -> void:
    const STEPS := 28
    for k in 4:
        var r: float = [.16,.38,.68,1.0][k]
        for j in STEPS:
            _halo.append(Vector2.from_angle(TAU*j/STEPS)*r)
            var u := 1+k*STEPS+j
            var v := 1+k*STEPS+(j+1)%STEPS
            if not k:
                _halo_tris.append_array(PackedInt32Array([0,u,v]))
            else:
                _halo_tris.append_array(PackedInt32Array([u-STEPS,u,v,u-STEPS,v,v-STEPS]))

func _aura(p: Vector2, r: float, color: Color, alpha: float, stretch := Vector2.ONE) -> void:
    var key := Color(color,alpha)
    if not _tints.has(key):
        var pigments := PackedColorArray([key])
        for value: float in [.74,.37,.095,0.0]:
            var ring := PackedColorArray()
            ring.resize(28)
            ring.fill(Color(color,alpha*value))
            pigments.append_array(ring)
        _tints[key] = pigments
    var tr := Transform2D(0,stretch*r,0,p)
    RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),_halo_tris,tr*_halo,_tints[key])

func _sky(high: Color, haze: Color, low: Color, horizon: float) -> void:
    gradient(Vector2.ZERO, Vector2(1920, horizon), high, haze)
    gradient(Vector2(0, horizon), Vector2(1920, 1080), haze, low)

func _wash(path: Array, high: Color, low: Color, top: float, bottom: float) -> void:
    var points := curve(path, 24)
    var colors := PackedColorArray()
    for point in points:
        colors.push_back(high.lerp(low, clampf((point.y - top) / (bottom - top), 0, 1)))
    draw_polygon(points, colors)

# Tapered brushwork for calligraphic bark, ribbons and rock strata.
func _brush(path: Array, col: Color, w: float, tip := 0.1) -> void:
    var points := curve(path, 22)
    var n := points.size() - 1
    # A subpixel antialiased core keeps thin tapered tips continuous.
    if w < 6.0:
        draw_polyline(points, Color(col,col.a*.61), 1.0, true)
    var mesh := PackedVector2Array()
    var indices := PackedInt32Array()
    for i in points.size():
        var d := (points[mini(i+1,n)] - points[maxi(0,i-1)]).orthogonal().normalized()
        var half := d * lerpf(w, tip, float(i) / n) * 0.5
        mesh.append(points[i] + half)
        mesh.append(points[i] - half)
        if i:
            var j := i * 2
            indices.append_array(PackedInt32Array([j-2,j-1,j,j,j-1,j+1]))
    RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), indices, mesh, PackedColorArray([col]))

func _ring(c: Vector2, radius: float, col: Color, weight := 1.0) -> void:
    draw_arc(c, radius, 0, TAU, clampi(int(radius*1.1), 24, 180), col, weight, true)

func _spark(p: Vector2, scale_factor: float, col: Color) -> void:
    var v := Vector2(0,scale_factor)
    var h := Vector2(scale_factor*.52,0)
    var s := v*.12
    var t := h*.19
    draw_colored_polygon(PackedVector2Array([p-v,p+t-s,p+h,p+s+t,p+v,p+s-t,p-h,p-t-s]),col)

func _dust(n: int, low: float, hue: Color, luminous := false) -> void:
    for i in n:
        var p := Vector2(_r(0,1920),_r(0,low))
        var radius := _r(.45,2.45)
        if i % 13 == 0 or luminous:
            _aura(p, radius * 13, hue, 0.31)
        if i % 13 == 0:
            _spark(p, radius * 5, Color(hue,.9))
        else:
            draw_circle(p,radius,Color(hue,_r(.23,.84)),true,-1,true)

func _shaft(top: Vector2, bottom: Vector2, w: float, col: Color) -> void:
    var b := (bottom-top).orthogonal().normalized()*w
    var a := b*.35
    var fade := Color(col,0)
    draw_polygon(PackedVector2Array([top-a,top+a,bottom+b,bottom-b]),PackedColorArray([col,col,fade,fade]))

func _ribbon_cloud(p: Vector2, sc: float, hue: Color) -> void:
    _place(p,sc)
    _aura(Vector2.ZERO,328,hue,hue.a*.7,Vector2(1,.075))
    shape([[-367,8],[-217,2,-121,4,-69,-10],[-58,-17,-27,-20,-21,-15],
        [-2,-28,33,-20,31,-12],[69,-25,145,-23,234,-18],
        [134,-17,131,-4,79,-3],[176,1,190,-4,361,8]],hue)
    _brush([[-39,13],[67,22,178,13,285,14]],hue,3)
    _brush([[61,-26],[-8,-35,-168,-11,-224,-16]],hue,2)
    _place(Vector2.ZERO)

func _haze(y: float, col: Color, n := 14) -> void:
    for i in n:
        var p := Vector2(_r(-100,2020),_r(y-70,y+70))
        _aura(p,_r(200,580),col,.13,Vector2(1,_r(.08,.27)))


# Candle windows are solid mullioned lancets. No circular halo glyphs, which
# would otherwise compete with the attack telegraph.
func _window(p: Vector2, w: float, h: float, col: Color, trim: Color) -> void:
    var x := p.x
    var y := p.y
    shape([[x-w,y+h],[x-w,y+9],[x-w*.54,y+2],[x,y],[x+w*.54,y+2],[x+w,y+9],[x+w,y+h]],col,2,trim)
    draw_line(p,p+Vector2(0,h),trim,w*.24)
    draw_line(p+Vector2(-w,h*.44),p+Vector2(w,h*.44),trim,w*.25)
    draw_line(p+Vector2(-w-3,h),p+Vector2(w+3,h),trim,w*.32)
    if col.r>.7:
        _aura(p+Vector2(0,h*.61),h*1.4,col,.36)

func _cottage(wall: Color, roof: Color, pane: Color, winter := false) -> void:
    var dark := wall.darkened(.28)
    var lit := wall.lightened(.105)
    var x := 59.0
    if winter:
        _brush([[x,24],[x-26,-36,x+67,-24,x+39,-78],[x+24,-106,x+95,-95,x+161,-139]],Color("dcfcff4f"),11)
    shape([[-86,330],[-86,91],[-18,0],[67,79],[126,110],[120,330]],wall,3,dark)
    shape([[58,84],[126,91],[123,330],[58,330]],dark)
    shape([[44,56],[44,11],[39,11],[39,3],[73,3],[73,12],[68,12],[68,62]],dark)
    shape([[-18,-8],[42,21,77,71,144,100],[63,105]],dark)
    shape([[-18,-8],[12,-8],[39,25,91,70,144,100],[78,90]],roof)
    shape([[-98,115],[-39,24,-52,58,-18,-9],[20,50,26,61,78,109],[51,99],[-18,23],[-71,108]],roof)
    stroke([[-83,117],[-18,24],[63,111]],dark,6)
    for j in 5:
        var y := 113+j*31
        draw_line(Vector2(-84,y),Vector2(56,y),lit,2)
    for j in 2:
        _window(Vector2(-56+j*77,123),14,38,pane if _r(0,1)>.26 else dark,dark)
    _window(Vector2(-17,58),13,35,pane,dark)
    _window(Vector2(86,134),10,33,pane if _r(0,1)>.54 else wall,dark)
    shape([[-37,268],[-36,212],[-29,185,-4,184,4,210],[4,268]],dark)
    if winter:
        shape([[-104,115],[-67,54,-29,8,-18,-13],[2,9,40,69,85,99],
            [87,114,72,110,71,103],[68,116,55,114,57,98],[-7,38,-7,26,-18,15],
            [-50,56,-70,92,-74,103],[-73,121,-88,126,-89,112]],roof)
        stroke([[37,2],[73,2]],roof,9)
    else:
        for x0 in [-87,59,129]:
            draw_line(Vector2(x0,95),Vector2(x0-2,318),dark,5)
        stroke([[-55,185],[31,185]],dark,6)

# Bella • A graduated needle crosses the lunar disk. Two different spirals
# pass respectively behind and in front of the needle.
func _moon() -> void:
    var silver := Color("d6f6ff")
    var ink := Color("0d182b")
    var x := 780.0 + 90 * (_room % 5)
    var c := Vector2(x, 272)
    if layer == 0:
        _sky(Color("10243b"),Color("94babe"),Color("3b516d"),570)
        _aura(c,901,silver,.43)
        _dust(222,540,silver)
        _place(c)
        for r in [225.0,231.0,301.0,445.0]:
            _ring(Vector2.ZERO,r,Color(silver,.36))
        for j in range(3):
            _aura(Vector2.ZERO,365-j*47,silver,.46)
        draw_circle(Vector2.ZERO,205,Color("d9efe9"),true,-1,true)
        _aura(Vector2(-45,-18),216,Color("ffffef"),.95)
        for j in 80:
            var radius := _r(136,195)
            var p := Vector2.from_angle(_r(-1.2,2.5))*radius
            draw_circle(p,minf(_r(1,21),204-radius),Color("6299bb12"),true,-1,true)
        _ring(Vector2.ZERO,205,Color("ffffed"),4)
        for j in range(24):
            var p := Vector2.from_angle(TAU*j/24.0)*229
            draw_circle(p,2.7,silver)
            if j%3==0: _spark(p,15,silver)
        for s:float in [-1,1]:
            for j in 4:
                var h := 149-j*8
                _brush([[s*11,h],[s*326,h-25,s*490,-144,s*1000,-110-j*23]],Color("d4f2f553"),2)
        _place(Vector2.ZERO)
        for j in 11:
            _ribbon_cloud(Vector2(_r(0,1920),_r(230,530)),_r(.65,1.56),Color("dff6f56a"))
        # Remote peers of the central tower, half buried in sand.
        for j in 15:
            var px := _r(-10,1990)
            if absf(px-x)<240: continue
            var h := _r(315,614)
            _place(Vector2(px,h),_r(.44,1.28))
            var c1 := Color("52778978")
            shape([[-70,780],[-25,169],[-45,93],[-22,110],[0,0],[20,110],[42,93],[28,160],[68,780]],c1)
            _ring(Vector2(0,62),29,c1,4)
        _place(c)
        var dark := Color("233c56")
        for s:float in [-1,1]:
            _place(c,1,s)
            for j in 4:
                var u := 56+j*167
                var t := 240+j*34
                shape([[u,t],[u+169,t+32],[u+169,506],[u+142,506],
                    [u+137,t+115,u+132,t+88,u+79,t+63],[u+27,t+86,u+25,t+114,u+23,506],[u,506]],Color("476580"))
                stroke([[u,t],[u+167,t+32]],silver,2)
                for m in 8:
                    draw_line(Vector2(u+m*20,t-11+m*4),Vector2(u+m*20,t+3+m*4),Color("527089"),2)
            _brush([[65,276],[235,315,399,266,752,4]],Color("638096"),7)
        _place(c)
        for j in 4:
            var k := 10.0+j*73
            var a := 87.0+j*21
            stroke([[-a,k],[0,k-56,a+38,k-21,a,k+12]],Color("7094aa"),5)
        _wash([[-128,499],[-79,240],[-79,183],[-61,201],[-54,81],[-34,119],[-19,-52],
            [0,-191],[19,-52],[34,119],[54,81],[61,201],[79,183],[79,240],[128,499]],dark,Color("4d6b83"),60,455)
        for s:float in [-1,1]:
            _place(c,1,s)
            shape([[9,-101],[23,81],[15,59],[43,326],[12,361],[19,195]],Color("90c3cc"))
            _brush([[75,215],[64,282,95,338,99,381]],Color("cef3f6"),3)
            for j in 18:
                var t := -28.0+21*j
                draw_line(Vector2(3,t),Vector2(9+(j%3)*3,t),silver,1.8)
            for j in 3:
                var h := j*97
                shape([[32,97+h],[31,46+h,85,60+h,81,-7+h],[90,48+h,63,76+h,34,120+h]],dark,1.7,silver)
        _place(c)
        for j in 4:
            var k := 10.0+j*73
            var a := 87.0+j*21
            stroke([[-a,k],[-a-63,k+49,a-10,k+57,a,k+12]],Color("2b4867"),12)
            stroke([[-a,k-4],[-a-63,k+45,a-10,k+53,a,k+8]],Color("d8f9ff"),2)
            _spark(Vector2(a,k+13),14,silver)
        _ring(Vector2(0,-84),38,dark,5)
        _ring(Vector2(0,-84),32,Color("598fa8"),1.7)
        _spark(Vector2(0,-84),22,Color("fffbe8"))
        _place(Vector2.ZERO)
        _aura(Vector2(x,600),850,silver,.57,Vector2(1,.18))
        _dunes(0)
    elif layer==1:
        _dunes(2)
        for side:float in [-1,1]:
            _place(Vector2(0 if side>0 else 1920,0),1,side)
            var y := _r(242,436)
            shape([[-80,y+50],[112,y+21],[184,y-33],[168,y+26],[96,y+99,198,y+310,320,918],[-80,980]],Color("182e49"))
            shape([[163,y+7],[118,y+124,214,656,320,918],[225,874],[104,y+162,66,y+129,135,y+27]],Color("476789"))
            _brush([[71,y+113],[33,y+174,114,y+226,166,y+425]],Color("a9d2d5"),5)
            stroke([[56,y-23],[86,y-6,113,y-3,135,y-41]],ink,3)
            _ring(Vector2(87,y-42),38,Color("203e56"),7)
            _spark(Vector2(87,y-42),18,silver)
            for j in 9:
                var pos := Vector2(63+j*.83,y+137+22*j)
                if j%3:
                    draw_line(pos-Vector2(4,0),pos+Vector2(4,0),Color("6893a5"),1.7)
                else:
                    _ring(pos,8,Color("6893a5"),1.4)
                    _spark(pos,10,silver)
            shape([[87,y-44],[99,y+62],[73,y+65]],ink)
        _place(Vector2.ZERO)
        _dust(45,900,silver)
    else:
        _corners(ink,Color("50768a"),true)

func _dunes(start: int) -> void:
    for i in range(start,start+2):
        var y := 593.0+86*i
        var glow_col: Color = [Color("d9e9e2"),Color("afc7cc"),Color("7994ac"),Color("425774")][i]
        var shadow: Color = [Color("7292a4"),Color("4e6889"),Color("324d69"),Color("1e2f4f")][i]
        var side := 1 if i in [1,2] else -1
        _place(Vector2(0 if side>0 else 1920,y),1,side)
        var k := _r(270,576) + (444 if i==2 else 0)
        var d := _r(-96,-55)
        _wash([[-85,11],[-8,-12,k-110,d,k,d],[k+230,d,953,51,1367,17],[1478,10,1718,-144,2000,-112],
            [2000,500],[-85,500]],glow_col,shadow,d,64)
        _wash([[k,d],[k+245,d+7,976,59,1360,18],[1487,33,1709,-137,2030,-109],[2030,415],[-85,412],[-85,126],
            [199,105,k+284,d+40,k,d]],shadow,shadow.darkened(.26),d,138)
        _brush([[k,d],[k+222,d,965,65,1430,13]],glow_col,5)
        for j in 6:
            var h := d+j*4
            _brush([[k-38,h],[k-88,h-3,126,22+j*7,-74,75+j*3]],Color(shadow,.36),1.5)
        for j in 42:
            var u := k+_r(-156,55)
            var h := d + _r(-46,30)
            var radius := _r(.75,2)
            ellipse(Vector2(u,h),Vector2(radius*1.7,radius*.66),Color(glow_col,_r(.2,.7)))
        _aura(Vector2(k,d),430,glow_col,.28,Vector2(1,.16))
        _place(Vector2.ZERO)

func _corners(ink: Color, edge: Color, suspended := false) -> void:
    for s:float in [1,-1]:
        _place(Vector2(0 if s>0 else 1920,0),1,s)
        shape([[-72,-21],[520,-21],[212,8,91,73,18,363],[4,460],[-72,515]],ink)
        _brush([[9,398],[82,79,211,22,474,-2]],edge,6)
        _brush([[15,282],[49,92,105,51,221,-9]],edge,2)
        for j in 7:
            var x := 45+j*40
            var h := 352.0*exp(-x*.009)+_r(25,108)
            if suspended:
                var a := Vector2(x,h)
                draw_line(Vector2(x,-3),a,ink,1.5)
                draw_circle(a,5,ink)
                _ring(a,10,ink,2)
                shape([[x,h+11],[x-5,h+25],[x,h+54],[x+6,h+25]],ink)
                draw_line(a+Vector2(0,18),a+Vector2(0,33),edge,1.7)
        _place(Vector2.ZERO)


# Eileen • A myriapod constellation adorns the cloud whale. The same white
# mantle rests on roofs, fir boughs and the mountain ridges.
func _snow() -> void:
    var ice := Color("def8ff")
    var night := Color("0d1c35")
    var gold := Color("ffdf98")
    if layer==0:
        _sky(Color("0f2049"),Color("76b6cb"),Color("576b96"),522)
        _aura(Vector2(840,380),860,Color("5dede7"),.34,Vector2(1,.39))
        for j in 194:
            var x := j * 10.0
            var u := j * .32
            var y := 175+sin(u*.128)*92+cos(u*.21)*46
            var c := Color("51efdc").lerp(Color("c788fa"),sin(u*.21)*.44+.48)
            _shaft(Vector2(x,y),Vector2(x+141,y-_r(218,412)),22,Color(c,.12))
            _aura(Vector2(x,y),145,c,.026,Vector2(1,.4))
        _dust(228,499,ice)
        for j in range(12):
            var x := j*184.0
            var y := _r(307,528) + sin(x*.012)*23
            _place(Vector2(x,y),_r(.73,1.42),1 if j%2 else -1)
            _peak(Color("6896b7"),Color("ade0e8"))
        _place(Vector2.ZERO)
        _haze(544,ice)
        _aura(Vector2(941,465),1177,Color("d9fffb"),.53,Vector2(1,.197))
        for i in 17:
            _ribbon_cloud(Vector2(_r(0,1920),_r(441,633)),_r(.72,1.7),Color("b4def3a4"))
        _aura(Vector2(971,281),658,ice,.28,Vector2(1,.5))
        _place(Vector2(845+(_room%4)*72,205+(_room%3)*22),_r(.9,1.07),-1 if _room%2 else 1,-.08)
        _whale()
        _place(Vector2.ZERO)
        for j in range(7):
            var y := _r(366,553)
            _ribbon_cloud(Vector2(_r(0,1920),y),_r(.66,1.6),Color("bce2ef86"))
        for side:float in [-1,1]:
            _place(Vector2(352 if side==1 else 1671,323 if side==1 else 392),1.22,side)
            _peak(Color("3d5e90"),Color("b4dae8"))
        _place(Vector2.ZERO)
        _aura(Vector2(960,628),1200,ice,.58,Vector2(1,.144))
        for j in 46:
            var x := _r(0,1920)
            var y := 748-absf(x-970)*.137+_r(-25,75)
            _place(Vector2(x,y),_r(.5,1.06))
            _spruce(Color("45678f"),Color("9fcde0"))
        _place(Vector2.ZERO)
        _haze(755,ice)
        gradient(Vector2(0,488),Vector2(1920,780),Color(ice,0),Color("badeeea9"))
    elif layer==1:
        for j in range(15):
            var x := 145.0*j-55
            var y := 531+121*sin(x*.00164)+_r(-30,55)
            _place(Vector2(x,y),_r(.6,.96),1 if j%2 else -1)
            _cottage(Color("283f65"),Color("b5d4e1"),gold,true)
        _place(Vector2.ZERO)
        _wash([[-80,690],[436,679,625,825,985,800],[1276,775,1688,666,2040,719],
            [2040,1100],[-80,1100]],Color("92bdd2"),Color("233456"),684,910)
        for side:float in [-1,1]:
            var x := 206 if side>0 else 1713
            _place(Vector2(x,538),1.26,side)
            _cottage(Color("182c51"),Color("c9e6ed"),gold,true)
            for j in 5:
                _place(Vector2(x+side*(j*101-292),954),_r(1.38,2.3)-j*.12,side)
                _spruce(Color("1e3357"),Color("648cae"))
        # The enamel cat signs are part of the architecture.
        for s:float in [-1,1]:
            _place(Vector2(384 if s>0 else 1536,669),1,s)
            var rim := Color("6587a7")
            stroke([[-98,171],[-98,-84]],night,12)
            stroke([[-95,171],[-95,-83]],rim,2)
            stroke([[-98,28],[-37,10,-73,-76,13,-66]],night,6)
            stroke([[-116,-71],[39,-71]],night,7)
            draw_circle(Vector2(-98,-91),11,night)
            _ring(Vector2(-9,-92),22,night,5)
            for x0 in [-19,19]:
                draw_line(Vector2(x0,-67),Vector2(x0,0),night,3)
            draw_circle(Vector2.ZERO,49,night,true,-1,true)
            _ring(Vector2.ZERO,41,rim,3)
            shape([[-25,-31],[-10,-16],[10,-16],[25,-31],[26,5],[19,33,-19,33,-26,5]],ice)
            stroke([[-17,-3],[-14,0],[-9,-3]],night,3)
            stroke([[17,-3],[14,0],[9,-3]],night,3)
            _spark(Vector2(0,9),5,night)
            _aura(Vector2.ZERO,84,gold,.21)
        _place(Vector2.ZERO)
        _wash([[-60,837],[361,787,351,942,774,944],[1376,920,1356,901,1663,886],[1872,867,1817,821,2020,834],[2020,1090],[-60,1090]],Color("80aac9"),night,821,982)
        _haze(881,Color("94c8ee"))
        _dust(131,890,ice)
    else:
        for side:float in [-1,1]:
            _place(Vector2(-83 if side>0 else 2003,398),2.53,side)
            _spruce(night,Color("365373"))
            _place(Vector2(0 if side>0 else 1920,0),1,side)
            for j in 3:
                var h := j*48
                _brush([[-120,205+h],[51,181+h,123+j*25,28+h,416+j*70,-65]],night,54-j*7)
                _brush([[-73,185+h],[78,134+h,105+j*25,21+h,403+j*66,-68]],Color("395776"),14-j*2)
            for j in 29:
                var x := _r(7,359)
                var y := 181-x*.55
                _brush([[x,y+21],[x-11,y+40,x-16,y+113,x-74,y+136]],night,22)
                _brush([[x+9,y+31],[x+2,y+64,x-5,y+73,x-30,y+114]],night,14)
                _brush([[x-4,y+5],[x-33,y+72,x-64,y+99,x-102,y+108]],Color("1d3453"),12)
        _place(Vector2.ZERO)

func _peak(blue: Color, snow: Color) -> void:
    shape([[-456,457],[-205,194],[-182,154],[-152,133],[-69,31],[-36,56],[0,0],[91,120],[101,108],
        [124,154],[133,152],[269,325],[292,317],[466,511],[-434,512]],blue)
    shape([[0,0],[-31,171],[-19,145],[-58,318],[-137,404],[-114,316],[-167,368],[-127,249],
        [-192,301],[-161,254],[-277,364],[-190,238],[-205,250],[-182,154],[-152,133],[-69,31],
        [-36,56]],snow)
    shape([[0,0],[91,120],[101,108],[124,154],[133,152],[230,298],[138,211],[99,199],[88,163],[72,186],[47,99],[48,134]],snow)
    for i in 5:
        _brush([[-51-i*5,99+i*18],[-123-i*12,200+i*25]],Color(blue,.55),5.2)
    _brush([[6,112],[13,305,46,276,99,392]],Color(snow,.53),15)

func _whale() -> void:
    var light := Color("aee8f0")
    var dark := Color("1c3860")
    # The far fluke, lower jaw, rorqual pleats and both pectoral fins.
    shape([[-81,31],[32,35,108,174,213,190],[123,199,59,173,9,140]],dark)
    shape([[290,34],[365,-48,342,-120,417,-147],[435,-151,462,-141,496,-157],
        [482,-123,461,-103,421,-79],[386,-61,373,14,353,29]],Color("315278"),2,dark)
    _wash([[-422,-16],[-420,-82,-278,-110,-173,-110],[31,-108,70,1,246,17],[313,23,339,-28,351,-44],
        [363,-66,456,-80,519,-45],[475,-47,476,-20,417,-15],[367,-12,345,50,289,66],
        [174,103,53,80,-62,120],[-235,177,-392,98,-422,-16]],dark,Color("4e86a6"),-100,139)
    stroke([[-420,-13],[-420,-82,-278,-110,-173,-110],[31,-108,70,1,246,17],[313,23,339,-28,351,-44]],light,4)
    shape([[13,-45],[56,-41,78,-52,105,-48],[81,-37,111,-20,155,0]],Color("234067"))
    shape([[-421,-16],[-352,3,-359,21,-257,30],[-95,43,-41,113,230,70],
        [107,93,58,91,-62,133],[-233,184,-392,103,-421,-16]],Color("91bacf"),2,dark)
    for j in 6:
        _brush([[-392+j*9,13+j*4],[-298+j*8,124-j*10,-172,181-j*15,-28,114-j*4]],Color("43698b"),3)
    _brush([[-421,-15],[-298,8,-377,21,-212,33]],dark,5)
    _wash([[-108,50],[-55,65,5,133,157,172],[37,187,-69,139,-137,70]],Color("223d65"),Color("497499"),40,181)
    _brush([[-137,70],[-53,151,65,187,157,172]],light,4)
    for j in range(3):
        _brush([[-96+j*10,90],[-45,142-j*5,43,156,82,162]],Color(light,.48),3.5)
    _brush([[-366,-59],[-310,-103,-190,-89,-123,-79]],Color(light,.47),9)
    _brush([[341,-5],[381,-74,467,-56,503,-50]],light,3.2)
    for j in range(43):
        var x := _r(-255,269)
        var y := x*.195+_r(-19,10)
        var point := Vector2(x,y)
        ellipse(point,Vector2(_r(1.1,4),1.9),Color(light,_r(.25,.76)),0,INK,.28)
    for j in range(4):
        _brush([[-175+j*17,-45],[48,49-j*7,59,6+j*41,312,39+j*4]],Color(light,.64),2)
    for j in 5:
        var point := Vector2(-159+j*67,-31+18*j)
        _spark(point,10,Color("f7faf1"))
        _aura(point,53,light,.44)
    var eye := Vector2(-251,12)
    ellipse(eye,Vector2(14,9),dark)
    ellipse(eye,Vector2(8,5),Color("fff7c5"))
    _aura(eye,50,Color("ffcf8a"),.44)
    for j in 3:
        _brush([[-328+j*33,35],[-141,257+j*19,210+j*43,84,370+j*43,63]],Color(light,.82),2.4)

var _spruce_paths: Array[PackedVector2Array] = []

func _spruce(dark: Color, snow: Color) -> void:
    if _spruce_paths.is_empty():
        _fir_paths()
    shape([[-4,12],[0,-212],[6,12]],dark)
    for i in _spruce_paths.size():
        draw_colored_polygon(_spruce_paths[i],snow if i%2 else dark)

func _fir_paths() -> void:
    for s:float in [-1,1]:
        for i in range(6):
            var x := s*(18+i*9)
            var y := -208.0+i*28
            _spruce_paths.append(curve([[0,y],[x*.46,y+44,x*.83,y+45,x,y+39],[x*.91,y+52],[x*1.16,y+53],
                [x*.86,y+66,x*.36,y+67,0,y+57]],6))
            _spruce_paths.append(curve([[0,y],[x*.61,y+42,x*.72,y+39,x,y+39],[x*.87,y+56,x*.58,y+47,x*.51,y+45],
                [x*.33,y+51,x*.23,y+44,0,y+37]],6))

# Carol • Glimmerwood. The gnarled upper branch grows out of the hollow
# trunk. Smaller fruiting bodies lead toward the candle-maker's lodge.
func _forest() -> void:
    var gold := Color("ffdc92")
    var pale := Color("c4b4ed")
    var ink := Color("130e26")
    var ash := Color("382951")
    var x := 645.0+127*(_room%6)
    if layer==0:
        _sky(Color("191735"),Color("8269a0"),Color("1d1734"),421)
        _aura(Vector2(901,379),888,pale,.62)
        for d in 2:
            for j in 20:
                var px := j*106+_r(-76,89)
                _place(Vector2(px,799),_r(.61,.89)+.23*d,1 if j%2 else -1,_r(-.17,.17))
                var c := Color("3c33532a") if d==0 else Color("2e204340")
                _brush([[64,63],[-175,-156,83,-289,-39,-540],[-83,-636,-27,-852,-181,-1120]],c,_r(44,162),18)
                _brush([[-43,-533],[45,-591,163,-624,177,-843]],c,29)
        _place(Vector2.ZERO)
        _aura(Vector2(x-30,432),671,Color("e2bbff"),.58)
        for j in 14:
            var top := Vector2(_r(489,1751),-78)
            _shaft(top,top+Vector2(-354,886),_r(14,147),Color("fff0ff2a"))
        _haze(614,Color("ecc6ff"))
        for j in 17:
            _place(Vector2(j*116+_r(-66,85),_r(811,869)),_r(.38,1.12),1 if j%2 else -1)
            _toadstool(Color("4c3a6b"),Color("907cb5"),Color("c4a6d5"))
        _place(Vector2.ZERO)
        _haze(785,pale)
        _place(Vector2(x+180,846),.88,-1)
        _elder(ash,Color("60426f"))
        _place(Vector2(x,769),1,1)
        _lodge(gold)
        _place(Vector2.ZERO)
        for j in 12:
            var y := 733+j*4
            _aura(Vector2(x+_r(-330,310),y),155,Color("ff9b79"),.118,Vector2(1,.16))
        _wash([[-60,711],[82,692,294,697,465,758],[798,847,1335,697,1990,723],[1990,1100],[-60,1100]],
            Color("543561"),Color("211831"),691,932)
        _aura(Vector2(x-19,657),252,Color("ff994e"),.32)
        _dust(102,829,Color("97f0db"),true)
    elif layer==1:
        for side:float in [-1,1]:
            var edge := 0 if side==1 else 1920
            _place(Vector2(edge+side*_r(121,273),905),_r(1.07,1.24),side)
            _elder(Color("251939"),Color("47315c"))
            for j in 6:
                _place(Vector2(edge+side*(j*96+_r(4,33)),916+_r(-20,52)),_r(.3,1.25)-j*.035,side,_r(-.1,.19))
                _toadstool(Color("2d1c42"),Color("996285"),Color("ffe5b1"))
            for j in 6:
                _place(Vector2(edge+side*_r(50,620),932),_r(.4,1.6),side)
                _fern(Color("1c152f"),Color("443154"))
            for j in 8:
                _place(Vector2(edge+side*(_r(84,441)+64),-42),1,side)
                _trailing(_r(244,534),Color("211734"),Color("67437f"))
        _place(Vector2.ZERO)
        for i in 42:
            var p := Vector2(_r(31,1882),_r(126,846))
            _aura(p,45,gold,.43)
            draw_circle(p,_r(1.3,3.35),Color("fff5a7"),true,-1,true)
        gradient(Vector2(-70,799),Vector2(2020,922),Color(ink,0),ink)
        draw_rect(Rect2(-70,922,2100,168),ink)
    else:
        _bower(ink,Color("342549"))

func _elder(bark: Color, rim: Color) -> void:
    var shade := bark.darkened(.22)
    # The fork and the secondary limb are separate to keep the winding
    # negative space open, even at small scales.
    shape([[-111,42],[-141,-149,-32,-172,-52,-326],[-63,-423,-166,-417,-117,-582],
        [-98,-663,-164,-765,-197,-950],[-83,-976],[-135,-771,7,-712,-51,-562],
        [-74,-471,47,-462,36,-332],[19,-195,177,-119,311,-76],
        [178,-66,112,-109,44,-132],[78,-69,199,-54,223,41]],bark)
    shape([[-84,-417],[-21,-511,81,-535,95,-655],[117,-837,318,-723,389,-885],
        [374,-728,154,-795,141,-653],[118,-533,4,-485,33,-335]],bark)
    _brush([[7,-181],[66,-362,-117,-420,-90,-529],[-53,-656,-155,-723,-119,-853]],shade,34)
    _brush([[161,10],[27,-128,-109,-12,-46,-245]],shade,49)
    _brush([[177,-55],[-106,-123,71,-276,7,-389]],rim,14)
    _brush([[264,-69],[143,-86,46,-177,44,-263]],rim,9)
    _brush([[-31,-88],[-21,-235,-106,-260,-62,-354]],rim,6)
    _brush([[16,-372],[5,-515,137,-521,131,-651],[129,-756,308,-723,363,-833]],rim,8)
    _brush([[-39,-411],[-45,-532,92,-525,126,-692]],rim,4)
    _brush([[-41,-477],[-104,-515,-34,-629,-79,-684]],rim,9)
    _brush([[76,-549],[193,-695,318,-567,416,-677]],bark,31)
    _brush([[285,-610],[340,-670,281,-706,411,-744]],bark,12)
    _brush([[312,-623],[411,-613,421,-709,566,-639]],bark,11)
    _brush([[121,-644],[205,-750,140,-823,231,-935]],bark,34)
    _brush([[-87,-501],[-235,-533,-266,-687,-252,-776]],bark,39)
    _brush([[-131,-541],[-324,-591,-327,-451,-450,-615]],bark,19)
    _brush([[-100,-132],[-174,-78,-216,-87,-329,14]],bark,43)
    _brush([[148,-688],[199,-755,318,-683,392,-862]],rim,2.9)
    stroke([[-33,-351],[-24,-388,-74,-448,-80,-403],[-84,-376,-57,-372,-62,-392]],rim,4.5)
    for i in 21:
        var x := _r(156,415)
        var y := -638-sin(x*.014)*27
        _leaf(Vector2(x,y),Vector2(22,8),bark,_r(-1.4,1.3))

func _lodge(gold: Color) -> void:
    var wall := Color("5b395b")
    var trim := Color("2d1e3a")
    var tile := Color("82496a")
    _brush([[89,-275],[153,-354,31,-346,91,-428],[162,-500,41,-568,82,-626]],Color("d6c8f636"),21)
    shape([[-119,37],[-116,-168],[-12,-257],[123,-194],[142,35]],wall,5,trim)
    for x in [-101,-57,24,91]:
        _brush([[x,21],[x-10,-19,x+21,-93,x,-172]],trim,11,3)
    shape([[65,-229],[66,-311],[116,-320],[108,-191]],wall,8,trim)
    shape([[-172,-159],[-96,-153,-51,-237,-18,-321],[28,-241,116,-202,191,-201],
        [118,-148,27,-150,-9,-235],[-44,-182,-64,-134,-172,-159]],tile,6,trim)
    _brush([[-159,-157],[-67,-165,-61,-236,-18,-317]],Color("d57e75"),7)
    for j in 3:
        _brush([[-9,-295+j*18],[29,-238+j*28,83,-200+j*14,175-j*18,-201+j*12]],trim,2)
    shape([[-51,25],[-61,-83,-43,-126,-16,-145],[15,-130,20,-105,21,26]],trim)
    shape([[-37,13],[-35,-47,-38,-104,-17,-123],[10,-97,1,-41,8,13]],gold)
    _window(Vector2(-86,-111),16,51,gold,trim)
    _window(Vector2(65,-132),21,73,gold,trim)
    draw_circle(Vector2(-10,-178),20,gold,true,-1,true)
    _ring(Vector2(-10,-178),21,trim,4)
    stroke([[-11,-196],[-11,-159]],trim,4)
    stroke([[-30,-177],[11,-177]],trim,4)
    # The narrow slits catch light from the candles on the ledge.
    for j: int in [0,1,4,5]:
        var x := -123.0+j*49
        var h := -27.0-absf(j-2)*10
        draw_line(Vector2(x,-9),Vector2(x,h),trim,6)
        ellipse(Vector2(x,h-6),Vector2(2.9,6),Color("fff3b0"))
        _aura(Vector2(x,h-7),33,gold,.68)
    stroke([[-151,-8],[126,-8]],trim,6)
    _aura(Vector2(-10,-179),108,gold,.44)
    _aura(Vector2(-15,-54),171,gold,.49)

func _toadstool(ink: Color, cap: Color, gills: Color) -> void:
    shape([[-66,30],[-26,-40,-5,-123,-48,-189],[3,-197],[43,-134,-4,-48,55,30]],ink)
    _brush([[-13,-181],[17,-120,-24,-83,11,-24]],cap,13)
    ellipse(Vector2(-16,-177),Vector2(116,34),gills,4,ink,-.125)
    for j in 17:
        var a := TAU*j/17.0
        var px := 108*cos(a)
        _brush([[-16,-177],[px*.4,-174,px,-179,px-16,-178+sin(a)*28-px*.12]],Color(ink,.65),3)
    _wash([[-139,-155],[-99,-256,-63,-271,-38,-271],[12,-275,75,-252,114,-190],
        [33,-217,-72,-202,-139,-155]],cap,ink,-284,-166)
    _brush([[-127,-182],[-75,-267,-32,-296,82,-225]],cap,6)
    for j in 11:
        var x := _r(-89,70)
        ellipse(Vector2(x,_r(-252,-224)+pow(absf(x+24)/12,1.47)),Vector2(_r(1,9),_r(1,4)),Color(gills,.57))
    _aura(Vector2(-16,-165),128,gills,.39,Vector2(1,.47))

func _trailing(h: float, ink: Color, accent: Color) -> void:
    var last := Vector2.ZERO
    for i in 16:
        var p := Vector2(17*sin(i*.55),h*i/15)
        draw_line(last,p,ink,3,true)
        if i%4!=0:
            var s := 1 if i%2 else -1
            _leaf(p+Vector2(9*s,10),Vector2(7,17),ink,-s*.7)
            draw_line(p,p+Vector2(13*s,16),accent,1,true)
        last=p
    ellipse(last+Vector2(0,10),Vector2(4,12),ink)

func _fern(leaf: Color, vein: Color) -> void:
    for j in range(6):
        var end := Vector2((j-2.5)*34,-_r(85,172))
        var bend := Vector2(end.x*.44,end.y*1.12)
        var p := Vector2.ZERO
        for k in 8:
            var at := Vector2.ZERO.bezier_interpolate(Vector2(0,-47),bend,end,(k+1)/8.0)
            draw_line(p,at,leaf,3,true)
            var a := (at-p).angle()
            for side:float in [-1,1]:
                var d := Vector2.from_angle(a+side*.7)
                _leaf(at+d*10,Vector2(16-k,4.3),leaf,a+side*.7)
            p=at
        _brush([[0,0],[0,-47,bend.x,bend.y,end.x,end.y]],vein,2)

func _bower(ink: Color, rim: Color) -> void:
    for s:float in [-1,1]:
        var x := 0 if s>0 else 1920
        _place(Vector2(x,0),1,s)
        shape([[-90,-26],[699,-26],[432,41,340,10,211,82],[14,205,54,419,-85,551]],ink)
        _brush([[-27,477],[94,229,-1,142,251,37]],ink,60)
        _brush([[-5,233],[142,61,414,65,530,149]],ink,34)
        _brush([[243,60],[345,77,443,49,613,94]],ink,22)
        _brush([[-45,449],[83,210,-13,144,211,77]],rim,7)
        for i in 102:
            var u := _r(8,621)
            var v := _r(33,174)-u*.14
            _leaf(Vector2(u,v),Vector2(_r(10,43),_r(6,15)),ink,_r(-1.3,1.3))
        for j in 9:
            var u := j*53+_r(20,81)
            _place(Vector2(x+s*u,-30),1,s)
            _trailing(_r(166,266)+maxf(0,175-u)*1.8,ink,rim)
    _place(Vector2.ZERO)

# Carol • the watch city. Slender belfries recede into banks of lavender
# vapour. The high rose points to the last intact refuge.
func _castle() -> void:
    var coal := Color("120f25")
    var gold := Color("ffda91")
    var plum := Color("352544")
    var far := Color("634464")
    var x := 732.0+113*(_room%5)
    if layer==0:
        _sky(Color("281d49"),Color("f69683"),Color("644269"),418)
        _aura(Vector2(x,347),902,Color("ffa77a"),.58,Vector2(1,.58))
        _dust(132,300,gold)
        var p := Vector2(x+(-312 if x>960 else 312),334)
        _aura(p,417,gold,.57)
        draw_circle(p,128,Color("ffe4a2"),true,-1,true)
        for i in [138,142,187]:
            _ring(p,i,Color("ffe5b04c"),1.3)
        for j in 16:
            _ribbon_cloud(Vector2(_r(-50,1960),_r(120,442)),_r(.66,1.65),Color("ffd49c63"))
        for j in 32:
            var at := Vector2(j*62.0,_r(267,506))
            _place(at,_r(.42,1.35))
            shape([[-61,706],[-48,117],[-21,148],[0,-30],[24,145],[47,118],[63,755]],Color("774a6e83"))
        _place(Vector2.ZERO)
        _haze(467,Color("ffb49e"))
        for j in range(5):
            var dx := -387.0+j*194
            _place(Vector2(x+dx,_r(126,185)+absf(dx)*.23),_r(.7,1.16))
            _belfry(far,Color("ab6c7e"),Color("f8c382"),false)
        _place(Vector2(x,46),1.19)
        _belfry(Color("473356"),Color("965f72"),gold,true)
        for side:float in [-1,1]:
            _place(Vector2(x,0),1,side)
            for j in 3:
                var xx := 60+j*148
                var y := 359+j*75
                shape([[xx,y],[xx+151,y+72],[xx+151,874],[xx+121,874],
                    [xx+116,y+143,xx+77,y+117,xx+40,y+89],[xx+16,y+109,xx+12,y+223,xx+12,866],[xx,866]],Color("493253"))
                stroke([[xx,y],[xx+151,y+72]],Color("e9a083"),3)
            for j in 3:
                _place(Vector2(x+side*(131+197*j),163+j*95+_r(-17,28)),.92-j*.08,side)
                _belfry(Color("402e51"),Color("855b76"),gold,j==0)
        _place(Vector2.ZERO)
        _aura(Vector2(931,624),1100,Color("f19b92"),.67,Vector2(1,.225))
        for i in 5:
            var x0 := x-508.0+i*39
            var y := 197.0+sin(i*.71)*29
            _brush([[x0-18,y-7],[x0-9,y-9,x0-5,y-2,x0,y],[x0+5,y-6,x0+7,y-8,x0+23,y-6]],Color("442743"),3)
        _town_row(30,597,.54,Color("583859"),Color("916380"))
        _haze(727,Color("f4a0ac"))
    elif layer==1:
        gradient(Vector2(-80,657),Vector2(2020,1020),Color(plum,0),plum)
        _town_row(20,743,1.0,plum,Color("654462"))
        for side:float in [-1,1]:
            var edge := 0 if side>0 else 1920
            _place(Vector2(edge+side*166,_r(169,305)),1.28,side)
            _belfry(Color("241d37"),Color("4e3453"),gold,false)
            _place(Vector2(edge+side*172,611),1.6,side)
            _cottage(Color("221934"),Color("593954"),gold)
            _place(Vector2(edge+side*284,476),1,side)
            stroke([[-94,140],[-84,99,-38,20,70,27],[133,27,99,83,86,64]],coal,7)
            stroke([[-107,24],[85,24]],coal,5)
            stroke([[20,25],[9,0,48,-8,54,24]],coal,4)
            _candle_lantern(Vector2(71,103),gold,coal)
        _place(Vector2.ZERO)
        gradient(Vector2(-80,698),Vector2(2020,900),Color(plum,0),Color("161327"))
        draw_rect(Rect2(-80,900,2100,200),Color("161327"))
        _dust(41,903,Color("ffb678"))
    else:
        _corners(coal,Color("783f56"))
        for side:float in [1,-1]:
            _place(Vector2(0 if side>0 else 1920,0),1,side)
            for j in 3:
                var xx := 59.0+j*95
                var h := 335-j*79
                shape([[xx,-15],[xx+82,-15],[xx+63,h-86],[xx+82,h-76],[xx+69,h-77],
                    [xx+62,h-38],[xx+52,h-53],[xx+45,h],[xx+21,h-35],[xx+13,h-17]],coal,3)
                _brush([[xx+8,0],[xx+7,77,xx+29,h-86,xx+35,h-36]],Color("743b5a"),5)
                _brush([[xx+76,-4],[xx+69,92,xx+59,h-107,xx+56,h-71]],Color("462544"),15)
                var tip := Vector2(xx+44,h-82)
                _ring(tip,12,Color("bd745e"),1.6)
                _spark(tip,25,Color("dc9567"))
            _place(Vector2.ZERO)

func _town_row(n: int, y: float, sc: float, wall: Color, roof: Color) -> void:
    for i in n:
        var x := -51.0+2040.0*i/(n-1)
        _place(Vector2(x,y-absf(946-x)*.14+_r(-64,71)),sc*_r(.7,1.28),1 if i%2 else -1)
        _cottage(wall,roof,Color("ffd195"))
    _place(Vector2.ZERO)

func _belfry(wall: Color, roof: Color, lamp: Color, high: bool) -> void:
    var ink := wall.darkened(.23)
    var rim := roof.lightened(.27)
    var h := 182 if high else 147
    draw_line(Vector2(0,-21),Vector2(0,38),ink,4,true)
    shape([[0,-16],[21,-23,46,-7,88,-7],[49,15,20,-9,0,2]],roof)
    shape([[-66,680],[-58,h+48],[-77,h+22],[-73,h],[72,h],[78,h+22],[57,h+53],[68,680]],wall,2,ink)
    shape([[-63,680],[-57,h+47],[-38,h+49],[-44,675]],ink)
    shape([[-83,h],[-47,h-28,-23,h-60,0,6],[23,h-62,57,h-22,85,h]],ink)
    shape([[0,6],[22,h-55,57,h-22,85,h],[29,h]],roof)
    _brush([[0,23],[11,h-63,38,h-16,64,h]],rim,3.5)
    for j in 3:
        var yy := h + 9 + 17*j
        draw_line(Vector2(-75+j*7,yy),Vector2(75-j*7,yy),ink,6)
        draw_line(Vector2(-75+j*7,yy+3),Vector2(75-j*7,yy+3),roof,2)
    for s:float in [-1,1]:
        shape([[s*45,h+25],[s*64,h-57],[s*77,h+9],[s*72,h+38]],ink,1,rim)
        _brush([[s*52,h+63],[s*46,h+154,s*56,h+171,s*54,h+427]],roof,5)
        _window(Vector2(s*39,h+172),6,65,lamp,ink)
    if high:
        var c := Vector2(0,h+100)
        draw_circle(c,46,ink,true,-1,true)
        _ring(c,41,roof,4)
        _ring(c,36,lamp)
        for j in 12:
            var a := j*TAU/12
            ellipse(c+Vector2.from_angle(a)*22,Vector2(13,4.4),lamp,1.7,ink,a)
        _spark(c,20,lamp)
        _aura(c,143,lamp,.5)
    else:
        for j in [-1,0,1]:
            _window(Vector2(j*23,h+72+absf(j)*12),8,58-absf(j)*12,lamp,ink)
    _window(Vector2(0,h+149),17,99,lamp,ink)
    draw_line(Vector2(-63,h+257),Vector2(63,h+257),ink,11)
    for j in [-1,0,1]:
        _window(Vector2(j*34,h+282),9,52,lamp if j%2 else ink,ink)

func _candle_lantern(p: Vector2, gold: Color, metal: Color) -> void:
    var x := p.x
    var y := p.y
    draw_line(p-Vector2(0,88),p,metal,4)
    shape([[x-30,y-22],[x,y-59],[x+30,y-22],[x+16,y+32],[x,y+53],[x-16,y+32]],metal)
    shape([[x-18,y-17],[x+18,y-17],[x+10,y+23],[x-10,y+23]],Color("cf6c46"))
    _aura(p,130,gold,.44)
    _aura(p,61,gold,.66)
    draw_line(p-Vector2(0,31),p+Vector2(0,27),metal,3)
    ellipse(p,Vector2(6,16),Color("fff6c6"))
    draw_circle(p+Vector2(0,56),6,metal)

# Ava • A broken brig heels over a shelf of fan coral. The shoals turn
# toward the remaining patch of daylight.
func _ocean() -> void:
    var deep := Color("060f25")
    var teal := Color("12425a")
    var blue := Color("4bfcf6")
    var foam := Color("adfffb")
    var x := 748.0+88*(_room%6)
    if layer==0:
        _sky(Color("2777a0"),Color("0c4269"),Color("06172e"),412)
        _aura(Vector2(x,9),881,blue,.79,Vector2(1,.65))
        _aura(Vector2(x,-40),644,foam,.81,Vector2(1,.251))
        for i in 33:
            var xx := x+_r(-568,600)
            var high := Vector2(xx,_r(-78,27))
            _shaft(high,high+Vector2((xx-x)*.77-174,_r(357,1005)),_r(19,117),Color(foam,_r(.021,.127)))
        for i in 177:
            var xx := _r(-46,1926)
            var y := pow(_r(0,1),2.2)*187
            var w := _r(20,167)
            var t := _r(-7,11)
            _brush([[xx,y],[xx+w*.3,y+t,xx+w*.77,y-t,xx+w,y]],
                Color(foam if i%4 else teal,(1-y/201)*_r(.12,.73)),_r(2,9))
        for j in 3:
            var shadow := Color("154365") if j==0 else Color("0e3450")
            for s:float in [-1,1]:
                for i in 4:
                    var u := -68+i*172+_r(-55,73)
                    var y := _r(269,433)+i*73+j*142
                    _place(Vector2(u if s==1 else 1920-u,y),_r(.8,1.5),s)
                    _reef(shadow,shadow.lightened(.063))
                _place(Vector2.ZERO)
            _haze(685+j*114,Color("2690a9"))
        for s:float in [-1,1]:
            var anchor := Vector2(503 if s==1 else 1402,305 if s==1 else 206)
            for j in 36:
                var point := anchor+Vector2(_r(-295,293),_r(-55,57))
                point.y += sin(point.x*.009)*49
                _place(point,_r(.28,1.21),s,_r(-.29,.22))
                shape([[-23,-11],[-9,-3],[-1,-11,18,-7,27,0],[16,7,4,11,-9,4],[-22,12],[-18,0]],Color("0a36527c"))
        _place(Vector2.ZERO)
        _aura(Vector2(x,481),719,blue,.29)
        _place(Vector2(x,713),1.07,1 if _room%2 else -1,-.155 if _room%2 else .155)
        _shipwreck()
        _place(Vector2.ZERO)
        _wash([[-84,723],[203,761,445,675,723,763],[1125,911,1468,633,2022,665],[2022,1090],[-84,1090]],
            Color("103850"),deep,690,897)
        _haze(765,teal)
        _dust(138,878,blue,true)
    elif layer==1:
        for s:float in [-1,1]:
            var edge := 0 if s>0 else 1920
            for j in 8:
                _place(Vector2(edge+s*(j*91+14),797+j*19),_r(.55,1.28),s)
                _reef(Color("0b283c"),Color("123f55"))
            for j in 7:
                _place(Vector2(edge+s*_r(8,548),853+j*14),_r(.6,1.06),s,_r(-.38,.34))
                _kelp(Color("125869"),Color("1a8d92"))
            for j in 6:
                _place(Vector2(edge+s*(j*105+16),_r(852,942)),_r(.7,1.56),s,_r(-.5,.43))
                var coral := Color("a05683") if j%2 else Color("335581")
                _coral(coral,coral.lightened(.42))
            for j in 8:
                _place(Vector2(edge+s*_r(33,649),1028),_r(.31,1.18),-s,_r(-.41,.32))
                _kelp(Color("0a2338"),Color("124964"))
            _place(Vector2(edge+s*_r(270,471),_r(321,497)),_r(.85,1.17),s)
            _bell(foam)
            _place(Vector2(edge+s*_r(462,594),_r(270,409)),_r(.31,.63),s)
            _bell(foam)
        _place(Vector2.ZERO)
        gradient(Vector2(-78,811),Vector2(2011,934),Color(deep,0),deep)
        draw_rect(Rect2(-78,934,2089,151),deep)
        for i in 8:
            var at := Vector2(_r(0,1920),_r(462,884))
            for j in 11:
                var p := at + Vector2(sin(j*.76)*26+_r(-14,15),-j*_r(16,36))
                var r := _r(1,9)
                _ring(p,r,Color("76f8ff63"))
                draw_circle(p+Vector2(-.39,-.46)*r,r*.25,Color(foam,.61))
        _dust(62,878,foam)
    else:
        for s:float in [-1,1]:
            var x0 := 0 if s>0 else 1920
            _place(Vector2(x0,0),1,s)
            shape([[-86,-50],[573,-50],[371,28],[277,19],[175,77],[151,129],[96,134],[86,229],
                [45,255],[21,349],[-73,382]],deep)
            for i in range(10):
                var u := _r(10,357)
                _place(Vector2(x0+s*u,-43),_r(.54,1.08 if u<95 else .70),s,PI-_r(-.13,.13))
                _kelp(deep,Color("0d263f"))
            _place(Vector2(x0+116*s,39),.93,s,2.3*s)
            _coral(deep,Color("0d263f"))

func _reef(rock: Color, rim: Color) -> void:
    shape([[-97,670],[-136,276],[-89,102],[-81,12],[-25,-28],[43,-17],[101,55],[86,102],[148,297],[122,693]],rock)
    shape([[-81,12],[-25,-28],[43,-17],[101,55],[33,33],[3,93],[-39,34]],rim)
    _brush([[78,43],[1,230,124,304,61,543]],rim,18)

func _shipwreck() -> void:
    var hull := Color("0c2942")
    var trim := Color("235272")
    var rope := Color("123751")
    var mint := Color("4c939b")
    for j in 2:
        var x := -209+j*273
        var h := -372-197*j
        stroke([[x,-4],[x,h]],hull,16)
        stroke([[x+8,-36],[x+8,h]],mint,2)
        stroke([[x-134,h+98],[x+143,h+98]],hull,9)
        stroke([[x-98,h+219],[x+106,h+219]],hull,7)
        stroke([[x-46,h+41],[x+43,h+41]],hull,15)
        shape([[x-44,h+42],[x+41,h+42],[x+29,h+68],[x-24,h+68]],rope)
        stroke([[x-37,h+37],[x-38,h+14],[x+38,h+14],[x+38,h+37]],hull,3)
        stroke([[x,h+18],[x-11,h+77,x-91,-123,x-232,-27]],rope,3)
        stroke([[x,h+65],[x+24,h+242,x+101,-93,x+227,-52]],rope,2)
        for w in range(9):
            var y := h+110+22*w
            stroke([[x-14-w*5,y],[x-89-w*6,y+24]],rope,2)
        stroke([[x-84,h+130],[x-162,h+394]],rope,2)
        shape([[x+5,h],[x+36,h-28,x+83,h+25,x+157,h-31],
            [x+122,h+4,x+94,h+11,x+33,h+8],[x+80,h+18],[x+6,h+21]],hull)
        _wash([[x-131,h+102],[x+135,h+102],[x+83,h+130,x+158,h+247,x+113,h+270],
            [x+98,h+204],[x+83,h+243],[x+66,h+157],[x+37,h+229],[x+24,h+215],
            [x+9,h+230,x-44,h+202,x-58,h+264],[x-65,h+223],[x-113,h+247],
            [x-46,h+182,x-84,h+130,x-131,h+102]],Color("143852e0"),Color("23607890"),h+113,h+277)
        for k in 4:
            var p := x-112+k*64
            _brush([[p,h+104],[p+33,h+151,p+49,h+184,p+18,h+211]],Color("3d839a8e"),3)
    stroke([[64,-531],[148,-290,261,-177,436,-152]],rope,3)
    stroke([[64,-488],[247,-224,256,-86,467,-184]],rope,2)
    stroke([[-208,-367],[-53,-320,32,-450,66,-550]],rope,3)
    stroke([[258,-16],[484,-199]],hull,9)
    shape([[-397,-39],[-338,-74],[-354,-115],[-174,-105],[-114,-41],
        [51,-31],[83,6],[89,-40],[164,-34],[143,-7],[225,-43],[212,-65],
        [392,-103],[371,17,301,139,108,144],[-215,122],[-349,83,-365,27,-397,-39]],hull)
    stroke([[-348,-108],[-193,-104],[-108,-35],[27,-33]],trim,5)
    for j in range(4):
        var y := j*22
        _brush([[-357+y,-28+y],[-242,47+y,83,91+y,370,-45+y]],trim,6)
    for j in 4:
        var p := Vector2(-325+38*j,-65)
        _window(p,9,31,Color("2c747f"),hull)
    for j in 9:
        var p := Vector2(-188+j*58,24+sin(j*.44)*19)
        draw_circle(p,14,Color("081a2c"))
        _ring(p,14,trim,3)
    for j in 8:
        stroke([[221+j*23,-51-j*6],[221+j*23,-97-j*6]],hull,4)
    stroke([[217,-97],[386,-139]],hull,6)
    _brush([[397,-107],[325,-53,136,-41,99,-37]],mint,5)
    _brush([[282,-115],[315,-188,415,-95,482,-229]],hull,18)
    _brush([[276,-76],[320,-27,417,-71,403,-161]],trim,7)

func _coral(tone: Color, tip: Color) -> void:
    for k in 6:
        var a := (k-2.5)*.433
        var root := Vector2.ZERO
        var d := Vector2.from_angle(a-PI*.5)
        var n := d.orthogonal()
        for j in 5:
            var p := root+d*_r(24,46)+n*_r(-17,17)
            var w := 11.0-j*1.6
            var limb := p+n*_r(-46,46)+d*_r(21,52)
            var c := tone.lerp(tip,j*.14)
            draw_line(root,p,c,w,true)
            draw_circle(p,w*.5,c)
            draw_line(p,limb,c,w*.52,true)
            draw_circle(limb,w*.4,tip)
            root=p

func _kelp(dark: Color, vein: Color) -> void:
    for j in 3:
        var k := j*39
        shape([[-12,0],[-112,-186+k,94,-213+k,-84,-413+k],[-7,-399+k,25,-311+k,18,-264+k],
            [4,-167+k,-50,-157+k,28,0]],dark)
        _brush([[8,0],[-117,-206+k,132,-222+k,-81,-411+k]],vein,5)
        _brush([[-5,-44],[-97,-178+k*.35,164,-207+k*.4,97,-365+k*.7]],dark,27)
        _brush([[-5,-44],[-97,-178+k*.35,164,-207+k*.4,97,-365+k*.7]],vein,3)

func _bell(light: Color) -> void:
    var hue := Color("7dfafe93")
    _aura(Vector2.ZERO,133,light,.26)
    for j in 9:
        var x := -44.0+j*11
        var dx := _r(12,41)
        var h := _r(74,196)
        _brush([[x,0],[x+dx,44,x-dx,h*.49,x,h*.68],[x+dx,h,x+dx,h,x-dx,h+36]],hue,_r(1,4))
    ellipse(Vector2.ZERO,Vector2(57,14),Color("48c6db43"),2,hue)
    _wash([[-57,0],[-55,-84,55,-84,57,0],[25,12,-37,21,-57,0]],hue,Color("6ce4fa33"),-61,11)
    _brush([[-57,1],[-52,-83,55,-83,57,0]],light,3)
    for j in 5:
        var x := (j-2)*22
        _brush([[0,-61],[x,-58,x-16,-17,x,7]],hue,2)
        ellipse(Vector2(x,7),Vector2(3,6),light)

# Diana • The lullaby swing is the fixed landmark across all four seasons.
# Spring blossom, cherry fruit, maple seeds and the first snow take turns.
func _spring() -> void:
    var season := _room%4
    var sky: Color = [Color("853f75"),Color("345c7b"),Color("632e67"),Color("2c3865")][season]
    var sun: Color = [Color("ffcbbe"),Color("ffe1af"),Color("ff9974"),Color("c3d8fb")][season]
    var bloom: Color = [Color("f7a2bf"),Color("64c1b0"),Color("e8755a"),Color("aecff3")][season]
    var blush: Color = [Color("ffd6cb"),Color("b4d880"),Color("ffc066"),Color("ece3ff")][season]
    var rose: Color = [Color("993f73"),Color("316b75"),Color("942b52"),Color("526495")][season]
    var plum: Color = [Color("5a2450"),Color("293f59"),Color("521b46"),Color("273965")][season]
    var ink := plum.darkened(.55)
    var candy := Color("f8b1b8") if season!=3 else Color("d2baf1")
    if layer==0:
        _sky(sky,sun,rose,459)
        _aura(Vector2(1093,388),815,sun,.65)
        draw_circle(Vector2(1076,403),171,blush,true,-1,true)
        _aura(Vector2(1081,413),328,Color("fff0c8"),.63)
        for i in 11:
            _ribbon_cloud(Vector2(_r(0,1920),_r(325,632)),_r(.67,1.67),Color(blush,.42))
        for j in 10:
            _place(Vector2(-88+212*j,863),_r(.46,.72),1 if j%2 else -1)
            _brush([[0,44],[96,-357,-103,-402,-22,-695]],Color(rose,.42),64,22)
            _brush([[-12,-443],[-37,-668,157,-512,211,-760]],Color(rose,.46),23)
            _crown(Vector2(0,-703),209,Color(rose,.25),Color(bloom,.72),16,season)
        _place(Vector2.ZERO)
        _haze(643,blush)
        _wash([[-80,594],[363,444,633,748,986,656],[1141,636,1498,471,2011,554],
            [2011,1081],[-80,1081]],Color(rose,.74),plum,554,863)
        for j in 26:
            _place(Vector2(-48+j*83,814),_r(.37,.88),1 if j%2 else -1)
            _crown(Vector2(0,-104),123,rose,bloom,15,season)
        _place(Vector2.ZERO)
        _aura(Vector2(1114,538),941,sun,.51,Vector2(1,.27))
        # A curving bough runs the full span of the swing ropes.
        _place(Vector2(608,804),1.06)
        _elder(plum,rose)
        _place(Vector2.ZERO)
        _brush([[603,436],[765,255,986,323,1163,265],[1306,219,1256,162,1461,121]],plum,71)
        _brush([[631,386],[821,231,996,336,1198,240],[1306,188,1312,145,1452,120]],rose,13)
        _brush([[950,287],[1109,201,917,77,1181,-80]],plum,31)
        _brush([[1106,273],[1218,289,1284,222,1424,265]],plum,28)
        _brush([[867,292],[989,175,813,101,852,-11]],plum,35)
        for s:float in [-1,1]:
            _place(Vector2(1076,608),1,s)
            stroke([[107,0],[116,-364]],plum,4)
            stroke([[101,0],[110,-364]],candy,2)
            for j in range(12):
                var point := Vector2(109+j*.71,-311+22*j)
                if j%4!=2:
                    ellipse(point,Vector2(6,7),blush,2,rose)
                else:
                    _flower(point,16,candy,blush)
            shape([[-1,2],[137,-4],[137,8],[-1,18]],plum)
            _brush([[0,1],[47,-1,82,4,143,-9]],candy,3)
        _place(Vector2.ZERO)
        # A ribbon left on the otherwise empty swing.
        _brush([[985,602],[1035,651,1061,614,1102,682],[1144,751,1183,653,1271,708]],candy,27)
        _brush([[997,612],[1016,689,1137,633,1093,753]],rose,16)
        _flower(Vector2(972,594),26,blush,Color("ffbd7c"))
        for j in range(14):
            var p := Vector2(233+j*98,_r(-11,125)+54*sin(j*.71))
            _crown(p,_r(146,221),rose,bloom,27,season)
        for j in range(7):
            _crown(Vector2(460+j*189,_r(125,190)),116,bloom,blush,17,season)
        _wash([[-68,687],[361,652,816,781,1121,761],[1422,749,1614,623,2021,712],
            [2021,1098],[-68,1098]],rose,plum,683,856)
        _haze(778,bloom)
    elif layer==1:
        for side:float in [-1,1]:
            var x := 0 if side>0 else 1920
            _place(Vector2(x+141*side,871),1,side)
            _elder(plum,rose)
            for j in 5:
                _place(Vector2(x+side*(68+104*j),943),_r(.61,1.26),side,_r(-.21,.11))
                _bonbon(plum,candy,rose,j%2)
            for j in 5:
                var pos := Vector2(x+side*(71+116*j),_r(841,907))
                _place(pos,_r(.65,1.15),side)
                _crown(Vector2.ZERO,109,plum,rose,13,season)
                _fern(plum,rose)
            _place(Vector2(x,0),1,side)
            for i in 19:
                var point := Vector2(_r(66,580),_r(755,888))
                _flower(point,_r(7,22),bloom,candy)
            for j in 4:
                _crown(Vector2(j*121,_r(78,239)),154,plum,rose,22,season)
        _place(Vector2.ZERO)
        gradient(Vector2(-88,757),Vector2(2020,907),Color(plum,0),plum)
        draw_rect(Rect2(-88,907,2108,182),plum)
        for i in 84:
            var p := Vector2(_r(-20,1940),_r(0,898))
            if season==3: draw_circle(p,_r(1,3),blush)
            else: ellipse(p,Vector2(_r(4,9),_r(1.4,3.6)),Color(blush,_r(.44,.94)),0,INK,_r(-1.4,1.4))
        _dust(49,836,sun,true)
    else:
        _bower(ink,rose.darkened(.28))
        for s:float in [-1,1]:
            _place(Vector2(0 if s>0 else 1920,0),1,s)
            for j in 16:
                var x := _r(30,497)
                _flower(Vector2(x,_r(12,113)-x*.09),_r(10,29),plum,rose)

func _crown(center: Vector2, radius: float, dark: Color, pigment: Color, n: int, season: int) -> void:
    var winter := season==3
    for i in n:
        var d := Vector2.from_angle(_r(0,TAU))
        var p := center+d*Vector2(1,.59)*radius*sqrt(_r(0,1))
        var w := _r(.15,.44)*radius
        if winter:
            p.y = center.y + (p.y-center.y)*.44
            _leaf(p,Vector2(w,w*.22),pigment)
            continue
        _leaf(p,Vector2(w,w*.67),dark)
        _leaf(p-Vector2(0,w*.16),Vector2(w*.94,w*.54),pigment)
        if i%3==1:
            if season==0:
                _flower(p+Vector2(-4,w*.49),w*.43,pigment.lightened(.29),Color("ffd477"))
            elif season==1:
                stroke([[p.x-7,p.y+30],[p.x,p.y],[p.x+12,p.y+24]],dark,2)
                draw_circle(p+Vector2(-7,30),7,Color("d63e70"))
                draw_circle(p+Vector2(12,24),7,Color("ee6582"))
            else:
                ellipse(p,Vector2(w*.44,w*.149),Color("ffcb71"),0,INK,.55)

func _flower(p: Vector2, r: float, hue: Color, heart: Color) -> void:
    var v := Vector2(r*.51,r*.37)
    for i in range(5):
        var a := i*TAU/5-1.57
        _leaf(p+Vector2.from_angle(a)*r*.54,v,hue,a)
    draw_circle(p,r*.28,heart,true,-1,true)

func _bonbon(dark: Color, pink: Color, berry: Color, cane: int) -> void:
    var col := Color("fff0cd")
    if cane:
        stroke([[0,0],[0,-249],[-2,-369,129,-371,116,-260]],dark,43)
        stroke([[0,0],[0,-249],[-2,-369,129,-371,116,-260]],pink,35)
        for j in 5:
            var y := -63-j*44
            stroke([[-16,y],[16,y-14]],berry,14)
        stroke([[-9,-248],[-11,-365,133,-374,123,-267]],col,4)
    else:
        stroke([[0,0],[0,-198]],dark,22)
        stroke([[0,0],[0,-198]],pink,13)
        var p := Vector2(0,-256)
        draw_circle(p,77,pink,true,-1,true)
        _ring(p,77,dark,5.0)
        for j in 8:
            var a := j*TAU/8
            var poly := PackedVector2Array([p])
            for i in 10:
                poly.append(p+Vector2.from_angle(a+i*.103)*i*8.1)
            for i in range(9,0,-1):
                poly.append(p+Vector2.from_angle(a+i*.103+.4)*i*8.1)
            draw_colored_polygon(poly,berry)
        _ring(p,70,col,2)
        _brush([[-52,-284],[-43,-304,-24,-313,-9,-313]],col,7)
    shape([[0,-173],[-69,-215,-90,-196,-75,-149],[-70,-123,-54,-130,0,-165]],berry,2,dark)
    shape([[0,-173],[69,-215,90,-196,75,-149],[70,-123,54,-130,0,-165]],berry,2,dark)
    ellipse(Vector2(0,-166),Vector2(17,20),pink,3,dark)

# Finale • The meridian. The evacuation arcade opens on an amphitheatre.
# Its vault doubles as a resonating shell, with five places in the choir.
func _dawn() -> void:
    var high := Color("663155")
    var amber := Color("fff0ac")
    var gold := Color("eca169")
    var red := Color("7b3449")
    var umber := Color("361e39")
    var ink := Color("120f22")
    if layer==0:
        _sky(high,Color("ffaf68"),Color("882657"),495)
        var p := Vector2(960,403)
        _aura(p,776,Color("ffcf87"),.84)
        for i in 48:
            var a := TAU*i/48
            var d := Vector2.from_angle(a)
            _shaft(p+d*144,p+d*_r(511,936),_r(17,54),Color("fff6b231"))
        _dust(159,670,amber)
        draw_circle(p,179,amber,true,-1,true)
        _aura(p,399,Color("fff4b6"),.85)
        for rr in [186,193,245,256]:
            _ring(p,rr,Color(amber,.87),2)
        for j in 14:
            var x := _r(0,873)
            if j%2: x = 1920-x
            _ribbon_cloud(Vector2(x,_r(272,602)),_r(.8,1.74),Color(amber,.45))
        for s:float in [-1,1]:
            _place(p,1,s)
            for i in range(6):
                var h := i*37.0
                var e := -299.0+96*i
                _wash([[96,57+h],[314,90+h,498,-48+h,629-i*22,e],
                    [533-i*25,102+h,297,147+h,122,78+h]],Color("fff1b1"),Color("df705c"),-89,368)
                _brush([[179,69+h],[367,96+h,455,44+h,624-i*22,e+18]],Color("fff7be"),4)
        _place(p)
        for j in range(33):
            var a := j*PI/32+PI
            var d := Vector2.from_angle(a)
            draw_line(d*194,d*(240 if j%2==0 else 218),Color("f4a361"),1.6)
            _spark(d*245,12,amber)
        _place(Vector2.ZERO)
        # The five coloured stones belong to the distant architecture.
        for j in 5:
            var a := -.81 + j*.405
            var c := p+Vector2(sin(a),-cos(a))*292
            var glass: Color = [Color("b084ef"),Color("9ae4f3"),Color("fffedd"),Color("5ce3df"),Color("ff93bc")][j]
            _place(c,1,1,a)
            shape([[-24,1],[0,-56],[24,1],[0,54]],red,3,amber)
            shape([[-12,0],[0,-33],[12,0],[0,25]],glass)
            _ring(Vector2.ZERO,33,amber,2)
            _spark(Vector2.ZERO,26,Color("ffffed"))
            _aura(Vector2.ZERO,96,glass,.55)
        _place(Vector2.ZERO)
        for j in 7:
            var u := 787+j*48
            var h := 409-54*sin(j*.61)
            _place(Vector2(u,h),_r(.37,.95),1,_r(-.35,.41))
            _brush([[-57,-16],[-32,-28,-9,-19,0,0],[18,-23,43,-19,53,-11]],Color("ac5354d6"),6)
        _place(Vector2.ZERO)
        _aura(Vector2(958,661),1078,Color("ffcd82"),.83,Vector2(1,.22))
        for j in range(7):
            var h := 527+j*26
            shape([[-80,h-144],[-44,h+120,1942,h+121,2002,h-144],[2012,1081],[-95,1081]],
                red.lerp(umber,j*.15))
            stroke([[-80,h-144],[-44,h+120,1942,h+121,2002,h-144]],gold,2)
            for k in 42:
                var x := k*48.0+_r(-23,26)
                var y := h+50-161*pow(absf(x-960)/998,2.64)
                var c := Vector2(x,y)
                draw_circle(c,_r(1.4,4.5),amber,true,-1,true)
                if k%4==0: _aura(c,37,amber,.67)
        _aura(Vector2(960,670),777,Color("ff9954"),.63,Vector2(1,.27))
        gradient(Vector2(0,703),Vector2(1920,968),Color(umber,0),umber)
    elif layer==1:
        for s:float in [-1,1]:
            _place(Vector2(960,0),1,s)
            for j in 3:
                var x := 473.0+139*j
                var y := 315+j*88
                var c := red.lerp(umber,j*.42)
                shape([[x-49,y],[x-48,y-241,191-j*42,28,0,-63],[0,-114],[x+55,-114],[x+60,y]],c)
                shape([[x-40,y],[x+46,y],[x+59,900],[x-57,900]],c)
                _brush([[x-41,y],[x-57,46,382,41,121,-59]],gold,7)
                _brush([[x-40,849],[x-34,y+146,x-27,y+34,x-34,y]],gold,4)
                for n in range(5):
                    var yy := y+n*14
                    var w := 68-4*n
                    draw_line(Vector2(x-w,yy),Vector2(x+w,yy),umber,15)
                    draw_line(Vector2(x-w,yy),Vector2(x+w,yy),gold,2)
                var point := Vector2(x,y-77)
                _ring(point,31,umber,7)
                _ring(point,26,gold,2)
                _spark(point,39,gold)
                shape([[x-27,y+103],[x,y+72],[x+25,y+103],[x,y+304]],umber,2,gold)
                _spark(Vector2(x,y+111),36,amber)
                _aura(Vector2(x,y+104),127,gold,.46)
                for k in 5:
                    var px := x-139-22*k
                    var py := 806+63*j+16*k
                    var h := _r(259,379)
                    shape([[px,py],[px,py-h],[px+18,py-h-20],[px+18,py]],c)
                    stroke([[px+3,py],[px+3,py-h]],gold,2)
            for j in 4:
                var x := 512.0+j*118
                var y := 174.0+j*27
                var point := Vector2(x-147,y)
                draw_line(point,Vector2(point.x,-5),umber,2)
                draw_circle(point,16,umber)
                draw_circle(point,11,amber)
                _aura(point,71,gold,.5)
                _shaft(point,Vector2(98-j*79,857),157,Color("ffebae4a"))
            shape([[133,1086],[300,794],[517,685],[1010,656],[1010,1086]],umber)
            for j in range(5):
                var h := 699+j*54
                _brush([[1046,h],[738,h-41,426,h+32,251-j*56,h+155]],red,38)
                _brush([[1046,h-14],[738,h-59,426,h+14,251-j*56,h+137]],gold,3)
        _place(Vector2.ZERO)
        gradient(Vector2(-80,730),Vector2(2010,926),Color(umber,0),umber)
        draw_rect(Rect2(-80,926,2090,168),umber)
        _dust(77,916,amber,true)
    else:
        for s:float in [-1,1]:
            _place(Vector2(0 if s>0 else 1920,0),1,s)
            shape([[-76,-41],[644,-41],[558,54,340,117,163,180],
                [141,208,116,239,87,236],[56,386,35,471,-78,508]],ink)
            for j in 5:
                var w := 594.0-89*j
                var h := 191.0-j*25
                _brush([[-24,302+j*62],[96,h-40,362-j*96,178-j*47,w,-15]],Color("542039"),26)
                _brush([[-9,284+j*62],[104,h-58,363-j*96,166-j*47,w,-18]],Color("9d4352"),5)
            for j in range(2):
                var x := 42+112*j
                var y := 301-100*j
                _brush([[-47,y-62],[2,y+38,75,y+21,x,y-31]],gold,6)
                draw_line(Vector2(x,y-32),Vector2(x,y+22),gold,3)
                _spark(Vector2(x,y+22),16,gold)
                shape([[x,y+34],[x-16,y+104],[x+16,y+104]],Color("762f47"),2,gold)
            stroke([[121,82],[303,248,541,72,588,-12]],ink,4)
            stroke([[122,83],[301,268,541,82,592,-12]],gold,1.4)
