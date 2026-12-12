shader_type spatial;
render_mode unshaded, cull_back;
uniform sampler2D town : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 n;
varying vec3 at;
void vertex(){
	n = NORMAL;
	if(COLOR.b<.5) {
		VERTEX.x += sin(VERTEX.z*1.8+TIME*1.78)*.033;
		VERTEX.z += sin(VERTEX.x*2.4+TIME*1.32)*.024;
	}
	at = VERTEX;
}
void fragment(){
	vec3 sample_color = texture(town,UV).rgb;
	vec3 value;
	float sun = dot(normalize(n),vec3(-.33,.77,.54));
	if (COLOR.b<.5) {
		// Deliberately break up the hard rim where a blossom cluster meets the sky.
		float bright = sample_color.g;
		if (abs(dot(NORMAL,VIEW)) < .29-.22*bright) discard;
		float flecks = sin(at.x*8.+sin(at.z*7.))*cos(at.y*9.);
		float light = smoothstep(-.48,.84,sun+.57*(bright-.61)+flecks*.23);
		if(COLOR.r>.5) {
			value = mix(sample_color,vec3(1.,.68,.82),.27);
			value *= mix(vec3(.69,.48,.71),vec3(1.19,1.05,1.05),light);
			value += .117*smoothstep(.55,.86,light);
		} else {
			value = mix(vec3(.046,.27,.38),vec3(.25,.77,.48),bright);
			value = mix(value,vec3(.72,.97,.47),light*bright);
		}
	} else {
		value = sample_color*mix(vec3(.72,.78,.92),vec3(1.02,1.,1.),smoothstep(-.46,.37,sun));
		if (UV.x > .5) value += vec3(.047,.091,.155)*step(.86,fract((at.x+at.z)*.07-at.y*.14));
	}
	ALBEDO = value;
}
