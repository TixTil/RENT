shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform float vignette_intensity = 0.4;
uniform float vignette_opacity = 0.5;
uniform float noise_amount = 0.05;

uniform float blur_amount = 0.0;

float random(vec2 uv) {
    return fract(sin(dot(uv.xy, vec2(12.9898, 78.233))) * 43758.5453123);
}

void fragment() {
    vec2 uv = SCREEN_UV;
    vec3 color = vec3(0.0);
    
    // Blur
    if (blur_amount > 0.0) {
        float lod = blur_amount * 4.0;
        int samples = 9;
        float offset = blur_amount * 0.01;
        
        color += texture(screen_texture, uv + vec2(-offset, -offset)).rgb;
        color += texture(screen_texture, uv + vec2(0.0, -offset)).rgb;
        color += texture(screen_texture, uv + vec2(offset, -offset)).rgb;
        color += texture(screen_texture, uv + vec2(-offset, 0.0)).rgb;
        color += texture(screen_texture, uv).rgb;
        color += texture(screen_texture, uv + vec2(offset, 0.0)).rgb;
        color += texture(screen_texture, uv + vec2(-offset, offset)).rgb;
        color += texture(screen_texture, uv + vec2(0.0, offset)).rgb;
        color += texture(screen_texture, uv + vec2(offset, offset)).rgb;
        color /= 9.0;
    } else {
        // Chromatic Aberration (Original logic)
        float ca_offset = 0.002;
        float r = texture(screen_texture, uv + vec2(ca_offset, 0.0)).r;
        float g = texture(screen_texture, uv).g;
        float b = texture(screen_texture, uv - vec2(ca_offset, 0.0)).b;
        color = vec3(r, g, b);
    }
    
    // Noise
    float noise = (random(uv + TIME) - 0.5) * noise_amount;
    color += noise;
    
    // Vignette
    float dist = distance(uv, vec2(0.5));
    color *= smoothstep(0.8, vignette_intensity, dist);
    
    // Slight tint
    color *= vec3(0.95, 1.0, 0.9);
    
    COLOR = vec4(color, 1.0);
}
