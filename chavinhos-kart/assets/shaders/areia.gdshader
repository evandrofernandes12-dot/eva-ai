shader_type canvas_item;
// Areia passando pela tela (Tempestade de Areia do Faraó-9). Duas leituras de uma imagem de ruído.
uniform sampler2D ruido : repeat_enable, filter_linear;
uniform float forca = 1.0;
void fragment() {
	float a = texture(ruido, UV * vec2(1.1, 2.2) + vec2(TIME * 0.9, TIME * 0.12)).r;
	float b = texture(ruido, UV * vec2(2.6, 6.0) + vec2(TIME * 1.9, -TIME * 0.2)).r;
	float borda = smoothstep(0.15, 0.75, length(UV - vec2(0.5, 0.55)));
	float v = smoothstep(0.35, 0.85, a * 0.65 + b * 0.35);
	COLOR = vec4(mix(vec3(0.80, 0.58, 0.30), vec3(0.98, 0.84, 0.56), b), clamp(0.30 + v * 0.42 + borda * 0.28, 0.0, 0.88) * forca);
}
