extends RefCounted
## Session-only presentation settings. These never read or alter expedition state.
## Godot 4.5 bilinear 3D scaling supports Compatibility and keeps 2D at full size:
## https://docs.godotengine.org/en/4.5/tutorials/3d/resolution_scaling.html
## The directional atlas API is global, and its second argument is depth precision:
## https://docs.godotengine.org/en/4.5/classes/class_renderingserver.html#class-renderingserver-method-directional-shadow-atlas-set-size

const QUALITY := 0
const BALANCED := 1
const PERFORMANCE := 2
const MINIMUM := 3
const PRESETS := [
	{"id": "quality", "label": "Quality", "scale": 1.0, "msaa": Viewport.MSAA_4X, "shadow_size": 4096, "sun_shadows": true,
		"detail": "Full 3D resolution, smooth edges and detailed shadows."},
	{"id": "balanced", "label": "Balanced", "scale": 0.75, "msaa": Viewport.MSAA_2X, "shadow_size": 2048, "sun_shadows": true,
		"detail": "75% 3D resolution with lighter edge smoothing and softer shadows."},
	{"id": "performance", "label": "Performance", "scale": 0.5, "msaa": Viewport.MSAA_DISABLED, "shadow_size": 1024, "sun_shadows": true,
		"detail": "50% 3D resolution with rougher edges and softer shadows for slower devices."},
	{"id": "minimum", "label": "Minimum — sun shadows off", "scale": 0.25, "msaa": Viewport.MSAA_DISABLED, "shadow_size": 512, "sun_shadows": false,
		"detail": "25% 3D resolution, no antialiasing or sun shadows, for software renderers or very slow devices."}
]

static func valid(index: int) -> bool:
	return index >= 0 and index < PRESETS.size()

static func preset(index: int) -> Dictionary:
	return PRESETS[index].duplicate(true) if valid(index) else {}

static func apply(viewport: Viewport, index: int) -> bool:
	if not valid(index):
		return false
	var settings: Dictionary = PRESETS[index]
	viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	viewport.scaling_3d_scale = float(settings.scale)
	viewport.msaa_3d = int(settings.msaa) as Viewport.MSAA
	## Preserve full shadow depth precision and the configured atlas sizes.
	## The view applies sun_shadows; range, bias, cascades and casters remain.
	RenderingServer.directional_shadow_atlas_set_size(int(settings.shadow_size), false)
	return true
