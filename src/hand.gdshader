shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// Compress only clip depth so the player's gear stays in front of nearby walls.
varying vec3 pigment;
void vertex() {
	vec4 p = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.);
	p.z = mix(p.z, p.w, 0.966);
	POSITION = p;
	vec3 n = normalize(NORMAL);
	float light = dot(n, normalize(vec3(-.44,.81,.36)));
	pigment = COLOR.rgb * (.66 + .19 * step(.05,light) + .18 * step(.62,light));
	pigment += vec3(.045,.061,.094) * (1.0 - abs(n.y));
}
void fragment() {
	ALBEDO = pigment;
}
