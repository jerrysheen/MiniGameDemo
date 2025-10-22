#ifndef ZOMBIE_BUILDING_INCLUDED
#define ZOMBIE_BUILDING_INCLUDED             
            
CBUFFER_START(UnityPerMaterial)
float4 _BaseMap_ST;
float4 _FresnelColor;
float4 _BaseColor;
// float4 _Normal_ST;
float4 _EmissionColor;
float4 _ShadowColor;
// float3 _CustomLitDir;
float _FresnelScale;
float _FresnelPower;
float _FresnelBlend;
// float _RouValue;
float4 _UVSpeed;
// float _RimPower;
// half _Alpha;
half _FresnelSwitch;
half _UVAnimation;
half _Softness;
// half _CustomLitDirSwitch;
CBUFFER_END

TEXTURE2D(_BaseMap);       SAMPLER(sampler_BaseMap);
// TEXTURE2D(_Normal);       SAMPLER(sampler_Normal);
// TEXTURE2D(_EmissionMap);       SAMPLER(sampler_EmissionMap);

#endif