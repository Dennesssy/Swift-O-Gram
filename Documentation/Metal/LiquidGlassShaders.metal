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

// Fresnel approximation for realistic glass reflection
float fresnel(float3 viewDir, float3 normal, float refractionIndex) {
    float cosTheta = abs(dot(viewDir, normal));
    float f0 = pow((1.0 - refractionIndex) / (1.0 + refractionIndex), 2.0);
    return f0 + (1.0 - f0) * pow(1.0 - cosTheta, 5.0);
}

// Generate realistic normal map for liquid surface
float3 generateLiquidNormal(float2 uv, float time, float strength) {
    float2 offset = float2(time * 0.1, time * 0.07);
    
    // Multiple octaves of noise for realistic water movement
    float height = 0.0;
    height += noise((uv + offset) * 4.0) * 0.5;
    height += noise((uv + offset) * 8.0) * 0.25;
    height += noise((uv + offset) * 16.0) * 0.125;
    height += noise((uv + offset) * 32.0) * 0.0625;
    
    // Calculate normal from height field
    float2 texelSize = 1.0 / 512.0; // Assuming 512x512 texture
    float heightL = noise((uv + float2(-texelSize.x, 0.0) + offset) * 4.0);
    float heightR = noise((uv + float2(texelSize.x, 0.0) + offset) * 4.0);
    float heightU = noise((uv + float2(0.0, -texelSize.y) + offset) * 4.0);
    float heightD = noise((uv + float2(0.0, texelSize.y) + offset) * 4.0);
    
    float3 normal;
    normal.x = (heightL - heightR) * strength;
    normal.y = (heightU - heightD) * strength;
    normal.z = 1.0;
    
    return normalize(normal);
}

// MARK: - Liquid Glass Fragment Shader

fragment float4 liquid_glass_fragment(
    VertexOut in [[stage_in]],
    texture2d<float> backgroundTexture [[texture(0)]],
    texture2d<float> environmentTexture [[texture(1)]],
    constant LiquidGlassUniforms& uniforms [[buffer(0)]],
    sampler textureSampler [[sampler(0)]]
) {
    float2 uv = in.texCoord;
    float2 screenPos = in.screenPos;
    
    // Generate dynamic liquid surface normal
    float3 liquidNormal = generateLiquidNormal(uv, uniforms.time, uniforms.distortionStrength);
    
    // Calculate refraction offset based on surface normal and glass thickness
    float2 refractionOffset = liquidNormal.xy * uniforms.thickness * uniforms.refractionIndex;
    
    // Apply chromatic aberration for more realistic glass effect
    float chromaticStrength = 0.002;
    float4 refractedColor;
    refractedColor.r = backgroundTexture.sample(textureSampler, uv + refractionOffset + chromaticStrength).r;
    refractedColor.g = backgroundTexture.sample(textureSampler, uv + refractionOffset).g;
    refractedColor.b = backgroundTexture.sample(textureSampler, uv + refractionOffset - chromaticStrength).b;
    refractedColor.a = 1.0;
    
    // Calculate view direction for Fresnel effect
    float3 viewDir = normalize(float3(screenPos, 1.0));
    float fresnelFactor = fresnel(viewDir, liquidNormal, uniforms.refractionIndex);
    
    // Sample environment reflection
    float2 reflectionUV = uv + liquidNormal.xy * 0.1;
    float4 reflectionColor = environmentTexture.sample(textureSampler, reflectionUV);
    
    // Add subtle caustics effect
    float caustics = 0.0;
    for (int i = 0; i < 3; i++) {
        float scale = float(i + 1) * 2.0;
        caustics += noise((uv + uniforms.time * 0.1) * scale) / scale;
    }
    caustics = smoothstep(0.3, 0.7, caustics) * 0.3;
    
    // Combine refraction, reflection, and caustics
    float4 finalColor = mix(refractedColor, reflectionColor, fresnelFactor);
    finalColor.rgb += caustics * float3(0.7, 0.9, 1.0); // Blue-tinted caustics
    
    // Add subtle glass tint
    finalColor.rgb *= float3(0.95, 0.98, 1.02);
    
    return finalColor;
}

// MARK: - Gaussian Blur Shader (for background)

fragment float4 gaussian_blur_fragment(
    VertexOut in [[stage_in]],
    texture2d<float> inputTexture [[texture(0)]],
    constant BlurUniforms& uniforms [[buffer(0)]],
    sampler textureSampler [[sampler(0)]]
) {
    float2 uv = in.texCoord;
    float2 texelSize = 1.0 / float2(inputTexture.get_width(), inputTexture.get_height());
    
    float4 color = float4(0.0);
    float totalWeight = 0.0;
    
    // Gaussian weights for high-quality blur
    const int maxSamples = 15;
    int samples = min(uniforms.samples, maxSamples);
    
    for (int i = -samples; i <= samples; i++) {
        float weight = exp(-0.5 * pow(float(i) / (float(samples) * 0.3), 2.0));
        float2 offset = uniforms.direction * float(i) * texelSize * uniforms.intensity;
        
        color += inputTexture.sample(textureSampler, uv + offset) * weight;
        totalWeight += weight;
    }
    
    return color / totalWeight;
}

// MARK: - Simple Distortion Shader (for SwiftUI integration)

fragment float4 simple_distortion_fragment(
    VertexOut in [[stage_in]],
    texture2d<float> inputTexture [[texture(0)]],
    constant float& distortionAmount [[buffer(0)]],
    constant float& time [[buffer(1)]],
    sampler textureSampler [[sampler(0)]]
) {
    float2 uv = in.texCoord;
    
    // Simple wave distortion for SwiftUI effects
    float wave = sin(uv.y * 10.0 + time * 2.0) * cos(uv.x * 8.0 + time * 1.5);
    float2 distortion = float2(wave * distortionAmount * 0.01, 0.0);
    
    return inputTexture.sample(textureSampler, uv + distortion);
}

// MARK: - Color Grading Shader

fragment float4 color_grade_fragment(
    VertexOut in [[stage_in]],
    texture2d<float> inputTexture [[texture(0)]],
    constant float& exposure [[buffer(0)]],
    constant float& contrast [[buffer(1)]],
    constant float& saturation [[buffer(2)]],
    constant float3& tint [[buffer(3)]],
    sampler textureSampler [[sampler(0)]]
) {
    float4 color = inputTexture.sample(textureSampler, in.texCoord);
    
    // Apply exposure
    color.rgb *= exp2(exposure);
    
    // Apply contrast
    color.rgb = (color.rgb - 0.5) * contrast + 0.5;
    
    // Apply saturation
    float luminance = dot(color.rgb, float3(0.299, 0.587, 0.114));
    color.rgb = mix(float3(luminance), color.rgb, saturation);
    
    // Apply tint
    color.rgb *= tint;
    
    // Clamp to valid range
    color.rgb = clamp(color.rgb, 0.0, 1.0);
    
    return color;
}