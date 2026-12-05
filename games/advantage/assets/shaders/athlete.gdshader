// Athlete body: skin texture tinted to the chosen tone, plus the tennis kit painted
// through a UV mask (R shirt, G shorts, B shoes, A socks).
shader_type spatial;

uniform sampler2D skin_tex : source_color, filter_linear_mipmap;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap;
uniform sampler2D kit_tex : filter_linear_mipmap;
uniform vec4 skin_tint : source_color = vec4(1.0);
uniform vec4 shirt : source_color = vec4(0.95, 0.95, 0.97, 1.0);
uniform vec4 shorts : source_color = vec4(0.1, 0.16, 0.38, 1.0);
uniform vec4 shoes : source_color = vec4(0.96, 0.96, 0.96, 1.0);
uniform vec4 socks : source_color = vec4(0.97, 0.97, 0.97, 1.0);

void fragment() {
	vec3 skin = texture(skin_tex, UV).rgb;
	vec4 k = texture(kit_tex, UV);
	float lum = dot(skin, vec3(0.3, 0.59, 0.11));
	// fabric keeps a little of the body's shading so folds and muscles still read
	float shade = clamp(0.55 + lum * 0.75, 0.7, 1.1);
	vec3 c = skin * skin_tint.rgb;
	c = mix(c, socks.rgb * shade, k.a);
	c = mix(c, shoes.rgb * shade, k.b);
	c = mix(c, shorts.rgb * shade, k.g);
	c = mix(c, shirt.rgb * shade, k.r);
	ALBEDO = c;
	float cloth = max(max(k.r, k.g), max(k.b, k.a));
	NORMAL_MAP = mix(texture(normal_tex, UV).rgb, vec3(0.5, 0.5, 1.0), cloth * 0.55);
	ROUGHNESS = mix(0.55, 0.85, cloth);
	SPECULAR = 0.35;
}
