shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_add, depth_draw_never, fog_disabled;
// Halo redondo e macio, somado à imagem.
uniform vec4 cor : source_color = vec4(0.27, 0.9, 1.0, 1.0);
uniform float forca = 1.0;
uniform float anel = 0.0; // 0 = bola de luz, 1 = anel
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float bola = pow(max(1.0 - r, 0.0), 2.2);
	float aro = exp(-pow((r - 0.62) * 7.0, 2.0));
	ALBEDO = cor.rgb * forca * mix(bola, aro, anel);
}
