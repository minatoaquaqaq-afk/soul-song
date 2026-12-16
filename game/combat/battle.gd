extends Node2D

const Progress=preload("res://core/progress.gd")
const Player=preload("res://player/hero.gd")
const Foe=preload("res://combat/enemy.gd")
const Audio=preload("res://audio/music.gd")
var p := Progress.new()
var s:Dictionary=p.s
var player:=Player.new()
var audio:=Audio.new()
var world:=Node2D.new()
var room: Dictionary={}
var enemies: Array = []
var bullets:Array=[]
var sparks:Array=[]
var orbs:Array=[]
var forms_targets:Array=[]
var mode := "title"
var shake:=0.0
var hitstop:=0.0
var form_id:=""
var empowered:=false
var slash_bonus:=false
var ice_cd:=0.0
var ice_pos:=Vector2.ZERO
var t:=0.0
var wave:=0
var temporary:=0.0
var attack_idle:=0.0
var recent_gate:=""
var gate_time:=0.0
var danger_lock:=false
var boss
var toast_line:=""
var toast_left:=0.0
var last_charge:=""
var charge_time:=0.0
var pressure:=0
var pressure_left:=0.0
var counter_left:=0.0
var counter_x:=0.0
const COUNTER_WAIT:=.72
const COUNTER_RANGE:=178.0

func has(id:String)->bool: return p.has(id)
func gear(id:int)->bool: return p.gear(id)
func form()->String: return form_id
func form_color()->Color: return Progress.HUES[form_id]
func can_heal()->bool: return form_id.is_empty() and s.hp<s.max_hp and s.energy>=heal_price()
func heal_price()->float: return 24.0 if gear(13) else 30.0
func heal()->void:
    if not can_heal(): return
    s.hp=mini(s.max_hp,s.hp+(2 if gear(14) else 1))
    p.charge(-heal_price())
    audio.sfx("heal")
    fx(player.origin(),Color("97fcff"),18)
    ring(player.origin(),105,Color("94fff3"),.35)

func tip(msg:String,duration:=2.45)->void:
    toast_line=msg
    toast_left=duration

func fx(pos:Vector2,c:Color,n:int,mul:=1.0)->void:
    for i in n:
        var v:=Vector2.from_angle(randf()*TAU)*randf_range(48,345)*mul
        sparks.append([pos,v,c,randf_range(.15,.52),randf_range(2,6)])

func ring(pos:Vector2,r:float,c:Color,life:float)->void:
    orbs.append([pos,r,c,life,life])

func spawn(kind:String,x:float,y:=906.0,left:=55.0,right:=1865.0)->void:
    var foe:=Foe.new()
    world.add_child(foe)
    foe.setup(kind,Vector2(x,y),left,right)
    foe.fell.connect(_slain.bind(foe))
    foe.danger.connect(_touch)
    foe.shoot.connect(_hostile)
    foe.cue.connect(audio.sfx)
    foe.impact.connect(func(a:float):shake=maxf(a,shake))
    enemies.append(foe)
    if foe.is_boss or kind=="moto":
        boss=foe
        danger_lock=true
        audio.play_music("boss" if kind!="moto" else "battle")

func _hostile(at:Vector2,vel:Vector2,hue:Color)->void:
    bullets.append({"pos":at,"vel":vel,"hue":hue,"own":false,"hit":[],"life":6.0})

func _touch(at:Vector2,r:float,amt:int)->void:
    if at.distance_to(player.origin())<r+32: damage(amt,at)

func damage(amt:int,at:Vector2)->void:
    if mode!="play" or player.invul>0 or (player.dash_left>0 and gear(10)): return
    attack_idle=0
    var used:=mini(amt,s.shield)
    s.shield-=used
    s.hp=maxi(0,s.hp-amt+used)
    if gear(3): p.charge(15)
    hitstop=.083
    shake=maxf(shake,12)
    audio.sfx("hurt")
    fx(player.origin(),Color("ff947d"),22)
    player.knock(1 if at.x<=player.position.x else -1)
    if s.hp<=0:
        audio.sfx("death")
        player.art.knocked_out=true
        player.art.queue_redraw()
        s.deaths+=1
        mode="dead"
        deactivate(false)
        _knocked_out()

func _knocked_out()->void: pass
func _victory(_id:String)->void: pass
func _return_music()->void: pass

func _slain(e)->void:
    var id:String=e.kind
    if e in forms_targets: forms_targets.clear()
    if (form_id=="fire" and gear(21)) or (form_id=="ice" and gear(29)): p.charge(12)
    s.gold+=((20 if e==boss else 8)+(5 if gear(16) else 0))*(2 if gear(20) else 1)
    if gear(19): temporary=8.0
    fx(e.center(),Color("fbdc91"),21)
    enemies.erase(e)
    if e==boss:
        danger_lock=false
        boss=null
        counter_left=0
        bullets.clear()
        p.mark(id)
        p.refresh()
        s.hp=s.max_hp
        deactivate(false)
        _victory(id)
    elif enemies.is_empty() and danger_lock:
        if wave==1:
            wave=2
            spawn("mage",1550)
            spawn("rat",325)
            tip("封锁尚未解除　·　第二波")
        else:
            danger_lock=false
            p.mark("clear:"+room.id)
            if gear(18): s.shield=maxi(s.shield,1)
            s.gold+=40
            audio.sfx("confirm")
            tip("封锁解除　　+40 金币")
            _return_music()

func cycle_form()->void:
    if form_id!="": tip("先结束当前形态");return
    if s.forms.is_empty(): tip("还没有获得魂灵形态");return
    s.active=s.forms[(s.forms.find(s.active)+1)%s.forms.size()]
    audio.sfx("select")
    tip("预设　"+p.title(s.active))

func toggle_form()->void:
    if form_id!="":
        deactivate(true)
    elif s.active=="": tip("尚未获得魂灵形态")
    elif s.energy<s.max_mp: tip("能量充满后才能开启")
    else:
        form_id=s.active
        audio.sfx("spell")
        fx(player.origin(),form_color(),30)
        ring(player.origin(),175,form_color(),.4)
        ice_cd=0
        ice_pos=player.origin()-Vector2(0,132)
        if form_id=="ice":
            for e in enemies:
                if player.origin().distance_to(e.center())<178:
                    e.push=signf(e.position.x-player.position.x)*285
        tip(p.title(form_id)+"　·　再次按 R 结束")

func deactivate(explode:bool)->void:
    var old:=form_id
    form_id=""
    if explode and old=="chain":
        var amount:=3+forms_targets.size()*2
        audio.sfx("thunder")
        for e in forms_targets.duplicate():
            if is_instance_valid(e) and not e.dead:
                ring(e.center(),135,Progress.HUES.chain,.27)
                strike(e,amount,false)
    if explode and old=="ice" and gear(30): radial(ice_pos,283,6,Progress.HUES.ice)
    forms_targets.clear()
    empowered=false
    slash_bonus=false

func _earn(amount:float)->void:
    var old:float=s.energy
    p.charge(amount)
    if s.energy>old:
        last_charge="+%d"%roundi(s.energy-old)
        charge_time=.62

func strike(e,amount:int,recover:bool)->void:
    if e.dead: return
    var before:int=e.hp
    var org:Vector2=e.center()
    if e.hurt(amount,signf(e.position.x-player.position.x)):
        if e==boss and e.is_boss and e.kind!="car" and recover and counter_left<=0:
            pressure+=1
            pressure_left=1.12
            if pressure>=3:
                pressure=0
                counter_left=COUNTER_WAIT
                counter_x=player.position.x
                audio.sfx("warning")
                if not has("saw_counter"):
                    p.mark("saw_counter")
                    tip("脚下的红光正在合拢　·　跳起或迅速离开",2.6)
        attack_idle=0
        fx(org,Color("f6f4c8"),10)
        audio.sfx("hit")
        hitstop=.043
        shake=maxf(shake,4.0)
        if recover: _earn(10+(5 if gear(1) else 0)+(9 if gear(2) else 0))
        if form_id=="shadow" and gear(23) and amount>=before: p.charge(10)
        if player.aim==1 and not player.grounded:
            player.vel.y=-765
            player.used_dash=false

func radial(pos:Vector2,radius:float,n:int,c:Color)->void:
    ring(pos,radius,c,.31)
    for e in enemies.duplicate():
        if pos.distance_to(e.center())<radius+e.hit_radius: strike(e,n,false)
    for b in bullets.duplicate():
        if not b.own and pos.distance_to(b.pos)<radius: bullets.erase(b)

func swing()->void:
    audio.sfx("slash")
    if form_id in ["fire","shadow","arc"]:
        if s.energy<10: deactivate(false)
        else: p.charge(-10)
    slash_bonus=empowered
    empowered=false
    var pos:=player.origin()
    if form_id=="fire":
        bullets.append({"pos":pos,"vel":Vector2(1130*player.facing,0),"hue":form_color(),"own":true,"hit":[],"life":1.15})
    if form_id=="arc":
        var radius:=395 if slash_bonus else 260
        var targets:=enemies.duplicate()
        targets.sort_custom(func(a,b): return pos.distance_squared_to(a.center())<pos.distance_squared_to(b.center()))
        for e in targets:
            if pos.distance_to(e.center())<radius+e.hit_radius:
                strike(e,s.power+(4 if slash_bonus else 2),false)
                if gear(27): p.charge(4)
                if slash_bonus: radius+=55
        ring(pos,radius,Color.WHITE,.3)
        for b in bullets.duplicate():
            if not b.own and pos.distance_to(b.pos)<radius: bullets.erase(b)

func reach()->float:
    return 154.+(30 if gear(11) else 0)+(53 if gear(12) else 0)+(95 if form_id=="shadow" else 0)
func melee_hits()->void:
    var dir:=Vector2(player.facing,0) if player.aim==0 else Vector2(0,player.aim)
    var length:=reach()
    var pos:=player.origin()
    var n:int=s.power+(1 if temporary>0 else 0)+(1 if gear(17) and s.hp<=2 else 0)
    if form_id=="shadow": n+=4 if slash_bonus else 2
    if form_id not in ["arc","fire"]:
        for e in enemies.duplicate():
            if e.get_instance_id() in player.hit_ids: continue
            var a:Vector2=e.center()-pos
            if a.dot(dir)>-e.hit_radius*.65 and a.length()<length+e.hit_radius and absf(a.cross(dir))<98+e.hit_radius:
                player.hit_ids.append(e.get_instance_id())
                strike(e,n,form_id=="")
    for b in bullets.duplicate():
        if b.own: continue
        var d:Vector2=b.pos-pos
        if d.dot(dir)>0 and d.length()<length:
            bullets.erase(b)
            fx(b.pos,Color.WHITE,7)
            if form_id=="": _earn(10+(5 if gear(1) else 0)+(9 if gear(2) else 0)+(12 if gear(4) else 0))

func quake()->void:
    empowered=(form_id=="arc" and gear(28))
    audio.sfx("land")
    shake=11
    radial(player.origin(),224,3,Color("e2faff"))
    recent_gate="slam"
    gate_time=4

func _fight(dt:float)->void:
    if counter_left>0:
        counter_left-=dt
        if counter_left<=0 and boss:
            var mark:=Vector2(counter_x,888)
            fx(mark,Color("ff8770"),21)
            audio.sfx("break")
            shake=maxf(shake,5.)
            if player.position.y>792 and absf(player.position.x-counter_x)<COUNTER_RANGE:damage(1,mark)
            if mode=="dead":return
    pressure_left-=dt
    if pressure_left<=0:pressure=0
    charge_time-=dt
    temporary-=dt
    gate_time-=dt
    attack_idle+=dt
    if attack_idle>12 and gear(15) and s.hp<s.max_hp:
        s.hp+=1
        attack_idle=0
    if form_id!="":
        p.charge(-dt*5)
        if s.energy<=0: deactivate(true)
    if form_id=="chain":
        for e in enemies:
            if e not in forms_targets and player.origin().distance_to(e.center())<132+e.hit_radius:
                forms_targets.append(e)
                audio.sfx("spell")
                if gear(25): p.charge(6)
    if form_id=="ice":
        ice_cd-=dt
        ice_pos=ice_pos.lerp(player.origin()+Vector2(-82*player.facing,-121+sin(t*3)*12),1-exp(-dt*8))
        if ice_cd<0:
            var target=nearest(ice_pos,670)
            if target:
                ice_cd=.69
                for i in 10: fx(ice_pos.lerp(target.center(),i*.1),Progress.HUES.ice,2,.24)
                strike(target,3,false)
                audio.sfx("ice")
    for e in enemies.duplicate():
        e.tick(dt,player.position)
        if mode!="play": return
    if boss and boss.is_boss and boss.phase_index()==2: audio.play_music("boss2")
    for b in bullets.duplicate():
        b.pos+=b.vel*dt
        b.life-=dt
        if b.life<0 or b.pos.y>920 or b.pos.x<15 or b.pos.x>1905:
            bullets.erase(b)
            if b.own: fx(b.pos,b.hue,9)
            continue
        if b.own:
            for e in enemies.duplicate():
                if b.pos.distance_to(e.center())<e.hit_radius+33 and e not in b.hit:
                    b.hit.append(e)
                    strike(e,s.power+3,false)
                    if not gear(22):
                        bullets.erase(b)
                        ring(b.pos,80,b.hue,.18)
                        break
            for o in bullets.duplicate():
                if not o.own and o.pos.distance_to(b.pos)<48: bullets.erase(o)
        elif b.pos.distance_to(player.origin())<44:
            damage(1,b.pos)
            bullets.erase(b)

func nearest(pos:Vector2,max_dist:float):
    var best=null
    for e in enemies:
        var d:float=e.center().distance_to(pos)
        if d<max_dist:
            best=e
            max_dist=d
    return best
