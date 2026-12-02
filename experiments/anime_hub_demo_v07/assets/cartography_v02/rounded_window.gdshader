shader_type canvas_item;
render_mode unshaded;

uniform vec2 extent = vec2(208.0,130.0);
uniform float corner_radius = 24.0;

void fragment() {
	vec2 q = abs((UV-0.5)*extent)-(extent*0.5-vec2(corner_radius));
	float distance_to_edge = length(max(q,vec2(0.0)))+min(max(q.x,q.y),0.0)-corner_radius;
	float feather = max(fwidth(distance_to_edge),0.5);
	COLOR = texture(TEXTURE,UV);
	COLOR.a *= 1.0-smoothstep(-feather,feather,distance_to_edge);
}
