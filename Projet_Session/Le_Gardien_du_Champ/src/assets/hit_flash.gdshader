shader_type canvas_item;

uniform vec4 flash_color : source_color = vec4(1.0, 0.25, 0.2, 1.0);
uniform float flash : hint_range(0.0, 1.0) = 0.0;

void fragment() {
    vec4 tex = texture(TEXTURE, UV);
    vec3 hot = mix(flash_color.rgb, vec3(1.0), smoothstep(0.6, 1.0, flash) * 0.7);
    vec3 col = mix(tex.rgb, hot, flash * 0.9);
    vec2 px = TEXTURE_PIXEL_SIZE;
    float around = texture(TEXTURE, UV + vec2(px.x, 0.0)).a
                 + texture(TEXTURE, UV - vec2(px.x, 0.0)).a
                 + texture(TEXTURE, UV + vec2(0.0, px.y)).a
                 + texture(TEXTURE, UV - vec2(0.0, px.y)).a;
    float outline = (1.0 - step(0.1, tex.a)) * step(0.1, around) * flash;
    COLOR = vec4(mix(col, flash_color.rgb, outline), max(tex.a, outline));
}
