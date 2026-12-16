extends "res://art/ink.gd"
var g
const LIGHT:=Color("b5fbf9")
const GOLD:=Color("ffda91")

func _draw()->void:
    if g==null:return
    var t:float=g.t
    for i in 72:
        var x:=fposmod(i*341.75+sin(i*5.0+t*.29)*59+t*5,1950)-12
        var y:=fposmod(i*155.45-t*(7+i%5*3),973)
        var alpha:=0.3+0.27*sin(t*1.4+i*65)
        var c:Color=GOLD if i%3==0 else LIGHT
        var at:=Vector2(x,y)
        if i%6==0: glow(at,18,c,alpha*.50)
        draw_circle(at,1.0+i%4*.53,Color(c,alpha),true,-1,true)
    if g.mode=="title" or g.mode=="end":return
    if g.mechanisms.conduit:
        var pos:Vector2=g.player.origin()
        var area:=600. if g.has("light") else 360.
        var mask:=Color("04152c",.37 if g.has("light") else .52)
        var verts:=PackedVector2Array()
        var colors:=PackedColorArray()
        var triangles:=PackedInt32Array()
        for j in 48:
            var dir:=Vector2.from_angle(j*TAU/48.)
            var a:=3*j
            var b:=3*((j+1)%48)
            verts.append(pos+dir*area*.31)
            verts.append(pos+dir*area)
            verts.append(pos+dir*2400)
            colors.append(Color(mask,0))
            colors.append(mask)
            colors.append(mask)
            triangles.append_array(PackedInt32Array([a,a+1,b,a+1,b+1,b,a+1,a+2,b+1,a+2,b+2,b+1]))
        RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),triangles,verts,colors)
        glow(pos,area*.55,LIGHT,.13)
    for plat:Rect2 in g.platforms:
        if g.soul_barrier(plat):
            var q:=plat.position
            var w:=plat.size.x
            glow(q+Vector2(w/2,0),w*.95,LIGHT,.40,Vector2(1,.26))
            for i in range(2):
                var pts:=PackedVector2Array()
                for k in 41:
                    pts.append(q+Vector2(k*w/40.0,sin(k*.31+t*3+i*PI)*7))
                draw_polyline(pts,Color(LIGHT,.74),3,true)
            for i in range(1,6):
                var v:=q+Vector2(w*i/6.0,0)
                draw_polyline(PackedVector2Array([v+Vector2(-7,1),v+Vector2(0,-9),v+Vector2(7,1),v+Vector2(0,10),v+Vector2(-7,1)]),Color.WHITE,2,true)
    for dir in g.doors:
        var xy:Vector2=g.doors[dir]
        var lock:bool=g.locked(dir)
        var block:bool=g.danger_lock
        var hue:=Color("df6764") if block else (Color("ae8596") if lock else LIGHT)
        var a:Vector2={"left":Vector2.LEFT,"right":Vector2.RIGHT,"down":Vector2.DOWN,"up":Vector2.UP}[dir]
        var pt:=xy+Vector2(0,-81 if dir!="down" else -30)
        glow(pt,116,hue,.34 if lock else .62,Vector2(.78,1.22))
        if dir=="right" and g.room.id=="1-1" and not g.has("breach"):
            draw_rect(Rect2(xy.x-51,xy.y-136,102,136),Color("253246"))
            draw_set_transform(xy,0)
            stroke([[-14,-135],[16,-102],[-10,-83],[12,-54],[-16,-23]],Color("ffc889"),3)
            stroke([[-12,-82],[16,-74],[44,-102]],Color("f8bf8a"),2)
            draw_set_transform(Vector2.ZERO,0)
        elif lock or block:
            for i in [-1,1]:draw_line(pt+Vector2(i*13,-14),pt+Vector2(-i*13,14),hue,3,true)
        else:
            pt+=a*sin(t*3.2)*5
            for k in 2:
                var v:Vector2=pt-a*k*12
                draw_polyline(PackedVector2Array([v-a*12+a.orthogonal()*12,v,v-a*12-a.orthogonal()*12]),Color(hue,1-.5*k),3.5,true)
    for item in g.loot:
        var at:Vector2=item.pos-Vector2(0,47+sin(t*3.2+item.pos.x)*9)
        var c:=GOLD if item.id in ["ore","coin","hp"] else LIGHT
        if item.id.begins_with("c") and item.id.substr(1).is_valid_int():
            c=Color("8fd8ff") if int(item.id.substr(1)) in g.p.BLUE else Color("e9aeff")
        glow(at,107,c,.54)
        draw_set_transform(at,sin(t*1.77)*.07)
        if item.id=="blade":
            shape([[0,-68],[10,-40],[6,5],[19,7],[18,13],[5,12],[3,38],[-4,38],[-5,12],[-19,13],[-18,6],[-5,5],[-11,-31],[-3,-28]],Color("f6ffef"),2)
        else:
            shape([[0,-25],[11,-4],[9,8],[0,21],[-13,2]],c,2.0)
            shape([[0,-23],[10,-4],[-4,6]],Color.WHITE)
            draw_arc(Vector2.ZERO,31,t,t+4.4,33,c,1.6,true)
        draw_set_transform(Vector2.ZERO,0)
    if g.room.rest:
        draw_set_transform(g.lamp,0)
        var lit:bool=g.room.id in g.s.ways or g.has("lit")
        var hue:=GOLD if lit else Color("9bcbdc")
        var k:=117.0 if lit else 68.0
        glow(Vector2(0,-k),200 if lit else 109,hue,.54)
        shape([[-39,0],[-32,-12],[-12,-20],[-6,-57],[-31,-75],[32,-75],[7,-57],[12,-20],[32,-12],[40,0]],Color("112233"),3)
        stroke([[-31,-75],[0,-67],[32,-75]],hue,3)
        draw_set_transform(g.lamp-Vector2(0,74),sin(t*4)*.14,Vector2.ONE*(1.1 if lit else .68))
        shape([[0,1],[-39,-13,8,-42,1,-65],[18,-56,4,-25,19,-34],[23,-18,17,-3,0,1]],hue)
        ellipse(Vector2(0,-16),Vector2(6,15),Color.WHITE)
        draw_set_transform(Vector2.ZERO,0)
    if g.has("light") or g.has("blade"):
        glow(g.player.origin(),185 if g.has("light") else 104,LIGHT,.14)
    if g.counter_left>0:
        var pulse:float=clampf(1-g.counter_left/g.COUNTER_WAIT,0.,1.)
        var span:float=g.COUNTER_RANGE
        draw_set_transform(Vector2(g.counter_x,905))
        var red:=Color("ff9078")
        glow(Vector2(0,-20),169,red,.25+.37*pulse,Vector2(1.61,.59))
        gradient(Vector2(-span,-113),Vector2(span,0),Color(red,0),Color(red,.15+.4*pulse))
        draw_line(Vector2(-span,0),Vector2(span,0),red,4,true)
        for d in [-1.0,1.0]:
            var x:float=span*d*(1-pulse)
            draw_line(Vector2(x,0),Vector2(x,-104),Color("ffeece"),3,true)
            draw_line(Vector2(d*span,0),Vector2(d*span,-96),red,2,true)
        for n in range(-4,5):
            var x:float=n*40.
            draw_polyline(PackedVector2Array([Vector2(x-10,-6),Vector2(x,-14-16*pulse),Vector2(x+10,-6)]),Color("fff6dc"),3,true)
        draw_set_transform(Vector2.ZERO)
    if g.form_id=="chain":
        var v:Vector2=g.player.origin()
        draw_arc(v,132,0,TAU,56,Color("b9a6ff"),2.4,true)
        for e in g.forms_targets:
            if not is_instance_valid(e):continue
            var end:Vector2=e.center()
            var line:=PackedVector2Array()
            for i in 12:line.append(v.lerp(end,i/11.0)+Vector2(0,sin(i*52+t*73)*11))
            draw_polyline(line,Color("b6a6ff"),3+mini(3,g.forms_targets.size()),true)
            v=end
    elif g.form_id=="ice":
        glow(g.ice_pos,63,LIGHT,.42)
        for j in 6: draw_line(g.ice_pos,g.ice_pos+Vector2.from_angle(j*TAU/6+t)*27,LIGHT,3.0,true)
        draw_circle(g.ice_pos,9,Color.WHITE)
        draw_set_transform(g.ice_pos)
        for direction in [-1,1]:
            draw_set_transform(g.ice_pos,0,Vector2(direction,1))
            var wing:=sin(t*11)*8
            shape([[6,-1],[15,-22,24,-23,45,-27+wing],[41,-12+wing,33,-5,18,0],[32,-5,35,3,40,3],[32,11,17,11,6,5]],Color("d9ffffd9"),1.5,Color("5894b0"))
        draw_set_transform(Vector2.ZERO)
    for b in g.bullets:
        draw_line(b.pos,b.pos-b.vel*.061,Color(b.hue,.55),7,true)
        glow(b.pos,55,b.hue,.8)
        draw_circle(b.pos,16 if b.own else 14,b.hue,true,-1,true)
        draw_circle(b.pos,6,Color("fff9d8"),true,-1,true)
    for sp in g.sparks:
        draw_line(sp[0],sp[0]-sp[1]*.035,Color(sp[2],minf(1,sp[3]*4)),sp[4],true)
    for a in g.orbs:
        var z:float=a[3]/a[4]
        draw_arc(a[0],a[1]*(1-z*z),0,TAU,70,Color(a[2],z),7*z+1,true)
