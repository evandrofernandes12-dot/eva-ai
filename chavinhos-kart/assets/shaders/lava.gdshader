shader_type spatial;
render_mode unshaded, shadows_disabled;
// Lava: crosta escura com rachaduras brilhantes que se movem devagar.
varying vec3 mundo;

float sorte(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float ruido(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(sorte(i), sorte(i + vec2(1, 0)), f.x), mix(sorte(i + vec2(0, 1)), sorte(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = mundo.xz * 0.055;
	float a = ruido(p + vec2(TIME * 0.05, 0.0)) + ruido(p * 2.3 - vec2(0.0, TIME * 0.08)) * 0.5;
	float r = abs(ruido(p * 1.4 + a * 1.2) * 2.0 - 1.0);
	float quente = 1.0 - smoothstep(0.0, 0.42, r);
	vec3 cor = mix(vec3(0.20, 0.025, 0.01), vec3(1.5, 0.32, 0.03), quente);
	cor = mix(cor, vec3(2.2, 1.35, 0.35), pow(quente, 5.0));
	ALBEDO = cor;
}
