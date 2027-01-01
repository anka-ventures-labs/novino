shader_type spatial;
render_mode ambient_light_disabled;
// A finish of the lobby: its light is baked (tools/lobby.py), its gloss mirrors the room (lobby.gdshaderinc), and the sun comes in as a real light with real shadows.
#include "res://addons/anka_world/roomlight/roomlight.gdshaderinc"
#include "lobby.gdshaderinc"
uniform vec3 tone = vec3(1.0);
uniform sampler2D picture : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float relieved = 0.0;
uniform float rough = 0.6;
uniform float metal = 0.0;
uniform float glow = 0.0;
uniform bool baked = false;
uniform sampler2D light_page : hint_default_black, filter_linear, repeat_disable;
uniform sampler2D tint_page : hint_default_white, filter_linear, repeat_disable;
uniform vec3 light_scale = vec3(1.0);
varying vec3 at;
varying vec3 out_way;

void vertex() {
	at = (hall * MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	out_way = mat3(hall) * (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec3 drawn = tone * texture(picture, UV).rgb;
	vec3 n = normalize(out_way);
	if (relieved > 0.0) {
		// Across the picture as it lies here, without tangents of its own.
		vec3 px = dFdx(at), py = dFdy(at);
		vec2 ux = dFdx(UV), uy = dFdy(UV);
		vec3 across = cross(py, n) * ux.x + cross(n, px) * uy.x, along = cross(py, n) * ux.y + cross(n, px) * uy.y;
		float most = inversesqrt(max(max(dot(across, across), dot(along, along)), 1e-20));
		vec3 bump = texture(relief, UV).xyz * 2.0 - 1.0;
		n = normalize(mat3(across * most, along * most, n) * vec3(bump.xy * relieved, 1.0));
	}
	RoomLight light = room_light(light_page, tint_page, UV2, light_scale);
	vec3 arriving = baked ? light.tone * (light.light.x * sky_light + light.light.y * lamp_light) + light.light.z * lamp_light : lamp_light * 0.5 + sky_light * 0.08;
	float open_ = baked ? light.near : 1.0;
	if (at.z < -9.0 && at.y > UPSTAIRS - 0.02) arriving += from_screen(at, n) * mix(0.5, 1.0, open_);
	vec3 eye = (hall * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	vec3 v = normalize(eye - at);
	float facing = clamp(dot(n, v), 0.0, 1.0);
	float edge = pow(1.0 - facing, 5.0) * (1.0 - rough) * (1.0 - rough);
	vec3 mirrored = seen(at + n * 0.002, reflect(-v, n), rough) * mix(0.35, 1.0, open_);
	vec3 share = mix(vec3(0.04), drawn, metal);
	share += (1.0 - share) * edge;
	ALBEDO = drawn * (1.0 - metal);
	ROUGHNESS = rough;
	METALLIC = 0.0;
	SPECULAR = 0.4;
	EMISSION = glow > 0.0 ? drawn * glow * lamp_light : drawn * (1.0 - metal) * arriving + mirrored * share;
	NORMAL = normalize((VIEW_MATRIX * vec4(transpose(mat3(hall)) * n, 0.0)).xyz);
}
