// Círculo mágico do mago, 100% procedural (sem texturas). Feito para um PlaneMesh deitado no chão:
// UV (0,5; 0,5) = centro, borda do círculo = borda do plano. Leve para celular: poucos anéis,
// 6 segmentos da estrela e no máximo 8 traços por runa (laço com limite fixo).
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;

uniform vec4 rune_color : source_color = vec4(0.7, 0.4, 1.0, 1.0);
uniform float emission_strength = 1.6;
uniform float rotation_speed = 0.6;          // rad/s: a faixa de runas gira; a estrela gira ao contrário
uniform int rune_count = 12;                 // runas na faixa
uniform float fade_alpha : hint_range(0.0, 1.0) = 1.0;

float sd_segment(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h);
}

vec2 girar(vec2 p, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec2(c * p.x - s * p.y, s * p.x + c * p.y);
}

// traço com borda suave (antisserrilhado pelo fwidth)
float traco(float d, float largura) {
	float aa = fwidth(d) + 0.002;
	return 1.0 - smoothstep(largura, largura + aa, d);
}

float hash1(float n) {
	return fract(sin(n * 127.1 + 311.7) * 43758.5453);
}

// ponto da grade 3x3 da runa (índice 0..8) no quadrado [-1,1]²
vec2 grade(int i) {
	return vec2(float(i % 3) - 1.0, float(i / 3) - 1.0) * 0.8;
}

// runa: até 8 traços entre pontos da grade, escolhidos pelos bits do hash do índice
float runa(vec2 p, float idx) {
	float h = hash1(idx);
	float bits = floor(h * 255.0);
	float d = 10.0;
	for (int k = 0; k < 8; k++) {
		if (mod(floor(bits / pow(2.0, float(k))), 2.0) > 0.5) {
			int a = int(floor(hash1(idx * 7.0 + float(k)) * 9.0));
			int b = int(floor(hash1(idx * 13.0 + float(k) * 3.0) * 9.0));
			if (a == b) { b = (b + 4) % 9; }
			d = min(d, sd_segment(p, grade(a), grade(b)));
		}
	}
	d = min(d, sd_segment(p, vec2(0.0, -0.8), vec2(0.0, 0.8)));   // haste: toda runa tem um traço central
	return d;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;          // -1..1
	float r = length(p);
	float t = TIME * rotation_speed;
	float luz = 0.0;
	// anéis concêntricos
	luz += traco(abs(r - 0.97), 0.012);
	luz += traco(abs(r - 0.92), 0.006);
	luz += traco(abs(r - 0.62), 0.008);
	luz += traco(abs(r - 0.57), 0.005);
	luz += traco(abs(r - 0.18), 0.006);
	// estrela de seis pontas (dois triângulos) girando ao contrário
	vec2 q = girar(p, -t * 0.7);
	float ds = 10.0;
	for (int i = 0; i < 3; i++) {
		float a0 = 1.5708 + float(i) * 2.0944;
		float a1 = a0 + 2.0944;
		ds = min(ds, sd_segment(q, vec2(cos(a0), sin(a0)) * 0.57, vec2(cos(a1), sin(a1)) * 0.57));
		ds = min(ds, sd_segment(q, vec2(cos(a0 + 3.1416), sin(a0 + 3.1416)) * 0.57, vec2(cos(a1 + 3.1416), sin(a1 + 3.1416)) * 0.57));
	}
	luz += traco(ds, 0.008) * step(r, 0.6);
	// faixa de runas entre 0,62 e 0,92, girando
	if (r > 0.63 && r < 0.91) {
		float n = float(max(rune_count, 3));
		float ang = atan(p.y, p.x) + t;
		float s = ang / 6.28318 * n;
		float idx = floor(s);
		idx = mod(idx, n);
		vec2 g = vec2((fract(s) - 0.5) * 2.6, (r - 0.77) / 0.115);   // coordenadas locais da runa
		luz += traco(runa(g, idx + 1.0), 0.09) * 0.9;
	}
	// brilho fraco no meio e pulsar suave
	luz += (1.0 - smoothstep(0.0, 0.95, r)) * 0.08;
	luz *= 0.85 + 0.15 * sin(TIME * 3.0);
	luz *= step(r, 1.0) * fade_alpha;
	ALBEDO = rune_color.rgb * emission_strength * luz;
	ALPHA = clamp(luz, 0.0, 1.0);
}
