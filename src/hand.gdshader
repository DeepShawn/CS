shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
uniform bool handheld = true;
uniform int layer = 0;
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 tint : source_color = vec4(.2,.9,1.,1.);
uniform float reserve = 1.0;
uniform float rounds = 24.0;
varying vec3 local_position;

void vertex(){
	local_position = VERTEX;
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX,1.);
	if (handheld) {
		// Keep the prop's projection independent of camera zoom.
		clip.xy *= 1.35 / abs(PROJECTION_MATRIX[1][1]);
		clip.z = mix(clip.z, clip.w, .918);
	}
	POSITION = clip;
}

float digit(vec2 p, float v) {
	// Seven illuminated strokes in the diegetic charge window.
	int numbers[10] = int[10](63,6,91,79,102,109,125,7,127,111);
	int mask = numbers[clamp(int(v),0,9)];
	p.x += .14*(p.y-.5);
	vec2 q = abs(p-vec2(.5));
	float lit = 0.;
	if (q.x < .31) {
		if ((mask&1) != 0 && abs(p.y-.1)<.052) lit = 1.;
		if ((mask&8) != 0 && abs(p.y-.9)<.052) lit = 1.;
		if ((mask&64) != 0 && q.y<.052) lit = 1.;
	}
	if (q.y < .38 && q.y > .035 && abs(q.x-.32) < .08) {
		int bit = p.y < .5 ? (p.x<.5 ? 32 : 2) : (p.x<.5 ? 16 : 4);
		if ((mask&bit) != 0) lit = 1.;
	}
	return lit;
}

void fragment(){
	vec3 result;
	if (layer == 1) {
		vec3 decal = texture(art,UV,-.57).rgb;
		float sweep = fract(TIME*.155)*2.3-.55;
		float foil = smoothstep(.0,.135,.135-abs(UV.x-sweep+fract(UV.y*4.)*.086));
		decal += foil*vec3(.106,.127,.19);
		result = decal * vec3(1.,.986,1.) + vec3(.04,.075,.105)*smoothstep(.72,.91,UV.x);
	} else if (layer == 2) {
		vec3 glow = reserve < .25 ? vec3(1.,.31,.13) : tint.rgb;
		vec2 uv = UV;
		vec2 display = (uv-vec2(.07,.03))/vec2(.43,.72);
		float lit = digit(fract(display),display.x<1.?floor(rounds/10.):mod(rounds,10.));
		if(display.x<0. || display.x>2. || display.y<0. || display.y>1.) lit=0.;
		if(uv.y>.79 && uv.y<.925 && uv.x>.08 && uv.x<.92) {
			lit = step(.18,fract(uv.x*12.))*(uv.x<=reserve ? 1. : .15);
		}
		result = vec3(.018,.05,.114)+glow*(lit+.14*(1.-uv.y));
	} else {
		vec3 n = normalize(NORMAL);
		vec3 view_direction = normalize(VIEW);
		float light = dot(n,normalize(vec3(-.35,.86,.4)));
		float band = .54 + .18*step(-.27,light) + .21*step(.27,light) + .1*step(.72,light);
		float rim = pow(1.-abs(dot(n,view_direction)),3.);
		vec3 ref = reflect(-view_direction,n);
		float shine = smoothstep(.85,.92,ref.y+.17*ref.x);
		float glint = 1.-smoothstep(.0,.034,abs(ref.y+ref.x*.29-.35));
		vec3 pigment = COLOR.rgb;
		result = pigment * mix(vec3(.71,.54,.76),vec3(1.),smoothstep(-.3,.6,light))*band;
		result += vec3(.012,.021,.05) + vec3(.15,.21,.315)*shine + vec3(.29,.63,1.)*rim*.49;
		result += glint*vec3(.098,.125,.19);
		if (COLOR.a < .48) {
			float wave = pow(max(0.,sin(local_position.z*17.+TIME*3.)),6.);
			result = pigment*(.91+wave*.28)+vec3(.11,.15,.195)*wave;
			result += tint.rgb*.1*smoothstep(.63,.95,light);
		}
	}
	ALBEDO = result;
}
