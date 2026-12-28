shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_mix, depth_draw_opaque;
// Porta-fantasma: espelho esverdeado que se parte em cacos e depois se refaz.
uniform vec2 tamanho = vec2(16.0, 9.0);
uniform vec2 batida = vec2(0.0, 1.0);   // onde o kart bateu (lado, altura)
uniform float quebrada = 99.0;          // segundos desde a batida
varying flat vec4 sorte;
varying flat float inteiro;
varying vec3 olho;

mat3 gira(vec3 a) {
	vec3 s = sin(a), c = cos(a);
	mat3 x = mat3(vec3(1, 0, 0), vec3(0, c.x, s.x), vec3(0, -s.x, c.x));
	mat3 y = mat3(vec3(c.y, 0, -s.y), vec3(0, 1, 0), vec3(s.y, 0, c.y));
	return x * y;
}

void vertex() {
	sorte = COLOR;
	vec3 meio = vec3((UV2.x - 0.5) * tamanho.x, UV2.y * tamanho.y, 0.0);
	float t = quebrada;
	float volta = smoothstep(1.7, 2.7, t - COLOR.b * 0.35); // os cacos voltam
	float voo = max(t - length(meio.xy - batida) * 0.012, 0.0);
	float solto = (1.0 - volta) * step(0.001, voo);
	vec2 fora = normalize(meio.xy - batida + vec2(0.01, 0.02));
	float v = min(voo, 1.6);
	vec3 anda = vec3(fora * (3.0 + COLOR.r * 5.0) * v, -(9.0 + COLOR.g * 13.0) * v);
	anda.y += 2.5 * v - 7.0 * v * v;
	vec3 local = VERTEX - meio;
	local = gira(vec3(COLOR.r - 0.5, COLOR.g - 0.5, 0.0) * 16.0 * v * solto) * local;
	VERTEX = meio + local + anda * solto;
	VERTEX.y = max(VERTEX.y, 0.08);
	inteiro = 1.0 - solto;
	olho = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float onda(vec2 p, float t) {
	return sin(p.x * 3.1 + t + sin(p.y * 2.3 - t * 0.7) * 1.6) * sin(p.y * 2.7 - t * 0.8 + sin(p.x * 1.7 + t * 0.5) * 1.4);
}

void fragment() {
	vec2 p = (UV - vec2(0.5, 0.0)) * tamanho * 0.42;
	float n = onda(p, TIME * 1.3) * 0.5 + 0.5;
	float veu = pow(1.0 - abs(onda(p * 0.7 + 3.0, TIME * 0.9)), 6.0);
	vec3 cor = mix(vec3(0.05, 0.20, 0.22), vec3(0.22, 0.85, 0.62), n * 0.55);
	cor += vec3(0.5, 1.0, 0.8) * veu * 0.55;
	float faixa = fract((UV.x * tamanho.x - UV.y * tamanho.y) * 0.09 + olho.z * 0.03 + sorte.a * (1.0 - inteiro));
	cor += vec3(0.8, 1.0, 0.95) * smoothstep(0.86, 0.97, faixa) * 0.7;   // brilho de espelho
	cor *= 0.85 + sorte.a * 0.3;
	vec2 b = min(UV, 1.0 - UV) * tamanho;
	cor += vec3(0.4, 1.0, 0.7) * exp(-min(b.x, b.y) * 2.6) * 1.2;
	ALBEDO = mix(cor + vec3(0.35, 0.5, 0.45), cor, inteiro);
	ALPHA = mix(0.95, 0.80, inteiro);
}
