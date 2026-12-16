extends Node2D

const Look = preload("res://player/hero_art.gd")
const FLOOR := 906.0
const GRAVITY := 2390.0
var art := Look.new()
var facing := 1.0
var vel := Vector2.ZERO
var grounded := true
var cat := false
var coyote := 0.085
var queued := 0.0
var dash_left := 0.0
var dash_cd := 0.0
var smacking := false
var attack_cd := 0.0
var invul := 0.0
var stagger := 0.0
var extra := false
var used_dash := false
var walk_timer := 0.0
var heal_timer := 0.0
var stepping := 0.0
var aim := 0
var slashed := false
var trail: Array = []
var hit_ids := []
var anim := 0.0
var diving := false

func _ready() -> void:
    add_child(art)

func origin() -> Vector2:
    return position-Vector2(0,25 if cat else 58)

func reset(p: Vector2) -> void:
    position=p
    vel=Vector2.ZERO
    grounded=true
    coyote=0.09
    dash_left=0
    dash_cd=0
    stagger=0
    attack_cd=0
    stepping=0
    smacking=false
    used_dash=false
    art.knocked_out=false
    cat=false
    art.cat=false
    art.cut=0
    extra=false
    heal_timer=0
    queued=0
    trail.clear()
    invul=0.35

func knock(sign_x: float) -> void:
    vel=Vector2(sign_x*385,-400)
    stagger=.20
    dash_left=0
    smacking=false
    art.flinch=.19
    art.cut=0
    heal_timer=0
    invul=1.18
    grounded=false
    coyote=0
    queued=0

func tick(dt:float, g, pad:Dictionary) -> void:
    anim+=dt
    invul=maxf(0,invul-dt)
    stagger=maxf(0,stagger-dt)
    attack_cd=maxf(0,attack_cd-dt)
    dash_left=maxf(0,dash_left-dt)
    dash_cd=maxf(0,dash_cd-dt)
    stepping=maxf(0,stepping-dt)
    coyote=0.085 if grounded else maxf(0,coyote-dt)
    queued=maxf(0,queued-dt)
    var axis:float=pad.x
    diving=g.room.bg=="ocean" and g.has("dive") and g.room.id!="6-1"
    if stagger<=0:
        if absf(axis)>0.18 and dash_left<=0: facing=signf(axis)
        if pad.cat and g.has("cat"):
            cat=not cat
            g.fx(origin(),Color("d1f7ff"),14)
            g.audio.sfx("soul")
        if pad.jump and pad.down and grounded and position.y<FLOOR-2:
            grounded=false
            position.y+=5
            vel.y=157
            coyote=0
            queued=0
        elif pad.jump:queued=.11
        var at_wall:bool=g.has("wall") and ((position.x<72 and axis<0) or (position.x>1848 and axis>0))
        if queued>0 and dash_left<=0 and not smacking:
            if coyote>0 or at_wall or (g.has("double") and not extra) or diving:
                if coyote<=0 and not at_wall: extra=true
                if at_wall and not grounded:
                    vel.x=-axis*558
                    facing=-signf(axis)
                vel.y=-696 if diving else -1130
                queued=0
                coyote=0
                grounded=false
                g.fx(position,Color("caf6ff"),7,0.7)
                g.audio.sfx("jump")
        if not pad.jump_hold and vel.y < -650 and not diving:
            vel.y=-650
        if pad.dash and dash_cd<=0 and (g.has("dash") or (diving and g.has("swim"))) and (not used_dash or diving):
            dash_left=.15
            dash_cd=.48
            used_dash=true
            g.audio.sfx("dash")
            if g.form()=="shadow" and g.gear(24):
                g.empowered=true
                invul=maxf(invul,0.2)
        if pad.moon and g.has("moonstep") and dash_cd<=0:
            vel.y=-905
            vel.x=facing*1090
            grounded=false
            stepping=.23
            dash_cd=.46
            g.audio.sfx("soul")
            if g.form()=="chain" and g.gear(26): invul=maxf(invul,.3)
        if pad.slam and g.has("slam") and not grounded:
            smacking=true
            if g.form()=="arc" and g.gear(28):
                invul=maxf(invul,.34)
                g.empowered=true
        if smacking:
            vel=Vector2(0,1740)
        elif dash_left>0:
            vel=Vector2(facing*1395,0)
        else:
            var max_speed:=491.0 if not cat else 619.0
            if g.gear(9): max_speed*=1.18
            if g.form() in ["arc","chain"]: max_speed*=1.16
            if diving: max_speed*=.83
            if g.mechanisms.slow:max_speed*=.43
            if stepping<=0:
                vel.x=move_toward(vel.x,axis*max_speed,(5380 if grounded else 3290)*dt)
            if at_wall and not grounded and (vel.y>0 or (pad.up and vel.y> -312)): vel.y=-312 if pad.up else minf(175,vel.y)
        if pad.attack and attack_cd<=0 and not smacking and g.has("blade"):
            cat=false
            attack_cd=.29/(1.0+(.15 if g.gear(7) else 0.0)+(.27 if g.gear(8) else 0.0))
            aim=-1 if pad.up else (1 if pad.down and not grounded else 0)
            art.reach_scale=g.reach()/154.0
            art.aim=aim
            art.cut=.18
            hit_ids.clear()
            slashed=true
            g.swing()
        if pad.heal and grounded and absf(axis)<.05 and attack_cd<=0 and g.can_heal():
            heal_timer+=dt
            if heal_timer>=.74:
                heal_timer=0
                g.heal()
        else: heal_timer=0
    art.casting=heal_timer>0.0
    if stagger>0: queued=0
    if dash_left<=0 and not smacking:
        var fall := GRAVITY
        if diving: fall*=.34
        if g.form()=="arc": fall*=.7
        vel.y=minf(1490 if not diving else 580,vel.y+fall*dt)
    var prev := position
    position+=vel*dt
    position.x=clampf(position.x,46,1874)
    position.y=maxf(126,position.y)
    var was:=grounded
    grounded=false
    for plat:Rect2 in g.platforms:
        if position.x<plat.position.x-17 or position.x>plat.end.x+17: continue
        var surface:=plat.position.y
        if g.soul_barrier(plat) and prev.y-111>=surface-10 and position.y-111<surface and vel.y<0:
            if g.has("soul"):
                g.break_seal(plat)
            else:
                vel.y=285
                position.y=surface+112
                g.bump_seal()
        if prev.y<=surface+1.5 and position.y>=surface and vel.y>=0:
            position.y=surface
            vel.y=0
            grounded=true
            extra=false
            used_dash=false
            if smacking:
                smacking=false
                g.quake()
            if not was:
                g.audio.sfx("land")
                g.fx(position,Color("acc5ca"),5,.55)
            break
    if position.y>1100: g.pit()
    if grounded and absf(vel.x)>110:
        walk_timer-=dt
        if walk_timer<=0:
            walk_timer=.185
            g.audio.sfx("step")
    if art.cut>0 and stagger<=0: g.melee_hits()
    art.cat=cat
    art.has_blade=g.has("blade")
    art.form=g.form_color()
    art.modulate=Color(1,1,1,.46 if invul>.05 and sin(anim*38)<0 else 1.)
    art.step(dt,vel,grounded,facing)
    if dash_left>0 or stepping>0:
        trail.append([origin(),0.2])
    for v in trail: v[1]-=dt
    while not trail.is_empty() and trail[0][1]<0: trail.pop_front()
    queue_redraw()

func _draw() -> void:
    for pair in trail:
        var u:Vector2=pair[0]-position
        var tint:=Color(.6,.90,1,pair[1]*.81)
        draw_circle(u+Vector2(0,-23),27.0,tint,true,-1,true)
        var stream:=u-Vector2(facing*48,-7)
        draw_line(u,stream,Color("f58186",pair[1]*.86),9,true)
        draw_line(u+Vector2(0,28),stream+Vector2(0,26),tint,3,true)
        draw_line(u-Vector2(0,61),stream-Vector2(0,74),tint,2.4,true)
    if heal_timer>0:
        draw_arc(Vector2(0,-53),81,-PI/2,TAU*heal_timer/.74-PI/2,60,Color("c3fff7"),4,true)
