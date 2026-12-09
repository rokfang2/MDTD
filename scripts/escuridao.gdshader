// Escuridão do Formigueiro: tudo escuro, com luz só perto do druida, dos cogumelos e da lótus.
// Luz em degraus e posição presa a uma grade de 4 px, para combinar com o pixel art.
shader_type canvas_item;

uniform vec4 lights[32]; // xy = posição local, z = raio, w = força
uniform int count = 0;
uniform float darkness = 0.93;
varying vec2 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	vec2 p = floor(local_pos / 4.0) * 4.0;
	float lit = 0.0;
	for (int i = 0; i < 32; i++) {
		if (i >= count) break;
		float d = distance(p, lights[i].xy);
		lit = max(lit, (1.0 - smoothstep(lights[i].z * 0.25, lights[i].z, d)) * lights[i].w);
	}
	lit = floor(lit * 5.0 + 0.5) / 5.0;
	COLOR = vec4(0.01, 0.0, 0.02, darkness * (1.0 - lit));
}
