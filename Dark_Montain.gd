
extends CSGPolygon3D

func _ready():
	polygon = PackedVector2Array([
		Vector2(-25, 0),
		Vector2(-20, 3),
		Vector2(-15, 2),
		Vector2(-10, 7),
		Vector2(-5, 4),
		Vector2(0, 9),
		Vector2(6, 4),
		Vector2(12, 7),
		Vector2(18, 3),
		Vector2(25, 0),
		Vector2(25, -10),
		Vector2(-25, -10)
	])

	depth = 2.0

	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color("#030307")
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material = mat
