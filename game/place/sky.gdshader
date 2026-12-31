shader_type sky;
render_mode disable_fog;
// Atum World's sky (lighting/sky.gdshader), as a camera with a white balance sees it: `balance` comes from place/rig.gd, which gives the sun, the haze and the
// moon the same. Reading POSITION would rebuild the light probe with each step of the eye, so nothing here does.
#include "air.gdshaderinc"
uniform vec3 anka_ground_radiance;

void sky() {
	vec3 view = EYEDIR;
	vec3 c = view.y < 0.0 ? anka_ground(view, anka_ground_radiance, 60.0) : anka_sky(view, AT_CUBEMAP_PASS);
	COLOR = (c + novino_air(view)) * balance;
}
