#ifndef OPTIMIZED_BUILDING_SHADOWPASS_INCLUDED
#define OPTIMIZED_BUILDING_SHADOWPASS_INCLUDED               
		
float3 _LightDirection;
float3 _LightPosition;

struct Attributes
{
    float4 positionOS : POSITION;
    float3 normalOS : NORMAL;
    float2 texcoord : TEXCOORD0;
	UNITY_VERTEX_INPUT_INSTANCE_ID
};

struct Varyings
{
    #if defined(_ALPHATEST_ON)
	    float2 uv       : TEXCOORD0;
    #endif
    float4 positionCS : SV_POSITION;
	UNITY_VERTEX_INPUT_INSTANCE_ID
};

float4 FKGetShadowPositionHClip(float4 positionOS, float3 normalOS)
{
    float3 positionWS = TransformObjectToWorld(positionOS.xyz);
    float3 normalWS = TransformObjectToWorldNormal(normalOS);
    float3 lightDirectionWS = _LightDirection;
    float4 positionCS = TransformWorldToHClip(ApplyShadowBias(positionWS, normalWS, lightDirectionWS));
    #if UNITY_REVERSED_Z
	    positionCS.z = min(positionCS.z, UNITY_NEAR_CLIP_VALUE);
    #else
        positionCS.z = max(positionCS.z, UNITY_NEAR_CLIP_VALUE);
    #endif
    return positionCS;
}

Varyings ShadowPassVertex(Attributes input)
{
    Varyings output;
    UNITY_SETUP_INSTANCE_ID(input);
    UNITY_TRANSFER_INSTANCE_ID(input, output);
    #if defined(_ALPHATEST_ON)
	    output.uv=TRANSFORM_TEX(input.texcoord,_BaseMap);
    #endif
    output.positionCS = FKGetShadowPositionHClip(input.positionOS, input.normalOS);
    return output;
}

half4 ShadowPassFragment(Varyings input) : SV_TARGET
{
    UNITY_SETUP_INSTANCE_ID(input);
    #if defined(_ALPHATEST_ON)
	    float2 uv=input.uv.xy;
	    half4 masks=SAMPLE_TEXTURE2D(_MaskTex,sampler_MaskTex,uv);
	    half alpha=masks.a*_BaseColor.a;
	    clip(alpha-_Cutoff);
    #endif
    return 0;
}

#endif














































