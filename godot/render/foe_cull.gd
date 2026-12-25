## Whether a foe is worth an instance: its bounding sphere, or its shadow, is in view (#707).
## The MultiMesh of a type is culled as a whole, so the view leaves out the foes itself.
class_name FoeCull
extends RefCounted

## Where a shadow lands on the ground for each metre of height above it (world x and z): the
## Sun of `main.tscn`, pitched 36 degrees. A test reads the scene, so keep them in step.
const SHADOW_PER_HEIGHT := Vector2(1.376, 0.036)


## Whether a sphere of `reach` metres around `middle`, or swept from there to where the foe's
## `top` (its height over the ground) throws its shadow, touches the frustum. The planes of
## `Camera3D.get_frustum` point outwards; no planes means no camera to cull by. It errs
## towards drawing: a sweep past a corner of the frustum counts as in view.
static func touches(frustum: Array[Plane], middle: Vector3, top: float, reach: float) -> bool:
	var shadow := Vector3(
		middle.x + SHADOW_PER_HEIGHT.x * top, 0.0, middle.z + SHADOW_PER_HEIGHT.y * top
	)
	for plane in frustum:
		if plane.distance_to(middle) > reach and plane.distance_to(shadow) > reach:
			return false
	return true
