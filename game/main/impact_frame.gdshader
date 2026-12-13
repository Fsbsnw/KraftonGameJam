shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_nearest;
uniform int step_id = 0;
uniform float strength = 0.8;
uniform vec4 slash : source_color = vec4(1.0, 0.09, 0.04, 1.0);
uniform vec2 contact;
void fragment(){
	vec3 src = texture(scene, SCREEN_UV).rgb;
	// Suppress the grass texture so the silhouettes read in a single frame.
	float grass = step(src.r-0.11,src.g)*step(src.b+0.12,src.g);
	float mask = 1.0-grass;
	vec3 ink = vec3(step_id == 0 ? mask : 1.0-mask);
	vec2 p = (SCREEN_UV-contact)/SCREEN_PIXEL_SIZE;
	float seam = abs(p.y+p.x*0.19);
	if (step_id == 2) {
		ink = vec3(0.045,0.018,0.085) + slash.rgb*(1.0-smoothstep(1.5,8.0,seam));
	}
	COLOR = vec4(mix(src,ink,strength),1.0);
}
