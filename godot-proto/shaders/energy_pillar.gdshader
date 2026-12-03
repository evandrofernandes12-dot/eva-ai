// Coluna de energia (tick do círculo rúnico do mago), 100% procedural. Para um CylinderMesh aberto:
// UV.x dá a volta no cilindro, UV.y vai de uma ponta à outra. Feixes finos sobem (UV.x + TIME) e as pontas
// somem suave (sin(UV.y * PI)). Sem texturas, sem luz: só soma de cor (barato no celular).
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;

uniform vec4 pillar_color : source_color = vec4(0.7, 0.4, 1.0, 1.0);
uniform float emission_strength = 2.0;
uniform float alpha_fade : hint_range(0.0, 1.0) = 1.0;
uniform float beam_count = 18.0;            // feixes em volta da coluna
uniform float rise_speed = 2.2;             // rapidez com que os feixes sobem

float hash1(float n) {
	return fract(sin(n * 91.345 + 47.853) * 43758.5453);
}

void fragment() {
	float coluna = floor(UV.x * beam_count);
	float h = hash1(coluna);
	// cada feixe: faixa fina em UV.x (com leve torção pelo TIME) e traços que sobem em UV.y
	float x = fract(UV.x * beam_count + sin(TIME * 1.7 + h * 6.28) * 0.15);
	float fino = 1.0 - smoothstep(0.08, 0.32, abs(x - 0.5));
	float sobe = fract(UV.y * (1.2 + h) + TIME * rise_speed * (0.7 + h * 0.6) + h);
	float traco = smoothstep(0.0, 0.25, sobe) * (1.0 - smoothstep(0.45, 0.7, sobe));
	float feixes = fino * traco * (0.55 + 0.45 * h);
	// véu suave da coluna inteira + pontas que somem
	float pontas = sin(UV.y * PI);
	float luz = (feixes * 1.4 + 0.24) * pontas * pontas * alpha_fade;
	ALBEDO = pillar_color.rgb * emission_strength * luz;
	ALPHA = clamp(luz, 0.0, 1.0);
}
