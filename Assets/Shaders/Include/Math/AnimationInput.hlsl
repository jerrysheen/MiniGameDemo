#ifndef ANIMATION_INPUT
#define ANIMATION_INPUT

#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"

CBUFFER_START(UnityPerMaterial)
    float4 _SkinningTexSize;
    float4 _MetallicColor;
    float4 _SpecularColor;
    int _SpecularPow;
    float _Metallic;
    float _Smoothness;
    float _CubeIntensity;
    float4 _OutColor;
    float4 _ShadowColor;
    float _EdgeWidth;//("勾边宽度",  FLoat) = 0.3;
    float4 _FresnelColor;
    float _FresnelSwitch;
    float _FresnelScale;
    float _FresnelPower;
    // float _FresnelPow;
    float _Softness;
    //float _Stencil;
CBUFFER_END


UNITY_INSTANCING_BUFFER_START(Props)
    UNITY_DEFINE_INSTANCED_PROP(float, _CurFramIndex)
    UNITY_DEFINE_INSTANCED_PROP(float, _PreFramIndex)
    UNITY_DEFINE_INSTANCED_PROP(float, _TransProgress)
    UNITY_DEFINE_INSTANCED_PROP(float4, _RimColor)
    UNITY_DEFINE_INSTANCED_PROP(float4, _EmissionColor)
UNITY_INSTANCING_BUFFER_END(Props)

#define _CurFramIndex UNITY_ACCESS_INSTANCED_PROP(Props, _CurFramIndex)
#define _PreFramIndex UNITY_ACCESS_INSTANCED_PROP(Props, _PreFramIndex)
#define _TransProgress UNITY_ACCESS_INSTANCED_PROP(Props, _TransProgress)
#define _RimColor UNITY_ACCESS_INSTANCED_PROP(Props, _RimColor)
#define _EmissionColor UNITY_ACCESS_INSTANCED_PROP(Props, _EmissionColor)

float _InstanceShadowDecayRate;
float _InstanceHorizontalPlane;
float4 _InstanceShadowFadeParams;
float4 _InstanceLightDirection;
float4 _InstanceShadowColor;
float4 _InstanceOutlineColor;
float _InstanceOutlineWeight;
float _OutlineMaxWidth;
uniform sampler2D _SkinningTex;

TEXTURE2D(_MainTex);
SAMPLER(sampler_MainTex);

#endif