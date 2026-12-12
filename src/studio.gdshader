shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 accent : source_color = vec4(.16,.9,1.,1.);

void vertex(){
	POSITION = vec4(VERTEX.xy, -.999, 1.);
}

void fragment(){
	vec2 uv = SCREEN_UV;
	vec2 p = (uv-.5)*vec2(VIEWPORT_SIZE.x/VIEWPORT_SIZE.y,1.);
	float r = length(p-vec2(.09,0.));
	float strobe = .9+.1*sin(TIME*.84);
	vec3 color = mix(vec3(.018,.049,.129),vec3(.052,.135,.248),uv.y);
	color += (.15*accent.rgb+vec3(.095,.125,.19))*max(.0,1.-r)*strobe;
	vec2 grid = abs(fract(p*13.+.5)-.5);
	color += .021*(1.-smoothstep(.0,.018,min(grid.x,grid.y)));
	color += .08*(1.-smoothstep(.015,.033,max(grid.x,grid.y)));
	float angle = atan(p.y,p.x-.09);
	color += .095*accent.rgb*(1.-smoothstep(.0,.0025,abs(r-.365)));
	color += .127*accent.rgb*(1.-smoothstep(.0,.006,abs(r-.383)))*step(.93,fract(angle*28.65+TIME*.27));
	color += .07*accent.rgb*(1.-smoothstep(.0,.002,abs(r-.402)));
	color += step(.958,fract(uv.x-uv.y*.29+.291))*.027;
	color += .035*step(.75,fract(p.x*56.-p.y*21.))*step(.66,r);
	ALBEDO = color;
}
