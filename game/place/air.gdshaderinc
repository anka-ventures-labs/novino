// The sky as place/rig.gd photographs it, for sky.gdshader and for water that has no mirror. Atum World's own sky with a white balance, the light of the city
// and the blue hour. rig.bind() keeps the engine's numbers in step, rig.tell_air() ours.
#include "res://addons/anka_world/lighting/sky.gdshaderinc"
uniform vec3 balance = vec3(1.0);
// The dome of light over a city at night, warm and low over the horizon, brightest where Hanoi lies (west by north-west).
uniform vec3 city = vec3(0.0);
uniform vec2 city_way = vec2(-0.94, -0.34);
// Between sunset and night: the blue overhead. The west keeps a last band of rose under it.
uniform vec3 dusk = vec3(0.0);

// What comes on top of the engine's sky in the direction `view`, before the balance.
vec3 novino_air(vec3 view) {
	float low = max(view.y, 0.0);
	float toward = 0.55 + 0.45 * dot(normalize(view.xz + 1e-5), city_way);
	vec3 c = city * (exp(-low * 5.5) * toward + 0.07) * step(0.0, view.y);
	if (dusk.b > 0.0 && view.y >= 0.0) {
		float west = 0.5 + 0.5 * dot(normalize(view.xz + 1e-5), normalize(anka_sun_dir.xz + 1e-5));
		vec3 band = vec3(1.05, 0.62, 0.55) * dusk.b * exp(-low * 9.0) * west * west;
		c += dusk * (0.75 + 0.75 * exp(-low * 2.5)) * (0.6 + 0.4 * west) + band;
	}
	return c;
}
