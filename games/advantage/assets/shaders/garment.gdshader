// Cloth for the shirt, shorts and shoes: knit texture, trim bands (vertex colour R
// marks collar and hems; on shoes, the sole), darker inside faces.
shader_type spatial;
render_mode cull_disabled;

uniform vec4 base_color : source_color = vec4(0.95, 0.95, 0.97, 1.0);
uniform vec4 trim_color : source_color = vec4(0.1, 0.16, 0.38, 1.0);
uniform sampler2D fabric : filter_linear_mipmap, repeat_enable;
uniform sampler2D fabric_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float tile = 70.0;
uniform float rough = 0.82;

void fragment() {
	float t = smoothstep(0.35, 0.65, COLOR.r);
	vec3 f = texture(fabric, UV * tile).rgb;
	vec3 c = mix(base_color.rgb, trim_color.rgb, t);
	c *= 0.96 + 0.07 * f.r;
	if (!FRONT_FACING) {
		c *= 0.5;
	}
	ALBEDO = c;
	NORMAL_MAP = texture(fabric_n, UV * tile).rgb;
	NORMAL_MAP_DEPTH = 0.25;
	ROUGHNESS = rough;
	SPECULAR = 0.3;
}
