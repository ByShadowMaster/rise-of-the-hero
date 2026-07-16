shader_type canvas_item;
// Soft fantasy atmosphere for menu backgrounds — drifting mist and light shafts.

uniform vec4 top_color : source_color = vec4(0.04, 0.07, 0.09, 1.0);
uniform vec4 mid_color : source_color = vec4(0.07, 0.12, 0.11, 1.0);
uniform vec4 bottom_color : source_color = vec4(0.03, 0.04, 0.05, 1.0);
uniform vec4 accent_color : source_color = vec4(0.72, 0.58, 0.28, 1.0);
uniform float mist_strength : hint_range(0.0, 1.0) = 0.35;
uniform float shaft_strength : hint_range(0.0, 1.0) = 0.22;
uniform float time_scale : hint_range(0.0, 2.0) = 0.18;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(a, b, u.x) + (c - a) * u.y * (1.0 - u.x) + (d - b) * u.x * u.y;
}

void fragment() {
	vec2 uv = UV;
	float t = TIME * time_scale;
	vec3 base = mix(top_color.rgb, mid_color.rgb, smoothstep(0.0, 0.55, uv.y));
	base = mix(base, bottom_color.rgb, smoothstep(0.45, 1.0, uv.y));

	float mist = noise(uv * vec2(2.4, 1.2) + vec2(t * 0.35, t * 0.12));
	mist += 0.5 * noise(uv * vec2(5.0, 2.5) - vec2(t * 0.2, -t * 0.08));
	mist = mist * 0.5 + 0.25;
	base += vec3(0.08, 0.1, 0.09) * mist * mist_strength;

	float shaft = 0.0;
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		float x = 0.22 + fi * 0.28 + sin(t * 0.4 + fi) * 0.03;
		float d = abs(uv.x - x);
		float beam = smoothstep(0.12, 0.0, d) * (1.0 - uv.y);
		shaft += beam * (0.55 + 0.2 * sin(t + fi * 1.7));
	}
	base += accent_color.rgb * shaft * shaft_strength;

	float vignette = smoothstep(0.95, 0.25, length((uv - 0.5) * vec2(1.15, 1.0)));
	base *= mix(0.55, 1.0, vignette);

	float spark = step(0.992, hash(floor(uv * vec2(48.0, 28.0) + vec2(t * 0.5, 0.0))));
	base += accent_color.rgb * spark * 0.45;

	COLOR = vec4(base, 1.0);
}
