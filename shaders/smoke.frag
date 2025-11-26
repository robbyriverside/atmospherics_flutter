#include <flutter/runtime_effect.glsl>

uniform float uTime;
uniform vec2 uResolution;
uniform vec4 uColor;
uniform float uSpeed;
uniform float uSmoothness;
uniform float uChaos;

out vec4 fragColor;

// Random number generation
float random(vec2 st) {
    return fract(sin(dot(st.xy, vec2(12.9898, 78.233))) * 43758.5453123);
}

// 2D Noise
float noise(vec2 st) {
    vec2 i = floor(st);
    vec2 f = fract(st);

    // Cubic Hermite Curve
    // Same as SmoothStep()
    vec2 u = f * f * (3.0 - 2.0 * f);

    return mix(mix(random(i + vec2(0.0, 0.0)),
                   random(i + vec2(1.0, 0.0)), u.x),
               mix(random(i + vec2(0.0, 1.0)),
                   random(i + vec2(1.0, 1.0)), u.x), u.y);
}

// Fractal Brownian Motion
float fbm(vec2 st) {
    float value = 0.0;
    float amplitude = 0.5;
    float frequency = 0.0;
    
    // Smoothness controls the falloff of details
    // Higher smoothness -> faster falloff (less high freq noise)
    // uSmoothness is 0..10. Map to decay factor 0.5 .. 0.2
    float decay = mix(0.5, 0.2, clamp(uSmoothness / 10.0, 0.0, 1.0));
    
    const int octaves = 5;
    
    for (int i = 0; i < octaves; i++) {
        value += amplitude * noise(st);
        st *= 2.0;
        amplitude *= decay;
    }
    return value;
}

void main() {
    vec2 st = FlutterFragCoord().xy / uResolution.xy;
    
    // Correct aspect ratio
    st.x *= uResolution.x / uResolution.y;

    // Smoke flow direction (upwards)
    // Speed controls how fast the noise field moves
    vec2 q = vec2(0.);
    q.x = fbm(st + 0.0 * uTime * uSpeed);
    q.y = fbm(st + vec2(1.0));

    vec2 r = vec2(0.);
    // Chaos controls the domain warping intensity
    float chaosFactor = 1.0 + uChaos; 
    r.x = fbm(st + 1.0 * q + vec2(1.7, 9.2) + 0.15 * uTime * uSpeed * chaosFactor);
    r.y = fbm(st + 1.0 * q + vec2(8.3, 2.8) + 0.126 * uTime * uSpeed * chaosFactor);

    float f = fbm(st + r);

    // Density calculation
    // Mix the color based on the noise value
    // We want the smoke to be wispy, so we use the noise value to modulate alpha
    
    // Create a mask that fades out at the edges/bottom/top if needed
    // But for now, let's just make it fill the screen like a fog/smoke
    
    // Color mixing
    // Use the uColor as the base, and mix with transparency
    // f is 0..1 roughly.
    
    // Enhance contrast
    float density = f * f * f + 0.6 * f * f + 0.5 * f;
    
    // Apply color
    // We want the smoke to be the uColor, but with varying alpha
    // uColor is pre-multiplied or not? Flutter shaders usually output straight alpha but let's assume standard mixing
    
    vec3 color = uColor.rgb * density * 1.5; // Boost brightness a bit
    float alpha = density * uColor.a;
    
    // Clamp
    fragColor = vec4(color, alpha);
}
