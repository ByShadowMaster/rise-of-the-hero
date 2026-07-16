shader_type sky;
## Crossfade between two Kenney panoramic skyboxes (equirectangular).

uniform sampler2D panorama_a : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D panorama_b : source_color, filter_linear_mipmap, repeat_disable;
uniform float blend_factor : hint_range(0.0, 1.0, 0.001) = 0.0;
uniform vec3 tint_color : source_color = vec3(1.0, 1.0, 1.0);
uniform float energy = 1.0;

vec2 equirect_uv(vec3 dir) {
	dir = normalize(dir);
	float u = atan(dir.x, dir.z) / (TAU) + 0.5;
	float v = acos(clamp(dir.y, -1.0, 1.0)) / PI;
	return vec2(u, v);
}

void sky() {
	vec2 uv = equirect_uv(EYEDIR);
	vec3 a = texture(panorama_a, uv).rgb;
	vec3 b = texture(panorama_b, uv).rgb;
	COLOR = mix(a, b, clamp(blend_factor, 0.0, 1.0)) * tint_color * energy;
}
