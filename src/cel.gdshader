shader_type spatial;
render_mode unshaded, cull_disabled;
uniform bool face = false;
uniform bool crimson = false;
uniform sampler2D expression : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 skin : source_color = vec4(1.,.872,.793,1.);

varying float blink;
void vertex() {
	blink = 1.-smoothstep(.013,.078,abs(fract(TIME*.25+(crimson ? 1. : 0.)*.23)-.66)*4.);
}

void fragment() {
	vec3 n = normalize(NORMAL);
	if (face) {
		vec2 st = UV;
		float eyes = smoothstep(.234,.32,st.y)*(1.-smoothstep(.52,.59,st.y));
		float center = abs(abs(st.x-.5)-.195);
		st.y += eyes*blink*(st.y-.444)*3.;
		vec4 stamp = texture(expression, st, -1.28);
		if (UV.y>.244 && UV.y<.55 && abs(st.y-.40)>.151) stamp.a = 0.;
		float lash = 1.-smoothstep(.009,.017,abs(UV.y-.447+center*center));
		stamp = mix(stamp, vec4(.12,.085,.18,1.), lash*blink*(1.-smoothstep(.10,.129,center)));
		if (crimson && stamp.b > stamp.r*1.18) {
			stamp.rgb = stamp.bgr*vec3(1.,.8,.7);
		}
		float edge = 1.-smoothstep(.36,.64,abs(UV.x-.5));
		vec3 blush = mix(vec3(.99,.735,.72),skin.rgb,edge);
		ALBEDO = mix(blush,stamp.rgb,stamp.a);
	} else {
		float sun = dot(n,normalize(vec3(-.43,.68,.47)));
		float glint = smoothstep(.88,.91,sun);
		vec3 tone = mix(vec3(.65,.63,.84),vec3(.93,.92,1.),smoothstep(-.19,-.12,sun));
		tone += vec3(.087,.082,.039)*smoothstep(.45,.49,sun);
		vec3 color = COLOR.rgb*tone + .022*glint;
		float rim = pow(1.-abs(dot(n,normalize(VIEW))),4.);
		color += vec3(.09,.16,.24)*rim;
		if(COLOR.a < .45) {
			color = COLOR.rgb;
		}
		ALBEDO = color;
	}
}
