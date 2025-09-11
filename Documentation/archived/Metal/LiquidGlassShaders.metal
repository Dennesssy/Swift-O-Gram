//
//  LiquidGlassShaders.metal
//  Swift-O-Gram
//
//  Metal shaders for liquid glass effects and post-processing
//  Based on Metal best practices and modern techniques
//

#include <metal_stdlib>
using namespace metal;

// MARK: - Common structures and constants

struct VertexIn {
    float4 position [[attribute(0)]];
    float2 texCoord [[attribute(1)]];
};

struct VertexOut {
    float4 position [[position]];
    float2 texCoord;
    float2 screenPos;
};

struct LiquidGlassUniforms {
    float time;
    float distortionStrength;
    float refractionIndex;
    float thickness;
    float2 resolution;
    float2 mousePosition;
};

struct BlurUniforms {
    float intensity;
    float2 direction;
    int samples;
};

// MARK: - Vertex Shaders

vertex VertexOut liquid_glass_vertex(VertexIn in [[stage_in]]) {
    VertexOut out;
    out.position = in.position;
    out.texCoord = in.texCoord;
    out.screenPos = in.texCoord * 2.0 - 1.0;
    return out;
}

// MARK: - Utility Functions

// High-quality noise function for realistic distortion
float hash(float2 p) {
    float h = dot(p, float2(127.1, 311.7));
    return fract(sin(h) * 43758.5453123);
}

float noise(float2 p) {
    float2 i = floor(p);
    float2 f = fract(p);
    float2 u = f * f * (3.0 - 2.0 * f);
    
    return mix(mix(hash(i + float2(0.0, 0.0)), 
                   hash(i + float2(1.0, 0.0)), u.x),
               mix(hash(i + float2(0.0, 1.0)), 
                   hash(i + float2(1.0, 1.0)), u.x), u.y);
}

... (file truncated for brevity; full shader archived)
