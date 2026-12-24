// Shared by the city shaders: the two texture arrays and small noise helpers.
uniform sampler2DArray colour_layers : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray surface_layers : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;

// Metres covered by one repeat of each layer.
const float LAYER_METRES[24] = {
	3.2, 3.0, 3.0, 3.4, 2.6, 2.4, 2.2, 2.6,
	2.6, 2.6, 1.4, 3.0, 3.6, 2.6, 2.4, 5.0,
	6.0, 4.6, 3.6, 4.2, 4.0, 7.0, 3.6, 3.2 };

vec3 surface_normal(vec3 s) {
	// The third channel holds roughness, so rebuild z.
	vec2 xy = s.rg * 2.0 - 1.0;
	return vec3(xy, sqrt(max(1.0 - dot(xy, xy), 0.0)));
}

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}
