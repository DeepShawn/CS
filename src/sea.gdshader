shader_type spatial;
render_mode unshaded;
varying vec3 spot;
void vertex(){
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 p = spot.xz;
	float waves = sin(3.3*p.x + sin(4.2*p.y + TIME*1.3)) + cos(p.y*4.0 + sin(p.x*4.0 - TIME));
	float depth = smoothstep(320., 490., max(abs(p.x), abs(p.y)));
	ALBEDO = mix(vec3(.02,.87,.92), vec3(.02,.51,.84), depth) + vec3(.4) * smoothstep(1.7,1.96,waves);
}
