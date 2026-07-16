shader_type canvas_item;
// Soft screen blur for pause / modal overlays.

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float blur_size : hint_range(0.0, 8.0) = 2.8;
uniform float vignette : hint_range(0.0, 1.0) = 0.35;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 px = blur_size / vec2(textureSize(screen_texture, 0));
	vec4 color = vec4(0.0);
	color += texture(screen_texture, uv + vec2(-2.0, -1.0) * px) * 0.06;
	color += texture(screen_texture, uv + vec2(-1.0, -2.0) * px) * 0.06;
	color += texture(screen_texture, uv + vec2(1.0, -2.0) * px) * 0.06;
	color += texture(screen_texture, uv + vec2(2.0, -1.0) * px) * 0.06;
	color += texture(screen_texture, uv + vec2(-2.0, 1.0) * px) * 0.06;
	color += texture(screen_texture, uv + vec2(-1.0, 2.0) * px) * 0.06;
	color += texture(screen_texture, uv + vec2(1.0, 2.0) * px) * 0.06;
	color += texture(screen_texture, uv + vec2(2.0, 1.0) * px) * 0.06;
	color += texture(screen_texture, uv) * 0.52;
	float edge = smoothstep(0.2, 1.15, length((uv - 0.5) * vec2(1.2, 1.0)));
	color.rgb *= mix(1.0, 0.55, edge * vignette);
	COLOR = vec4(color.rgb, 1.0);
}
