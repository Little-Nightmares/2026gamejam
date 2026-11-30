shader_type spatial;

uniform vec4 timber : source_color = vec4(0.24, 0.17, 0.13, 1.0);
uniform float lintel_height = 2.82;
varying float world_height;

void vertex() {
	world_height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	// The gate slides out from the roof pocket behind the painted lintel.
	if (world_height > lintel_height) {
		discard;
	}
	ALBEDO = timber.rgb;
	ROUGHNESS = 0.93;
}
