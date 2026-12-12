shader_type canvas_item;
render_mode unshaded;

uniform sampler2D battlefield : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec2 origin;
uniform float progress;

void fragment() {
	vec2 size = vec2(1152.0, 648.0);
	vec2 p = UV * size;
	vec2 tangent = normalize(vec2(203.0, -35.0));
	vec2 normal = vec2(-tangent.y, tangent.x);
	float d = dot(p - origin, normal);
	// A fast right-to-left cut, a drifting hold, then a snap shut.
	float sweep = smoothstep(0.0, 0.26, progress);
	float pass = smoothstep(-0.06, 0.06, sweep * 1.12 + UV.x - 1.06);
	float close = 1.0 - smoothstep(0.84, 1.0, progress);
	float open = smoothstep(0.14, 0.50, progress) * close * pass;
	float gap = (9.0 + 10.0 * progress) * open;
	vec2 shift = sign(d) * (normal * gap - tangent * (26.0 + 22.0 * progress) * open);
	// Overscan keeps both displaced panels inside the image and the bars fixed.
	vec2 src = (p - shift - size * 0.5) / (1.0 + 0.11 * open) + size * 0.5;
	vec3 scene = texture(battlefield, SCREEN_UV + (src - p) / size).rgb;
	float light = dot(scene, vec3(0.299, 0.587, 0.114));
	vec3 shadow = vec3(0.065, 0.012, 0.043) + light * light * vec3(0.73, 0.39, 0.40);
	vec3 col = mix(scene, shadow, 0.92 * open);
	float edge = abs(d) - gap;
	col = mix(col, vec3(0.025, 0.005, 0.022), 1.0 - smoothstep(-1.0, 0.0, edge));
	float flare = pass * (1.0 - smoothstep(0.10, 0.46, progress) + smoothstep(0.83, 1.0, progress));
	col += vec3(1.0, 0.15, 0.025) * exp(-abs(edge) * 0.085) * (open + flare);
	col += vec3(1.0, 0.79, 0.37) * (1.0 - smoothstep(0.8, 3.0, abs(edge))) * open;
	col += vec3(1.0, 0.96, 0.78) * (1.0 - smoothstep(2.0, 6.0, abs(d))) * flare;
	COLOR = vec4(col, step(84.0, p.y) * step(p.y, 564.0));
}
