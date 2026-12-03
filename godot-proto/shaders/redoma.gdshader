shader_type spatial;
// Redoma do mago: campo de força em hexágonos com borda (fresnel) forte, sobe do chão (abre 0 -> 1),
// linha de varredura subindo e pulso quando bloqueia um golpe (impacto).
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 cor : source_color = vec4(0.3, 0.6, 1.0, 1.0);
uniform float raio = 1.7;
uniform float abre = 1.0;
uniform float forca = 1.0;
uniform float impacto = 0.0;
uniform float brilho = 0.75;   // intensidade geral (aditivo: de dia o chão claro já soma muito)

varying vec3 lp;

void vertex() {
	lp = VERTEX;
}

vec2 celula(vec2 uv) {
	vec2 r = vec2(1.0, 1.732);
	vec2 h = r * 0.5;
	vec2 a = mod(uv, r) - h;
	vec2 b = mod(uv - h, r) - h;
	return dot(a, a) < dot(b, b) ? a : b;
}

float hexd(vec2 p) {
	p = abs(p);
	return max(dot(p, normalize(vec2(1.0, 1.732))), p.x);
}

void fragment() {
	float hn = clamp(lp.y / raio, 0.0, 1.0);
	float topo = abre * 1.08;
	float corte = 1.0 - smoothstep(topo - 0.06, topo, hn);
	float frente = (1.0 - smoothstep(0.0, 0.08, abs(hn - topo))) * step(abre, 0.99);
	float fres = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.2);
	vec2 g = celula(UV * vec2(28.0, 9.0));
	float borda = smoothstep(0.40, 0.49, hexd(g));
	float varre = smoothstep(0.85, 1.0, sin(hn * 18.0 - TIME * 4.0));
	float base = 1.0 - smoothstep(0.0, 0.18, hn);
	float a = 0.02 + fres * 0.55 + borda * (0.2 + 0.3 * varre) + base * 0.25 + impacto * (0.35 + borda * 0.8);
	a = a * corte * forca + frente * 1.2;
	ALBEDO = cor.rgb * a * brilho;
}
