#ifndef SCENE_OBJECT_INPUT_INCLUDED
#define SCENE_OBJECT_INPUT_INCLUDED

#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/SurfaceData.hlsl"
#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/Packing.hlsl"
#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/CommonMaterial.hlsl"

CBUFFER_START(UnityPerMaterial)
    float4 _BaseMap_ST;
    half4 _BaseColor;
    half4 _ReflectionsColor;
    half _BaseColorWeight;
    half _ReflectionsWeight;
    half _ReflectionOR;
    half _Mettallic;
    half _ReflectionRoughness;
CBUFFER_END

#ifdef UNITY_DOTS_INSTANCING_ENABLED
    UNITY_DOTS_INSTANCING_START(MaterialPropertyMetadata)
        UNITY_DOTS_INSTANCED_PROP(float4, _BaseColor)
        UNITY_DOTS_INSTANCED_PROP(float4, _ReflectionsColor)
        UNITY_DOTS_INSTANCED_PROP(float , _BaseColorWeight)
        UNITY_DOTS_INSTANCED_PROP(float , _ReflectionsWeight)
        UNITY_DOTS_INSTANCED_PROP(float , _ReflectionOR)
        UNITY_DOTS_INSTANCED_PROP(float , _Mettallic)
        UNITY_DOTS_INSTANCED_PROP(float , _ReflectionRoughness)
    UNITY_DOTS_INSTANCING_END(MaterialPropertyMetadata)

    #define _BaseColor          UNITY_ACCESS_DOTS_INSTANCED_PROP_WITH_DEFAULT(float4 , _BaseColor)
    #define _ReflectionsColor          UNITY_ACCESS_DOTS_INSTANCED_PROP_WITH_DEFAULT(float4 , _ReflectionsColor)
    #define _BaseColorWeight             UNITY_ACCESS_DOTS_INSTANCED_PROP_WITH_DEFAULT(float  , _BaseColorWeight)
    #define _ReflectionsWeight            UNITY_ACCESS_DOTS_INSTANCED_PROP_WITH_DEFAULT(float  , _ReflectionsWeight)
    #define _ReflectionOR            UNITY_ACCESS_DOTS_INSTANCED_PROP_WITH_DEFAULT(float  , _ReflectionOR)
    #define _Mettallic            UNITY_ACCESS_DOTS_INSTANCED_PROP_WITH_DEFAULT(float  , _Mettallic)
    #define _ReflectionRoughness            UNITY_ACCESS_DOTS_INSTANCED_PROP_WITH_DEFAULT(float  , _ReflectionRoughness)
#endif

TEXTURE2D(_BaseMap); SAMPLER(sampler_BaseMap);
float4 _BaseMap_TexelSize;
TEXTURE2D(_BumpMap); SAMPLER(sampler_BumpMap);

#endif