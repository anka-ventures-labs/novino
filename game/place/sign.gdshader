shader_type spatial;
render_mode cull_back;
// Signs of the made-up firms (brands.gd): panels, emblems and letters in one mesh. COLOR.rgb is the paint, COLOR.a how brightly it shines at night, a quarter for each step of one.
#include "res://addons/anka_world/lamplight.gdshaderinc"
uniform float strength = 0.0;
varying vec3 at;

void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.5;
	EMISSION = COLOR.rgb * (COLOR.a * 4.0 * strength + anka_lamplight(at, CAMERA_POSITION_WORLD));
}
