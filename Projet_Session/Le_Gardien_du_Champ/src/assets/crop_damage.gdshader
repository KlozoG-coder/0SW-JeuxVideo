shader_type canvas_item;

// damage : 0 = cultures saines, 1 = cultures détruites (rouges et fanées)
uniform float damage : hint_range(0.0, 1.0) = 0.0;
// hit : flash bref quand un insecte touche les cultures
uniform float hit : hint_range(0.0, 1.0) = 0.0;

void fragment() {
    float luma = dot(COLOR.rgb, vec3(0.30, 0.59, 0.11));
    vec3 withered = vec3(luma * 0.9 + 0.38, luma * 0.22, luma * 0.18);
    float pulse = 0.92 + 0.08 * sin(TIME * 7.0) * step(0.65, damage);
    vec3 col = mix(COLOR.rgb, withered * pulse, damage);
    col = mix(col, vec3(1.0, 0.15, 0.1), hit * 0.55);
    COLOR = vec4(col, COLOR.a);
}
