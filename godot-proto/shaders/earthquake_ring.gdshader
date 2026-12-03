// Onda de choque do Terremoto do lanceiro, 100% procedural. PlaneMesh deitado no chão (centro em UV 0,5).
// progress 0 -> 1: o anel abre do centro até a borda e some; atrás dele ficam fissuras radiais denteadas.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec4 shock_color : source_color = vec4(0.95, 0.7, 0.35, 1.0);
uniform float emission_strength = 1.8;
uniform int crack_count = 14;
uniform vec4 crack_color : source_color = vec4(1.0, 0.45, 0.12, 1.0);   // fissuras em brasa
uniform float crack_fade : hint_range(0.0, 1.0) = 1.0;                  // as fissuras ficam depois da onda

float hash2(vec2 v) {
	return fract(sin(dot(v, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float fade = pow(1.0 - progress, 1.5);
	float frente = progress;                                   // raio da frente da onda
	// anel da onda: faixa gaussiana que afina enquanto abre
	float larg = mix(0.12, 0.03, progress);
	float anel = exp(-pow((r - frente) / larg, 2.0));
	// fissuras radiais denteadas, só atrás da frente
	float n = float(max(crack_count, 3));
	float ang = atan(p.y, p.x);
	float s = ang / 6.28318 * n;
	float k = floor(s + 0.5);
	float base = (k + (hash2(vec2(k, 3.0)) - 0.5) * 0.5) / n * 6.28318;   // ângulo da fissura com sorteio
	float passo = r * 18.0;                                    // zigue-zague: muda de lado a cada trecho
	float j0 = hash2(vec2(k, floor(passo))) - 0.5;
	float j1 = hash2(vec2(k, floor(passo) + 1.0)) - 0.5;
	float jag = mix(j0, j1, fract(passo)) * 0.09;
	float da = abs(mod(ang - base + 3.14159, 6.28318) - 3.14159);   // distância angular
	float d = da * r - jag * r;                                // distância em metros (aprox.) com dente
	float fiss = 1.0 - smoothstep(0.004, 0.012 + fwidth(d), abs(d));
	float comp = hash2(vec2(k, 9.0)) * 0.35 + 0.65;            // fissuras de tamanhos diferentes
	fiss *= step(0.06, r) * (1.0 - smoothstep(frente * comp - 0.05, frente * comp, r));
	// poeira suave dentro da onda
	float poeira = (1.0 - smoothstep(0.0, frente + 0.01, r)) * 0.12;
	float onda = (anel * 1.2 + poeira) * fade;
	float rachas = fiss * crack_fade * (0.8 + 0.2 * sin(TIME * 9.0 + r * 12.0));
	float dentro = step(r, 1.0);
	ALBEDO = (shock_color.rgb * onda + crack_color.rgb * rachas) * emission_strength * dentro;
	ALPHA = clamp((onda + rachas) * dentro, 0.0, 1.0);
}
