shader_type sky;
render_mode disable_fog;
// Atum World's sky (lighting/sky.gdshader), as a camera with a white balance sees it: `balance` comes from place/rig.gd, which gives the sun, the haze and the
// moon the same. Reading POSITION would rebuild the light probe with each step of the eye, so nothing here does.
#include "res://addons/anka_world/lighting/sky.gdshaderinc"
uniform vec3 anka_ground_radiance;
uniform vec3 balance = vec3(1.0);
// The dome of light over a city at night, warm and low over the horizon, brightest where Hanoi lies (west by north-west).
uniform vec3 city = vec3(0.0);
uniform vec2 city_way = vec2(-0.94, -0.34);
// Between sunset and night: the blue overhead. The west keeps a last band of rose under it.
uniform vec3 dusk = vec3(0.0);

void sky() {
	vec3 view = EYEDIR;
	vec3 c = view.y < 0.0 ? anka_ground(view, anka_ground_radiance, 60.0) : anka_sky(view, AT_CUBEMAP_PASS);
	float low = max(view.y, 0.0);
	float toward = 0.55 + 0.45 * dot(normalize(view.xz + 1e-5), city_way);
	c += city * (exp(-low * 5.5) * toward + 0.07) * step(0.0, view.y);
	if (dusk.b > 0.0 && view.y >= 0.0) {
		float west = 0.5 + 0.5 * dot(normalize(view.xz + 1e-5), normalize(anka_sun_dir.xz + 1e-5));
		vec3 band = vec3(1.05, 0.62, 0.55) * dusk.b * exp(-low * 9.0) * west * west;
		c += dusk * (0.75 + 0.75 * exp(-low * 2.5)) * (0.6 + 0.4 * west) + band;
	}
	COLOR = c * balance;
}
