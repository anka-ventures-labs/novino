shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Horizon haze band bridging the outer edge of the far country to eye level.
#define ANKA_SKY_NO_CLOUDS
#include "res://addons/anka_world/lighting/sky.gdshaderinc"

void fragment() {
	ALBEDO = vec3(0.0);
	FOG = vec4(anka_haze((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz), 1.0);
}
