#ifndef ZOMBIE_BUILDING_INCLUDED
#define ZOMBIE_BUILDING_INCLUDED             
            
CBUFFER_START(UnityPerMaterial)
    float4 _BaseMap_ST;
    half4 _BaseColor;
    half _Cutoff;
    // half _Metallic;
    // half _BumpScale;
    // half _MetallicScale;
    // half _SmoothnessScale;
    half4 _EmissionColor;
    float4 _UVAnimVec;
    // half _OcclusionStrength;
    // half4 _CubeMap_HDR;
    float _BackOpacity;
    float4 _BaseVec;
    float _IBLIntensity;
    float4 _MaskColor;
CBUFFER_END
TEXTURE2D(_BaseMap);            SAMPLER(sampler_BaseMap);
// TEXTURE2D(_MaskTex);            SAMPLER(sampler_MaskTex);
TEXTURE2D(_EmissionMap);        SAMPLER(sampler_EmissionMap);
TEXTURECUBE(_CubeMap);          SAMPLER(sampler_CubeMap);
			
#endif














































