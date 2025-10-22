#ifndef UNIVERSAL_UNIQUE_SHADOWS_INCLUDED
#define UNIVERSAL_UNIQUE_SHADOWS_INCLUDED
#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/Common.hlsl"
#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/Shadow/ShadowSamplingTent.hlsl"
#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/Common.hlsl"

#ifndef SHADER_API_GLES3
CBUFFER_START(UniqueShadows)
#endif

float4 _UniqueDepthBufferParams[2];

float4x4    _WorldToUniqueShadowMatrices[3];
float4x4    _OffsetMatrices[2];
//float4      _CascadeShadowSplitSpheres0;
//float4      _CascadeShadowSplitSpheres1;
//float4      _CascadeShadowSplitSpheres2;
//float4      _CascadeShadowSplitSpheres3;
//float4      _CascadeShadowSplitSphereRadii;
half4       _UniqueShadowmapSize; // (xy: 1/width and 1/height, zw: width and height)
half4       _UniqueShadowOffset0;
half4       _UniqueShadowOffset1;
half4       _UniqueShadowOffset2;
half4       _UniqueShadowOffset3; 
float4      _UniqueShadowParams;  // (x: shadowStrength, y: 1.0 if soft shadows, 0.0 otherwise, z: oneOverFadeDist, w: minusStartFade)

float4      _UniqueShadowBias;

float3		_CascadeUniqueShadowSpheres0; //Head Sphere
float3		_CascadeUniqueShadowSpheres1; //Body Sphere

float4      _CascadeUniqueShadowSplitSphereRadii;

float4      _UniqueMainLightShadowMap_ST;
float       _UniqueDistance;
float3      _UniqueRolePos;

float       _UseUniqueShadow;

float       _SelectCascadeOffset;

#ifndef SHADER_API_GLES3
CBUFFER_END
#endif

TEXTURE2D_SHADOW(_UniqueMainLightShadowMap);
SAMPLER_CMP(sampler_UniqueMainLightShadowMap);

float3 ApplyUniqueShadowBias(float3 positionWS, float3 normalWS, float3 lightDirection)
{
    float invNdotL = 1.0 - saturate(dot(lightDirection, normalWS));
    float scale = invNdotL * _UniqueShadowBias.y;
    // normal bias is negative since we want to apply an inset normal offset
    positionWS = lightDirection * _UniqueShadowBias.xxx + positionWS;
    positionWS = normalWS * scale.xxx + positionWS;
    return positionWS;
}

real SampleUniqueShadowmapFiltered(TEXTURE2D_SHADOW_PARAM(ShadowMap, sampler_ShadowMap), float4 shadowCoord, ShadowSamplingData samplingData)
{
    real attenuation = real(1.0);
    real fetchesWeights[9];
    real2 fetchesUV[9];
    SampleShadow_ComputeSamples_Tent_5x5(samplingData.shadowmapSize, shadowCoord.xy, fetchesWeights, fetchesUV);

    attenuation = fetchesWeights[0] * SAMPLE_TEXTURE2D_SHADOW(ShadowMap, sampler_ShadowMap, float3(fetchesUV[0].xy, shadowCoord.z))
                + fetchesWeights[1] * SAMPLE_TEXTURE2D_SHADOW(ShadowMap, sampler_ShadowMap, float3(fetchesUV[1].xy, shadowCoord.z))
                + fetchesWeights[2] * SAMPLE_TEXTURE2D_SHADOW(ShadowMap, sampler_ShadowMap, float3(fetchesUV[2].xy, shadowCoord.z))
                + fetchesWeights[3] * SAMPLE_TEXTURE2D_SHADOW(ShadowMap, sampler_ShadowMap, float3(fetchesUV[3].xy, shadowCoord.z))
                + fetchesWeights[4] * SAMPLE_TEXTURE2D_SHADOW(ShadowMap, sampler_ShadowMap, float3(fetchesUV[4].xy, shadowCoord.z))
                + fetchesWeights[5] * SAMPLE_TEXTURE2D_SHADOW(ShadowMap, sampler_ShadowMap, float3(fetchesUV[5].xy, shadowCoord.z))
                + fetchesWeights[6] * SAMPLE_TEXTURE2D_SHADOW(ShadowMap, sampler_ShadowMap, float3(fetchesUV[6].xy, shadowCoord.z))
                + fetchesWeights[7] * SAMPLE_TEXTURE2D_SHADOW(ShadowMap, sampler_ShadowMap, float3(fetchesUV[7].xy, shadowCoord.z))
                + fetchesWeights[8] * SAMPLE_TEXTURE2D_SHADOW(ShadowMap, sampler_ShadowMap, float3(fetchesUV[8].xy, shadowCoord.z));
    return attenuation;
    //return  soft5x5(TEXTURE2D_SHADOW_ARGS(ShadowMap, sampler_ShadowMap), shadowCoord, samplingData);
}
    
real SampleUniqueShadowmap(TEXTURE2D_SHADOW_PARAM(ShadowMap, sampler_ShadowMap), float4 shadowCoord, ShadowSamplingData samplingData, half4 shadowParams, bool isPerspectiveProjection = true)
{
    if (isPerspectiveProjection)
        shadowCoord.xyz /= shadowCoord.w;
    
    real attenuation = 0;
    real shadowStrength = shadowParams.x;
    
    if(shadowParams.y>0)
    {
        attenuation=SampleUniqueShadowmapFiltered(TEXTURE2D_SHADOW_ARGS(_UniqueMainLightShadowMap, sampler_UniqueMainLightShadowMap), shadowCoord, samplingData);
    }
    else
    {
        //硬阴影
        attenuation=real(SAMPLE_TEXTURE2D_SHADOW(_UniqueMainLightShadowMap, sampler_UniqueMainLightShadowMap, shadowCoord.xyz));
    }
    attenuation = LerpWhiteTo(attenuation, shadowStrength);
    return BEYOND_SHADOW_FAR(shadowCoord) ? 1.0 : attenuation;
}
    
half ComputeCascadeUniqueIndex(float3 positionWS)
{
    float3 fromCenter0 = positionWS - _CascadeUniqueShadowSpheres0.xyz;
    float3 fromCenter1 = positionWS - _CascadeUniqueShadowSpheres1.xyz;
    
    float4 distances2 =
        float4(
            dot(fromCenter0, fromCenter0) + _SelectCascadeOffset,
            dot(fromCenter1, fromCenter1),
            0,
            0);

    half4 weights = half4(distances2 < _CascadeUniqueShadowSplitSphereRadii);
    weights.yzw = saturate(weights.yzw - weights.xyz);

    return 4 - dot(weights, half4(4, 3, 2, 1));
}

float4 TransformWorldToUniqueShadowCoord(float3 positionWS)
{
    half cascadeIndex = ComputeCascadeUniqueIndex(positionWS);
    float4 shadowCoord = mul(_WorldToUniqueShadowMatrices[cascadeIndex], float4(positionWS, 1.0));
    shadowCoord.x = (shadowCoord.x + shadowCoord.w) * 0.5;
    shadowCoord.y = (shadowCoord.y + shadowCoord.w) * 0.5;
    shadowCoord.z = (shadowCoord.z + shadowCoord.w) * 0.5;

    shadowCoord = shadowCoord / shadowCoord.w;
    shadowCoord = mul(_OffsetMatrices[cascadeIndex], shadowCoord);
    return float4(shadowCoord.xyz, shadowCoord.w);
}

ShadowSamplingData GetUniqueLightShadowSamplingData()
{
    ShadowSamplingData shadowSamplingData;
    shadowSamplingData.shadowOffset0 = _UniqueShadowOffset0;
    shadowSamplingData.shadowOffset1 = _UniqueShadowOffset1;
    //shadowSamplingData.shadowOffset2 = _UniqueShadowOffset2;
    //shadowSamplingData.shadowOffset3 = _UniqueShadowOffset3;
    shadowSamplingData.shadowmapSize = _UniqueShadowmapSize;
    return shadowSamplingData;
}

half4 GetUniqueShadowParams()
{
    return _UniqueShadowParams;
}

half GetUniqueShadowFade(float3 positionWS)
{
    float3 camToPixel = positionWS - _WorldSpaceCameraPos;
    float distanceCamToPixel2 = dot(camToPixel, camToPixel);
    half fade = saturate(distanceCamToPixel2 * _UniqueShadowParams.z + _UniqueShadowParams.w);
    return fade * fade;
}

//获取阴影数据
half MainLightRealtimeUniqueShadow(float4 shadowCoord)
{
    ShadowSamplingData shadowSamplingData = GetUniqueLightShadowSamplingData();
    half4 shadowParams = GetUniqueShadowParams();
    half attenuation = SampleUniqueShadowmap(TEXTURE2D_ARGS(_UniqueMainLightShadowMap, sampler_UniqueMainLightShadowMap),
        shadowCoord,
        shadowSamplingData,
        shadowParams,
        false
    );
    return attenuation;
}
//都是自己身上的阴影 应该就不存在和烘焙阴影混合的问题了吧
half MainUniqueLightShadow(float4 shadowCoord, float3 positionWS, half4 shadowMask, half4 occlusionProbeChannels)
{
    half realtimeShadow = MainLightRealtimeUniqueShadow(shadowCoord);

#ifdef CALCULATE_BAKED_SHADOWS
    half bakedShadow = BakedShadow(shadowMask, occlusionProbeChannels);
#else
    half bakedShadow = 1.0h;
#endif

#ifdef MAIN_LIGHT_CALCULATE_SHADOWS
    half shadowFade = GetUniqueShadowFade(positionWS);
#else
    half shadowFade = 1.0h;
#endif

#if defined(_MAIN_LIGHT_SHADOWS_CASCADE) && defined(CALCULATE_BAKED_SHADOWS)
    // shadowCoord.w represents shadow cascade index
    // in case we are out of shadow cascade we need to set shadow fade to 1.0 for correct blending
    // it is needed when realtime shadows gets cut to early during fade and causes disconnect between baked shadow
    shadowFade = shadowCoord.w == 4 ? 1.0h : shadowFade;
#endif

    return MixRealtimeAndBakedShadows(realtimeShadow, bakedShadow, shadowFade);
}

Light GetUniqueMainLight(float4 shadowCoord, float3 positionWS, half4 shadowMask)
{
    Light light = GetMainLight();
    light.shadowAttenuation = MainLightRealtimeUniqueShadow(shadowCoord);
    return light;
}
    
#endif //UNIVERSAL_UNIQUE_SHADOWS_INCLUDED