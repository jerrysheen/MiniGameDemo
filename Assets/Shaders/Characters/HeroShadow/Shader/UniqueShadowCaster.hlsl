#ifndef URP_UNIQUE_SHADOWCASTER_INCLUDED
#define URP_UNIQUE_SHADOWCASTER_INCLUDED

#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Shadows.hlsl"
#include "./UniqueShadow.hlsl"

CBUFFER_START(UnityPerMaterial)
float _OffsetDirect;
float4 _BaseMap_ST;
float _Cutoff;

float4x4 _OffsetMatrix;
CBUFFER_END

TEXTURE2D(_BaseMap);
SAMPLER(sampler_BaseMap);

struct UniqueAttributes
{
    float4 positionOS : POSITION;
    float3 normalOS   : NORMAL;
    float2 uv         : TEXCOORD0;
};

struct UniqueVaryings
{
    float4 positionCS : SV_POSITION;
    float2 uv         : TEXCOORD0;

    float3 ndcPos   : TEXCOORD1;
};

UniqueVaryings vert(UniqueAttributes input)
{
    UniqueVaryings output;
    output.uv = TRANSFORM_TEX(input.uv, _BaseMap);
    Light mainLight = GetMainLight();
    float3 positionWS = TransformObjectToWorld(input.positionOS.xyz);
    float3 normalWS = TransformObjectToWorldNormal(input.normalOS);
    output.positionCS = TransformWorldToHClip(ApplyUniqueShadowBias(positionWS, normalWS, normalize(mainLight.direction)));

#if UNITY_REVERSED_Z
    output.positionCS.z = min(output.positionCS.z, output.positionCS.w * UNITY_NEAR_CLIP_VALUE);
#else
    output.positionCS.z = max(output.positionCS.z, output.positionCS.w * UNITY_NEAR_CLIP_VALUE);
#endif

    output.ndcPos = (output.positionCS.xyz + output.positionCS.w) * 0.5;
    return output;
}
float4 fragCaster(UniqueVaryings input) : SV_Target
{
#if _ALPHATEST_ON
      float alpha = SAMPLE_TEXTURE2D(_BaseMap, sampler_BaseMap, input.uv).a;

      clip(alpha - _Cutoff);
#endif
    return float4(input.ndcPos.z, 0, 0, 0);
}


#endif