#ifndef ANIMATION_INSTANCING_INCLUDED
#define ANIMATION_INSTANCING_INCLUDED

#if defined(CUSTOM_ANIMATION_INPUT)
    #include "Assets/Shaders/Include/Math/AnimationInput.hlsl"
#endif

#include "Assets/Shaders/Include/Math/AnimationDQ.hlsl"
#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"

struct AnimationInput
{
    float4 vertex:POSITION;
    float4 normal:NORMAL;
    float2 uv:TEXCOORD0;
    float4 uv1:TEXCOORD3;
    float4 uv2:TEXCOORD4;
    UNITY_VERTEX_INPUT_INSTANCE_ID
};

struct AnimationOutPut
{
    float4 vertex:SV_POSITION;
    float3 normal:NORMAL;
    float2 uv:TEXCOORD0;
    float3 worldPos : TEXCOORD1;
    float2 fogCoord: TEXCOORD2;
    UNITY_VERTEX_INPUT_INSTANCE_ID
    UNITY_VERTEX_OUTPUT_STEREO
};

AnimationOutPut AnimationVert(AnimationInput input)
{
    AnimationOutPut output = (AnimationOutPut)0;

    UNITY_SETUP_INSTANCE_ID(input);
    UNITY_TRANSFER_INSTANCE_ID(input, output);
    UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(output);

    float4 vert = SkinDQ(input.uv1, input.uv2, input.vertex);
    float4 normal = SkinDQRotation(input.uv1, input.uv2, input.normal);

    output.vertex = TransformObjectToHClip(vert.xyz);
    output.normal = TransformObjectToWorldDir(normal.xyz);
    output.uv = input.uv;
    output.worldPos = TransformObjectToWorld(vert.xyz);
    return output;
}

half3 LightingSpecularLocal(half3 lightColor, float3 lightDir, float3 normal, float3 viewDir, half4 specular, half smoothness)
{
    float3 halfVec = SafeNormalize(lightDir + viewDir);
    
    half NdotH = half(max(saturate(dot(normal, halfVec)), 0.001));
    half modifier = pow(NdotH, max(_SpecularPow, 1)) * smoothness;
    half3 specularReflection = specular.rgb * modifier;
    return lightColor * specularReflection;
}

half3 LightingLambertLocal(half3 lightColor, half3 lightDir, half3 normal)
{
    half NdotL = saturate(dot(normal, lightDir));
    return lightColor * NdotL;
}

float4 AnimationFrag(AnimationOutPut input):COLOR
{
    UNITY_SETUP_INSTANCE_ID(input);
    float4 col = SAMPLE_TEXTURE2D(_MainTex, sampler_MainTex, input.uv);
    float smoothness = _Smoothness * col.a;

    half3 viewDirWS = SafeNormalize(GetWorldSpaceViewDir(input.worldPos));
    float3 normal = SafeNormalize(input.normal);
    half3 reflectVector = reflect(-viewDirWS, normal);
    
    float4 cubemap = SAMPLE_TEXTURECUBE_LOD(unity_SpecCube0, samplerunity_SpecCube0, reflectVector, (1 - smoothness) * 6);
    float3 envColor = DecodeHDREnvironment(cubemap, unity_SpecCube0_HDR) * _CubeIntensity * _Metallic * _MetallicColor;

    half3 sh = SHEvalLinearL0L1(normal, unity_SHAr, unity_SHAg, unity_SHAb) * col.rgb;
    Light light = GetMainLight();
    half3 lightDiffuseColor = LightingLambertLocal(light.color, light.direction, normal);
    //smoothness = exp2(smoothness);
    
    
    half3 lightSpecularColor = LightingSpecularLocal(light.color, light.direction, normal, viewDirWS, _SpecularColor, smoothness);

    col.rgb = lightDiffuseColor * col.rgb + lightSpecularColor + sh + envColor;
    float NdotV = saturate(dot(normal, viewDirWS));
    #ifdef _RimColor
    col.rgb += _RimColor * (pow(1.0 - NdotV, 1.5));
    #endif
    #ifdef _EmissionColor
    col.rgb += _EmissionColor;
    #endif
    return col;
}

AnimationOutPut AnimationVertNPR(AnimationInput input)
{
    AnimationOutPut output = (AnimationOutPut)0;

    UNITY_SETUP_INSTANCE_ID(input);
    UNITY_TRANSFER_INSTANCE_ID(input, output);
    UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(output);

    float4 vert = SkinDQ(input.uv1, input.uv2, input.vertex);
    float4 normal = SkinDQRotation(input.uv1, input.uv2, input.normal);

    output.vertex = TransformObjectToHClip(vert.xyz);
    output.normal = TransformObjectToWorldDir(normal.xyz);
    output.uv = input.uv;
    output.worldPos = TransformObjectToWorld(vert.xyz);

    output.fogCoord = ComputeFogFactor(vert.z);
    return output;
}

float4 AnimationFragNPR(AnimationOutPut input):COLOR
{
    UNITY_SETUP_INSTANCE_ID(input);
    float4 col = SAMPLE_TEXTURE2D(_MainTex, sampler_MainTex, input.uv);
    float smoothness = _Smoothness * col.a;

    half3 viewDirWS = SafeNormalize(GetWorldSpaceViewDir(input.worldPos));
    float3 normal = SafeNormalize(input.normal);
    half3 reflectVector = reflect(-viewDirWS, normal);
    
    // float4 cubemap = SAMPLE_TEXTURECUBE_LOD(unity_SpecCube0, samplerunity_SpecCube0, reflectVector, (1 - smoothness) * 6);
    // float3 envColor = DecodeHDREnvironment(cubemap, unity_SpecCube0_HDR) * _CubeIntensity * _Metallic * _MetallicColor;

    // half3 sh = SHEvalLinearL0L1(normal, unity_SHAr, unity_SHAg, unity_SHAb) * col.rgb;
    Light light = GetMainLight();
    // half3 lightDiffuseColor = LightingLambertLocal(light.color, light.direction, normal);
    //smoothness = exp2(smoothness);
    
    half NdotL =  dot(normal, light.direction) ;
    // half rampNdotL = GetLightingRampHero(NdotL);
    // half rampOpNdotL = GetLightingRampHero(-NdotL);
    //[-1,1] limit to [-1, 0]
    NdotL = saturate(-NdotL + _Softness) ;
    col.rgb = col.rgb * (1 - NdotL) + col.rgb * _ShadowColor * NdotL  ;

    // half3 lightSpecularColor = LightingSpecularLocal(light.color, light.direction, normal, viewDirWS, _SpecularColor, smoothness);

    // col.rgb = lightDiffuseColor * col.rgb + lightSpecularColor + sh + envColor;
    float NdotV = saturate(dot(normal, viewDirWS));
    float fresnel = ( 0.0 + _FresnelScale * pow( 1.0 - NdotV, _FresnelPower ) );
    col.rgb += ( _FresnelSwitch )?(_FresnelColor * fresnel) : (float3(0,0,0));
    col.rgb += _EmissionColor.rgb;
    col.rgb = MixFog(col.rgb, input.fogCoord.x);
    return col;
}

#endif
