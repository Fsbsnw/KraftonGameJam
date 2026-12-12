shader_type canvas_item;

void fragment() {
	vec4 pixel = texture(TEXTURE, UV);
	float light = max(pixel.r, max(pixel.g, pixel.b));
	pixel.a *= smoothstep(0.008, 0.12, light);
	COLOR = pixel;
}
