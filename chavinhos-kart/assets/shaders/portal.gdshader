shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_mix, depth_draw_never;
// Fundo do portal: redemoinho dentro de um funil. Só aparece através da abertura.
uniform float raio = 7.0;
uniform float fundo = 18.0;
uniform vec3 abre = vec3(1.0);
varying vec3 local;
varying vec3 olho;

float sorte(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(sorte(i), sorte(i + vec2(1, 0)), f.x), mix(sorte(i + vec2(0, 1)), sorte(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return ruido(p) * 0.55 + ruido(p * 2.1) * 0.3 + ruido(p * 4.3) * 0.15; }

void vertex() {
	local = VERTEX;
	olho = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}
void fragment() {
	// o raio do olho até este ponto precisa passar pela boca do portal (plano z = 0)
	if (olho.z <= 0.02) discard;
	float k = olho.z / max(olho.z - local.z, 0.001);
	vec2 boca = mix(olho.xy, local.xy, k);
	if (length(boca) > raio * 1.005) discard;
	float d = clamp(-local.z / fundo, 0.0, 1.0);
	float u = atan(local.y, local.x);
	float a = u + d * 4.0 - TIME * 1.6;
	float n = fbm(vec2(cos(a), sin(a)) * 2.4 + vec2(d * 5.0 + TIME * 1.1));
	float b = pow(0.5 + 0.5 * sin(u * 3.0 + d * 14.0 - TIME * 7.0 + n * 5.0), 3.0);
	vec3 c1 = vec3(0.06, 0.79, 1.0);
	vec3 c2 = vec3(0.33, 0.04, 1.0);
	vec3 cor = mix(c2 * 0.55, c1, smoothstep(0.35, 0.75, n)) + b * c1 * 0.7 + vec3(1.4, 1.2, 1.7) * pow(d, 3.0) * 1.6;
	ALBEDO = cor;
	ALPHA = 1.0;
}
