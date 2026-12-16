extends "res://art/ink.gd"

var g
var rng:=RandomNumberGenerator.new()
const DARK:=Color("081421")
const LIGHT:=Color("cef4eb")
const GOLD:=Color("fee3a4")
const COLORS:=[Color("75938a"),Color("739d98"),Color("9890ac"),Color("a1879e"),Color("c2b7ab"),Color("dbf4ee"),Color("5797a4"),Color("de909c"),Color("a29186"),Color("918690")]

func _draw() -> void:
    rng.seed=g.room.id.hash()
    for platform:Rect2 in g.platforms.slice(0,g.permanent_count):
        if g.soul_barrier(platform): continue
        ledge(platform)
    for direction in g.doors:
        if direction=="down":
            var d:Vector2=g.doors[direction]
            draw_line(d+Vector2(-65,5),d+Vector2(65,5),Color("52848b"),6)
            for j in 6:
                draw_line(d+Vector2(-43,8+23*j),d+Vector2(43,8+23*j),Color("2a4251"),5)
        else:
            arch(g.doors[direction])
    for h in g.hazards:
        for k in range(8):
            var v:=Vector2(h.x-67+k*19,h.y)
            draw_set_transform(v,0)
            shape([[-10,2],[1,-42],[10,3]],Color("b46f78"),2.5)
            stroke([[-6,-4],[1,-37]],Color("ffe4c4"),2)
    draw_set_transform(Vector2.ZERO,0)

func arch(q:Vector2) -> void:
    draw_set_transform(q,0)
    shape([[-62,0],[-62,-106],[-62,-175,-29,-175,0,-212],[29,-175,62,-175,62,-106],[62,0]],Color("081123e3"),7,DARK)
    stroke([[-56,0],[-56,-103],[-56,-160,-23,-172,0,-201],[23,-172,56,-160,56,-103],[56,0]],Color("456073"),3)
    for s:int in [-1,1]:
        draw_line(Vector2(s*63,-142),Vector2(s*63,-4),DARK,14)
        draw_line(Vector2(s*60,-142),Vector2(s*60,-4),Color("538499"),2)
        for k in [0,1]:
            draw_rect(Rect2(s*64-15,-134+k*110,30,17),DARK)
        stroke([[s*56,-124],[s*105,-192,s*45,-183,s*58,-154]],DARK,5)
    draw_set_transform(Vector2.ZERO,0)

func ledge(r:Rect2)->void:
    var x:=r.position.x
    var y:=r.position.y
    var h:=r.size.y
    var w:=r.size.x
    var tint:Color=COLORS[g.room.region]
    draw_rect(r,DARK)
    var end:=x+w
    while x<end-2:
        var size:=minf(end-x,rng.randf_range(43,111))
        var d:=rng.randf_range(24,48)
        var rock:=Color("142636").lerp(tint,rng.randf_range(.06,.23))
        draw_set_transform(Vector2(x,y))
        if size>14:
            shape([[1,2],[size-5,1],[size-1,11],[size-4,d-3],[size*.37,d+3],[0,d-4]],rock,2.0)
            shape([[0,0],[size*.86,-2],[size,3],[size-9,8],[size*.44,7],[size*.28,12],[3,8]],tint.lerp(rock,.48))
            draw_line(Vector2(0,0),Vector2(size-2,0),tint.lightened(.2),2,true)
            draw_line(Vector2(8,15),Vector2(6,25),Color(tint,.23),2,true)
            if h<110:
                shape([[0,d-3],[size,d-4],[size*.78,h+5],[size*.43,h+rng.randf_range(8,38)],[size*.25,h]],DARK)
            if rng.randf()<.46:
                var l:=rng.randf_range(20,83)
                stroke([[8,2],[4,l*.42,18,l*.55,6,l]],tint.darkened(.53),3)
                for j in 5:
                    ellipse(Vector2(9+j%2*6,l*.18*j+8),Vector2(3,7),tint.darkened(.46),0,INK,1 if j%2 else -1)
            for k in rng.randi_range(1,6):
                var u:=rng.randf_range(3,size-4)
                ellipse(Vector2(u,-1),Vector2(rng.randf_range(3,8),rng.randf_range(1.3,4.3)),tint.darkened(.28))
            if rng.randf()<.18:
                blade_patch(Vector2(19,0),tint)
        x+=size
    draw_set_transform(Vector2.ZERO,0)
    if h>120:
        gradient(r.position+Vector2(0,25),r.end,Color(DARK,0),Color("060c17"))

func blade_patch(base:Vector2,c:Color)->void:
    for i in range(6):
        var w:=rng.randf_range(-22,22)
        var l:=rng.randf_range(12,37)
        shape([[base.x+2,0],[base.x+2+w*.22,-l*.48,base.x+1+w*.65,-l*.8,base.x+w,-l],[base.x-1+w*.65,-l*.8,base.x-2+w*.22,-l*.48,base.x-2,0]],c.darkened(.46))
    if rng.randf()<.48:
        stroke([[21,0],[10,-56,62,-82,54,-43]],DARK,3)
        shape([[46,-37],[48,-49,60,-49,62,-37],[65,-31],[59,-34],[53,-29],[50,-34],[43,-31]],Color("d3e9dc"),1.4)
