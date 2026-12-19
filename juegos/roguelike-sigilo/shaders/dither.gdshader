shader_type canvas_item;

// Post-proceso: cuantiza el color a N niveles por canal y reparte el error
// con una matriz Bayer 8x8 -> aspecto "dithered" tipo PSX/1-bit.
uniform sampler2D pantalla : hint_screen_texture, filter_nearest;
uniform float niveles : hint_range(2.0, 16.0) = 6.0;
uniform float fuerza : hint_range(0.0, 1.0) = 1.0;
uniform float saturacion : hint_range(0.0, 2.0) = 1.0;

const float BAYER[64] = float[64](
     0.0, 32.0,  8.0, 40.0,  2.0, 34.0, 10.0, 42.0,
    48.0, 16.0, 56.0, 24.0, 50.0, 18.0, 58.0, 26.0,
    12.0, 44.0,  4.0, 36.0, 14.0, 46.0,  6.0, 38.0,
    60.0, 28.0, 52.0, 20.0, 62.0, 30.0, 54.0, 22.0,
     3.0, 35.0, 11.0, 43.0,  1.0, 33.0,  9.0, 41.0,
    51.0, 19.0, 59.0, 27.0, 49.0, 17.0, 57.0, 25.0,
    15.0, 47.0,  7.0, 39.0, 13.0, 45.0,  5.0, 37.0,
    63.0, 31.0, 55.0, 23.0, 61.0, 29.0, 53.0, 21.0
);

float bayer(vec2 p) {
	int x = int(mod(p.x, 8.0));
	int y = int(mod(p.y, 8.0));
	return BAYER[y * 8 + x] / 64.0;
}

void fragment() {
	vec3 c = texture(pantalla, SCREEN_UV).rgb;

	// gris de luminancia para ajustar saturacion / clima
	float lum = dot(c, vec3(0.2126, 0.7152, 0.0722));
	c = mix(vec3(lum), c, saturacion);

	float b = bayer(FRAGCOORD.xy) * fuerza;
	c = floor(c * niveles + b) / niveles;

	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
