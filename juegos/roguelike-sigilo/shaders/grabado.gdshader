shader_type canvas_item;

// Post-proceso "grabado": convierte la escena 3D en tinta sobre papel,
// con tramas de linea (cross-hatch) por bandas de luminancia y dithering
// en las fronteras. Referencia: arte de manuales/boxart de Rogue (1980).
uniform sampler2D pantalla : hint_screen_texture, filter_nearest;

uniform int modo = 1;              // 0 = 2 tonos, 1 = trama 3 tonos, 2 = sepia suave
uniform bool resaltar_color = true;// conserva el color de lo muy saturado (info de juego)
uniform vec3 papel = vec3(0.925, 0.898, 0.820);
uniform vec3 tinta = vec3(0.078, 0.070, 0.090);
uniform float periodo = 3.0;       // px entre lineas (en resolucion interna)
uniform float intensidad = 1.0;
uniform float umbral_color = 0.15; // saturacion minima para conservar color

const float BAYER[16] = float[16](
     0.0,  8.0,  2.0, 10.0,
    12.0,  4.0, 14.0,  6.0,
     3.0, 11.0,  1.0,  9.0,
    15.0,  7.0, 13.0,  5.0
);

float bayer(vec2 p) {
	int x = int(mod(p.x, 4.0));
	int y = int(mod(p.y, 4.0));
	return BAYER[y * 4 + x] / 16.0;
}

float grano(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float linea(vec2 p, float per) {
	return step(0.5, fract((p.x + p.y) / per));
}

void fragment() {
	vec3 c = texture(pantalla, SCREEN_UV).rgb;
	float lum = dot(c, vec3(0.2126, 0.7152, 0.0722));

	vec2 p = FRAGCOORD.xy;
	// dither: desordena los umbrales para que las bandas no se vean "escalonadas"
	float n = (bayer(p) - 0.5) * 0.14 * intensidad;
	lum = clamp(lum + n, 0.0, 1.0);

	// tramas: cada banda oscura suma una direccion de linea mas
	float d1 = linea(p, periodo);
	float d2 = linea(vec2(p.x, -p.y), periodo);
	float t = 0.0;
	if (modo == 0) {
		t = step(lum, 0.5);
	} else {
		if (lum < 0.76) t = max(t, d1);
		if (lum < 0.50) t = max(t, d2);
		if (lum < 0.26) t = 1.0;
	}

	vec3 col_papel = papel;
	vec3 col_tinta = tinta;
	if (modo == 2) {
		col_papel = vec3(0.86, 0.78, 0.62);
		col_tinta = vec3(0.16, 0.10, 0.06);
	}

	// textura de papel: grano fino para que no sea plano
	col_papel *= 1.0 - grano(p * 0.5) * 0.05;

	vec3 res = mix(col_papel, col_tinta, t);

	// lo muy saturado conserva su color (guardias, conos de vision, items)
	float mx = max(c.r, max(c.g, c.b));
	float mn = min(c.r, min(c.g, c.b));
	float sat = mx - mn;
	if (resaltar_color && sat > umbral_color) {
		res = mix(res, c, 0.85);
	}

	COLOR = vec4(clamp(res, 0.0, 1.0), 1.0);
}
