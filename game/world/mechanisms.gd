extends "res://art/ink.gd"

# Additional surfaces have real collision entries. Only the fixed masonry is
# cached by Terrain, so a moving lift carries the hero without redrawing rocks.
const GOLD:=Color("fad690")
const SEA:=Color("9ef5fd")
const ROSE:=Color("ff9999")
const MOSS:=Color("8bbcba")
const VIOLET:=Color("dcaff7")
const LIFT:=["1-6","1-11","1-23","3-19","4-AP11","5-2","6-8"]
const FRAGILE:=["1-10","1-13","2-14","3-5","4-4","4-30","5-13","5-15","7-10"]
const VINES:=["2-17","2-20","3-17","3-AB12","3-26"]
const FALL:=["1-12","1-24","3-22","4-17","5-1","5-16","6-12"]
const MUCK:=["1-16","1-20","2-1","3-4","6-14","7-9"]
const JET:=["1-22","2-9","3-9","4-AP8","6-17","6-23","7-7"]
var g
var name_id:String
var kind:=""
var index:=-1
var at:=Vector2.ZERO
var clock:=0.0
var change:=0.0
var old_surface:Rect2
var on_top:=false
var elapsed:=0.0
var trap_x:=680.0
var wall_side:=0
var slow:=false
var signaled:=false
var alt:=false
var opened:=false
var conduit:=false

func configure(owner_game)->void:
    g=owner_game
    name_id=g.room.id
    alt=g.room.layout%2==1
    trap_x=1210 if alt else 703
    if name_id in LIFT:
        kind="lift"
        at=Vector2(570 if alt else 1350,808)
        if name_id=="1-6":at=Vector2(681,808)
    if name_id in FRAGILE:
        kind="fragile"
        at=Vector2(664 if alt else 1270,696)
    if name_id in VINES:
        kind="vines"
        at=Vector2(550 if alt else 1375,540)
        opened=g.has(name_id+":vines")
    if name_id in ["2-12","2-13","2-14"]:
        kind="blossom"
        at=Vector2(1380 if alt else 528,626)
        opened=g.has("light")
    if kind!="":
        index=g.platforms.size()
        old_surface=Rect2(at.x-123,at.y,246,23)
        g.platforms.append(old_surface)
        if kind in ["vines","blossom"] and not opened:
            g.platforms[index]=Rect2(-900,1300,10,1)
    if g.room.needs.get("up","")=="wall":
        wall_side=1 if g.doors.up.x>960 else -1
    conduit=g.room.bg=="ocean" and name_id not in ["6-1","6-3"]

func advance(dt:float)->void:
    clock+=dt
    slow=false
    var x:float=g.player.position.x
    var y:float=g.player.position.y
    if kind!="":
        var r:Rect2=g.platforms[index]
        on_top=g.player.grounded and absf(y-r.position.y)<2 and x>=r.position.x-15 and x<=r.end.x+15
        if kind=="lift":
            var dest:=808.0-255*(1-cos(clock*1.47))
            if on_top:g.player.position.y=dest
            r.position.y=dest
            at.y=dest
            g.platforms[index]=r
        elif kind=="fragile":
            if on_top or elapsed>0:elapsed+=dt
            if elapsed>.72 and elapsed<3.4 and r.position.x>0:
                g.platforms[index]=Rect2(-900,1300,10,1)
                g.fx(at,ROSE,12)
                g.audio.sfx("break")
            elif elapsed>=3.4:
                g.platforms[index]=old_surface
                elapsed=0
        elif not opened and ((kind=="vines" and g.recent_gate=="song" and g.gate_time>0) or (kind=="blossom" and g.has("light"))):
            opened=true
            g.p.mark(name_id+":vines")
            g.platforms[index]=old_surface
            g.fx(at,SEA,19)
            g.audio.sfx("soul")
    if name_id in MUCK:
        slow=absf(trap_x-x)<162 and y>=901 and g.player.dash_left<=0 and not g.player.cat
    var f:=fmod(clock,3.84)
    if name_id in JET and f>2.01 and f<2.88 and absf(trap_x-x)<79 and y>717 and not g._cleared():
        g.damage(1,Vector2(trap_x,906))
    if name_id in FALL and f>1.87 and f<2.45 and not g._cleared():
        var tip_y:=180+733*pow((f-1.87)/.58,2)
        if absf(trap_x-x)<54 and absf(tip_y-(y-60))<104:g.damage(1,Vector2(trap_x,tip_y))
        if f>2.418 and not signaled:
            signaled=true
            g.fx(Vector2(trap_x,906),ROSE,15)
            g.audio.sfx("wall")
    elif f<1:signaled=false
    if conduit and name_id in ["6-17","6-23","6-27"] and not g._cleared() and x>179 and x<1737 and g.player.dash_left<=0:
        g.player.position.x+=sin(clock*.74)*dt*111
    queue_redraw()

func _draw()->void:
    if kind=="lift":
        for d in [-1,1]:
            var x:float=at.x+d*96
            draw_line(Vector2(x,0),Vector2(x,at.y),Color("112232"),8)
            for i in int(at.y/29):
                ellipse(Vector2(x,at.y-i*29-16),Vector2(4,9),Color("263344"),1.75,Color("c6aa78"))
            draw_circle(Vector2(x,at.y),15,INK)
            draw_circle(Vector2(x,at.y),9,GOLD)
        draw_set_transform(at)
        shape([[-131,0],[131,0],[111,18],[33,25],[0,45],[-33,25],[-111,18]],Color("24394a"),4)
        stroke([[-129,0],[-107,11],[0,19],[107,11],[129,0]],GOLD,3)
        ellipse(Vector2(0,20),Vector2(11,17),GOLD,4)
        draw_set_transform(Vector2.ZERO)
    if kind=="fragile" and elapsed<.72:
        draw_set_transform(at+Vector2(sin(clock*67)*elapsed*7,0))
        for i in range(-3,3):
            var x:=i*41
            shape([[x,-1],[x+41,0],[x+35,29],[x+14,38+i*3],[x+3,26]],Color("58617e"),3)
            stroke([[x,2],[x+38,1]],ROSE if elapsed>.2 else SEA,4)
            stroke([[x+17,1],[x+24,9],[x+19,17],[x+22,25]],ROSE if elapsed>.2 else INK,2.5)
        draw_set_transform(Vector2.ZERO)
    if kind in ["blossom","vines"]:
        draw_set_transform(at)
        var c:=VIOLET if kind=="vines" else GOLD
        stroke([[83,366],[149,138,-85,142,0,8]],INK,13)
        stroke([[83,366],[149,138,-85,142,0,8]],Color(MOSS,.48),4)
        if opened:
            shape([[-124,0],[-51,-7,45,-7,124,0],[35,58,-26,58,-124,0]],Color("27404c"),3)
            for i in range(-3,4):
                ellipse(Vector2(i*32,8),Vector2(27,10),MOSS,2,INK,i*-.15)
            glow(Vector2.ZERO,134,c,.4,Vector2(1.8,.55))
            stroke([[-122,0],[119,0]],c,3)
        for i in 8:
            var angle:=TAU*i/8+clock*.24
            var size:=19.0 if opened else 9.0
            ellipse(Vector2(0,23)+Vector2.from_angle(angle)*size,Vector2(size,7),c if opened else Color("857693"),2,INK,angle)
        draw_circle(Vector2(0,23),10,Color.WHITE)
        draw_set_transform(Vector2.ZERO)
    if wall_side:
        var x:=1907 if wall_side==1 else 13
        for j in 22:
            var y:=877-j*26
            draw_line(Vector2(x,y),Vector2(x-wall_side*22,y-7),GOLD,4,true)
        glow(Vector2(x,601),321,GOLD,.3,Vector2(.23,1))
    var f:=fmod(clock,3.84)
    if name_id in MUCK:
        for i in 18:
            ellipse(Vector2(trap_x-152+i*18,905),Vector2(20,10+sin(clock*4+i)*4),Color("725689"))
        for i in 13:
            var t:=fposmod(clock*.53+i*.254,1)
            draw_circle(Vector2(trap_x-142+i*23,900-t*t*40),5*(1-t),Color(VIOLET,.7))
    if g._cleared():return
    if name_id in FALL:
        draw_set_transform(Vector2(trap_x,180+733*clampf(pow(maxf(0,f-1.87)/.58,2),0,1)))
        if f<2.45:
            shape([[0,0],[-46,-188],[2,-236],[36,-188]],Color("7c5363"),4)
            shape([[0,-4],[-20,-161],[3,-214]],ROSE)
        draw_set_transform(Vector2.ZERO)
        if f>1.04 and f<2.45:
            glow(Vector2(trap_x,898),103,ROSE,.85,Vector2(1.4,.44))
            for i in 17:
                var b:=fposmod(clock*1.23+i*.31,1.)
                draw_circle(Vector2(trap_x-43+5*i,174+714*b*b),3.3,Color(ROSE,.75))
    elif name_id in JET:
        ellipse(Vector2(trap_x,904),Vector2(78,10),Color("8d5363"),3)
        var power:=clampf((f-1.01)*1.4,0.,1.)*clampf((3.21-f)*3,0.,1.)
        var h:=188.0 if f>=2.01 and f<2.88 else 40.0
        for i in range(-3,4):
            var pos:=Vector2(trap_x+20*i,901)
            var height:=power*(h+sin(clock*7+i*11)*20)
            if height>1:
                draw_line(pos,pos-Vector2(0,height),Color("b74767"),15,true)
                draw_circle(pos-Vector2(0,height),9,ROSE)
        glow(Vector2(trap_x,872),154,ROSE,.5*power)
    if conduit:
        for i in 24:
            var u:=fposmod(390*i-clock*(35+i%9),906)
            var v:=fposmod(553*i+12*sin(clock*2+i),1920)
            draw_arc(Vector2(v,u),2+i%8,0,TAU,14,Color(SEA,.37),1.5,true)
        if name_id in ["6-17","6-23","6-27"]:
            for i in 19:
                var x:=fposmod(i*715-cos(clock*.74)*345,1980)
                var y:=459+sin(i*1.22)*314
                draw_line(Vector2(x,y),Vector2(x+88*sin(clock*.74),y),Color(SEA,.26),2,true)
