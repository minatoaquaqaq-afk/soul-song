extends "res://art/ink.gd"

# The origin is the point between the boots. The scarf responds to speed
# and vertical motion separately, so it settles after a landing.
var clock := 0.0
var gait := 0.0
var speed := 0.0
var lift := 0.0
var floating := false
var cut := 0.0
var aim := 0
var flinch := 0.0
var land := 0.0
var has_blade := false
var reach_scale:=1.0
var cat := false
var casting := false
var form := Color.TRANSPARENT
var look := 1.0
var scarf_y := 0.0
var scarf_fly := 0.0
var knocked_out := false

const PINK := Color("d93741")
const RASPBERRY := Color("8e2434")
const HEM := Color("69778d")
const NIGHT := Color("293448")
const BONE := Color("fff7e4")
const SHADE := Color("c5d4d5")

func step(dt: float, vel: Vector2, floor_now: bool, facing: float) -> void:
    clock += dt
    if floating and floor_now:
        land=0.12
    floating = not floor_now
    speed = minf(absf(vel.x)/470.0,1.0)
    lift = clampf(vel.y/820.0,-1,1)
    look = facing
    gait += speed * dt * 17.6
    scarf_y = lerpf(scarf_y,-lift*31,1-exp(-dt*8))
    scarf_fly = lerpf(scarf_fly,speed,1-exp(-dt*6))
    land=maxf(land-dt,0)
    cut=maxf(cut-dt,0)
    flinch=maxf(flinch-dt,0)
    queue_redraw()

func _draw() -> void:
    var moving := 0.0 if floating else speed
    var bob := sin(clock*2.8)*1.6 if speed < 0.1 else -absf(sin(gait))*5.0*moving
    bob += land*68 + (13 if casting else 0) + (22 if knocked_out else 0)
    var lean := -0.24 if flinch>0 else speed*0.145 + (0.20 if cut>0 else 0.0)
    if knocked_out: lean=0.56
    var axis := Vector2(look,1)
    draw_set_transform(Vector2.ZERO,0,axis)
    if form.a > 0:
        glow(Vector2(0,-61),94,form,0.32)
        draw_arc(Vector2(0,-60),76,clock,clock+4.5,60,Color(form,0.65),2,true)
    if cat:
        _cat()
        return
    # Boots switch contact on each half of the stride.
    for i: float in [-1.0,1.0]:
        var phase := sin(gait)*i
        var foot := Vector2(i*10+moving*phase*22,-5-maxf(0,-cos(gait)*i)*moving*17)
        if floating:
            foot = Vector2(i*15+lift*4,-11+lift*7*i-absf(lift)*4)
        var hip := Vector2(i*8,-35+bob)
        var knee := (foot+hip)*0.5 + Vector2(3+speed*4,0)
        draw_polyline(PackedVector2Array([hip,knee,foot]),INK,10,true)
        ellipse(foot+Vector2(1,0),Vector2(8,5),INK,0,INK,phase*0.2)
        draw_line(foot+Vector2(-3,-3.4),foot+Vector2(3,-3.4),NIGHT,2,true)
    var throat := Vector2(lean*56.0,-55+bob)
    draw_set_transform(throat*axis,lean*look,axis)
    _scarf()
    # Short weathered bell-shaped coat with an asymmetric split hem.
    shape([[-11,-2],[9,-2],[14,8,13,21,25,35],[12,33],[9,39],[-2,35],[-12,40],[-15,33],[-28,36],[-16,21,-20,12,-11,-2]],NIGHT,3.3)
    shape([[2,3],[12,9,8,23,19,32],[7,29],[5,35],[-3,32],[3,23,-2,15,2,3]],Color("414e66"))
    stroke([[-24,32],[-16,29],[-12,35],[-1,31]],HEM,1.5)
    stroke([[11,9],[12,20,14,23,20,30]],HEM,1.3)
    var hand := Vector2(18,23)
    if cut>0:
        hand = Vector2(37,-3+aim*19)
    elif floating: hand = Vector2(21,10-lift*10)
    elif casting: hand = Vector2(10,9)
    elif moving>0: hand = Vector2(10-sin(gait)*16,18+sin(gait)*7)
    draw_line(Vector2(6,6),hand,INK,8,true)
    if has_blade:
        var blade_angle := -0.87 if cut <= 0 else (0.14+aim*1.22)
        if casting: blade_angle=-1.8
        draw_set_transform((throat+hand.rotated(lean))*axis,blade_angle*look,axis)
        shape([[-8,0],[7,-4],[32,-5],[39,-3],[33,0],[38,2],[7,4]],Color("8faaba"),2.4)
        stroke([[8,-2],[31,-3],[36,-2]],Color("f4f4df"),1.8)
        draw_line(Vector2(6,-6),Vector2(7,6),Color("c39263"),3,true)
        draw_set_transform(throat*axis,lean*look,axis)
    draw_circle(hand,5.0,INK,true,-1,true)
    ellipse(Vector2(-15,22),Vector2(5.0,6.6),NIGHT,1.9)
    ellipse(Vector2(-15,22),Vector2(3.7,4.4),NIGHT,1,Color("798ba0"))
    var head := throat + Vector2(0,-22).rotated(lean)
    var tilt := lean*0.56+sin(clock*2.8)*0.033+(0.26 if casting else -0.09)
    draw_set_transform(head*axis,tilt*look,axis)
    var sway := sin(clock*3.8)*0.067
    var gust := clampf(0.04+scarf_fly*0.32-scarf_y*.003,0.0,0.45)
    var flame := Color("fafdff")
    var ice := Color("b7def8")
    var tip:=Vector2(-41,-92).rotated(-gust+sway)
    glow(Vector2(-21,-36),89,Color("acdbff"),.35)
    glow(tip*.64,62,Color("96d7ff"),.28)
    # Several independent white flames surround the face. A pivot on the
    # crown lets the longest curl trail behind a running or falling spirit.
    draw_set_transform((head+Vector2(-1,-10).rotated(tilt))*axis,(tilt-gust+sway)*look,axis)
    shape([[-8,24],[-40,28,-44,8,-56,4],[-69,-1,-62,-22,-78,-20],[-69,-28,-56,-18,-58,-11],[-41,-16,-65,-37,-47,-47],[-39,-53,-34,-53,-30,-57],[-42,-56,-63,-56,-70,-76],[-77,-95,-56,-97,-69,-111],[-53,-109,-64,-86,-48,-88],[-53,-87,-55,-82,-48,-77],[-32,-61,-10,-93,10,-69],[2,-72,-4,-70,-7,-66],[23,-68,15,-48,11,-45],[28,-46,33,-28,28,-24],[34,-29,36,-36,33,-39],[46,-29,39,0,24,12]],flame)
    shape([[-27,-65],[-56,-55,-70,-70,-68,-84],[-62,-68,-52,-66,-27,-65]],ice)
    shape([[-55,-12],[-49,-12,-48,-6,-42,-7],[-51,-15,-47,-26,-39,-31],[-45,-13,-31,-17,-18,-3],[-32,-13,-51,4,-55,-12]],ice)
    shape([[-31,-48],[-21,-62,-4,-43,-5,-60],[0,-47,-14,-53,-17,-44],[-18,-47,-21,-48,-31,-48]],ice)
    for i in 3:
        var t:=fmod(.29+clock*.72+float(i)*.37,1.0)
        var pos:=Vector2(-58-i*13+cos(t*7+i)*8,-48-t*79)
        var d:=Vector2(-3,-7)*(sin(t*PI)*.80+.1)
        ellipse(pos,Vector2(d.length()*.34,d.length()),Color(flame,1-t*.95),0,INK,-.8)
    draw_set_transform(head*axis,tilt*look,axis)
    shape([[-13,16],[-34,16,-47,-1,-49,-26],[-42,-13,-35,-12,-38,-28],[-30,-22,-24,-30,-12,-30],[14,-30,33,-32,36,3],[30,19,7,22,-13,16]],flame)
    shape([[-20,15],[-41,-1,-39,-19,-17,-29],[3,-39,27,-26,31,-6],[36,11,20,22,4,25],[-6,23,-15,21,-20,15]],Color("080e19"),1.8,Color("111628"))
    # White locks overlapping the forehead, with the silhouette left open.
    shape([[-38,6],[-54,5,-63,-16,-54,-26],[-54,-13,-44,-10,-39,-11],[-46,-27,-30,-51,-4,-46],[17,-47,33,-36,37,-18],[38,-11,38,-7,33,-5],[34,-15,31,-20,23,-23],[27,-17,23,-12,20,-11],[23,-27,13,-35,5,-35],[6,-28,-1,-25,-6,-23],[-5,-29,-13,-32,-18,-31],[-30,-26,-29,-6,-20,-2],[-25,-2,-29,-3,-31,-7],[-31,3,-39,11,-48,12],[-43,10,-40,9,-38,6]],flame)
    shape([[-47,0],[-41,1,-34,-3,-35,-16],[-33,-5,-36,6,-43,8],[-40,5,-40,2,-47,0]],ice)
    shape([[-22,-37],[-14,-44,-3,-43,0,-31],[-4,-38,-12,-40,-22,-37]],ice)
    shape([[27,-28],[35,-26,37,-19,36,-13],[34,-20,31,-22,27,-28]],ice)
    var blink := fmod(clock,5.3)>5.16 or casting or knocked_out
    for q:Vector2 in [Vector2(1,-3),Vector2(22,-6)]:
        if blink or flinch>0:
            stroke([[q.x-5,q.y],[q.x-3,q.y+3,q.x+2,q.y+3,q.x+4,q.y-1]],BONE,2.5)
        else:
            glow(q,14,BONE,.25)
            ellipse(q,Vector2(4.9 if q.x<5 else 3.9,10 if q.x<5 else 8.8),BONE,0,INK,-.28)
    draw_set_transform(throat*axis,lean*look,axis)
    shape([[-22,-1],[-15,10,-7,23,4,31],[10,11,23,14,21,-3]],PINK,2.5)
    shape([[-21,1],[2,7,10,6,20,0],[17,7,0,12,-2,10],[-8,9]],RASPBERRY)
    shape([[-22,-6],[-14,-14,12,-11,20,-7],[26,-4,19,-1,22,4],[10,7,-4,3,-20,9],[-24,6,-19,4,-22,-6]],PINK,2.9)
    shape([[-18,-1],[2,-12,13,-7,16,-5],[5,-9,-6,0,-18,-1]],RASPBERRY)
    stroke([[-8,5],[1,-1,9,3,18,-2]],RASPBERRY,1.7)
    ellipse(Vector2(-20,2),Vector2(5.5,8.4),PINK,2.3,INK,-.4)
    if has_blade:glow(Vector2(-10,6),11,Color("bbffff"),.36)
    ellipse(Vector2(-10,6),Vector2(1.7,2.4),BONE if has_blade else Color("e5d8c1"))
    draw_set_transform(Vector2.ZERO,0)
    if cut>0: _cut_arc()

func _scarf() -> void:
    for index: int in [1,0]:
        var hem := PackedVector2Array()
        var edge := PackedVector2Array()
        var sheen := PackedVector2Array()
        var length: float = (97.0+scarf_fly*25.0)*(1.0-0.24*index)
        for i in range(19):
            var t := float(i)/18.0
            var w := sin(t*6.8 + clock*5.2+index*0.6)*lerpf(6,11,t)
            var drift := lerpf(6.0,-11.0,scarf_fly)+scarf_y+index*13.0
            var mid := Vector2(-14-length*t, w+t*drift-4)
            var thickness := (6.0+sin(t*PI)*4.0)*(1.0-0.24*index)
            hem.append(mid-Vector2(0,thickness))
            edge.insert(0,mid+Vector2(0,thickness))
            sheen.append(mid-Vector2(0,thickness*0.55))
        hem.append((hem[-2]+edge[1])*0.5)
        hem.append_array(edge)
        draw_colored_polygon(hem, PINK if index==0 else RASPBERRY)
        hem.append(hem[0])
        draw_polyline(hem,INK,2.7,true)
        if index==0: draw_polyline(sheen.slice(3,17),Color("fc6861"),1.5,true)

func _cut_arc() -> void:
    var t := clampf(1-cut/0.18,0,1)
    var rot := aim*1.36+lerpf(-0.3,0.34,t)
    draw_set_transform(Vector2(0,-58),rot*look,Vector2(look*reach_scale,1))
    var c := Color("eafffd")
    if form.a>0: c=form.lightened(0.55)
    c.a=1-t*t
    var extent := 146+19*t
    glow(Vector2(96,0),98,c,.18*c.a,Vector2(.76,1.19))
    stroke([[58,-83],[172,-44,130,57,47,75]],Color(c,c.a*.43),1.9)
    for j in 4:
        var y:=float(j*34-54)
        var x:=113-y*y*.006+sin(t*7+j)*6
        draw_line(Vector2(x,y),Vector2(x-27-t*21,y-2),Color(c,c.a*.6),2,true)
    shape([[28,-94],[extent,-93,extent+41,20,43,93],[extent+5,13,extent-15,-74,28,-94]],c)
    stroke([[57,-97],[extent+3,-82,extent+37,-5,114,63]],c,3.8)
    draw_set_transform(Vector2.ZERO,0)

func _cat() -> void:
    var wag := sin(clock*5)*9
    stroke([[-21,-19],[-45,-9,-51,-38,-39,-41+wag]],BONE,7)
    for i in [-1,1]:
        draw_line(Vector2(i*14,-19),Vector2(i*16+cos(gait)*9*i,-3),BONE,6,true)
    ellipse(Vector2(0,-19),Vector2(24,13),BONE,2.5)
    shape([[5,-29],[6,-50],[16,-42],[27,-43],[38,-52],[39,-32],[39,-14,10,-14,5,-29]],BONE,2.5)
    ellipse(Vector2(21,-33),Vector2(2,4),INK)
    ellipse(Vector2(34,-33),Vector2(2,4),INK)
    stroke([[3,-24],[14,-18],[26,-19]],PINK,5)
    draw_set_transform(Vector2.ZERO,0)
