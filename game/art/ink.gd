extends Node2D

const INK := Color("0c1020")

# Paths are authored in local drawing coordinates. Cubics use six scalars,
# regular knots only two. Curves keep a constant thickness at small scales.
func curve(commands: Array, steps := 10) -> PackedVector2Array:
    var points := PackedVector2Array()
    for cmd in commands:
        if cmd.size() == 2:
            points.push_back(Vector2(cmd[0], cmd[1]))
        elif cmd.size() == 6:
            var start := points[-1]
            var a := Vector2(cmd[0], cmd[1])
            var b := Vector2(cmd[2], cmd[3])
            var end := Vector2(cmd[4], cmd[5])
            for i in range(1, steps+1):
                points.push_back(start.bezier_interpolate(a, b, end, float(i)/steps))
    return points

func shape(commands: Array, color: Color, border := 0.0, outline := INK) -> void:
    var points := curve(commands)
    draw_colored_polygon(points, color)
    if border > 0.0:
        points.push_back(points[0])
        draw_polyline(points, outline, border, true)

func stroke(commands: Array, color: Color, width := 1.5) -> void:
    draw_polyline(curve(commands), color, width, true)

func ellipse(p: Vector2, size: Vector2, color: Color, border := 0.0, outline := INK, angle := 0.0) -> void:
    var pts := PackedVector2Array()
    for i in range(32):
        pts.append(p+(Vector2.from_angle(TAU*i/32.0)*size).rotated(angle))
    draw_colored_polygon(pts,color)
    if border > 0:
        pts.push_back(pts[0])
        draw_polyline(pts,outline,border,true)

func gradient(a: Vector2, b: Vector2, c1: Color, c2: Color) -> void:
    draw_polygon(PackedVector2Array([a, Vector2(b.x,a.y), b, Vector2(a.x,b.y)]),PackedColorArray([c1,c1,c2,c2]))

func glow(at: Vector2, radius: float, hue: Color, intensity := 0.24, stretch:=Vector2.ONE) -> void:
    var verts := PackedVector2Array([at])
    var colors := PackedColorArray([Color(hue,intensity)])
    var indices := PackedInt32Array()
    var n := 32
    for ring in range(4):
        var r: float = [0.16,0.38,0.68,1.0][ring]
        var value: float = [0.74,0.37,0.095,0.0][ring]
        for i in range(n):
            verts.push_back(at+Vector2.from_angle(i*TAU/n)*r*radius*stretch)
            colors.push_back(Color(hue,intensity*value))
            var j := 1+ring*n+i
            var k := 1+ring*n+(i+1)%n
            if ring == 0:
                indices.append_array(PackedInt32Array([0,j,k]))
            else:
                indices.append_array(PackedInt32Array([j-n,j,k,j-n,k,k-n]))
    RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),indices,verts,colors)
