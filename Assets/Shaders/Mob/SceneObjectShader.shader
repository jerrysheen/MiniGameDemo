// Shader targeted for low end devices. Single Pass Forward Rendering.
Shader "Elex/Mob/SceneObjectShader"
{
    // Keep properties of StandardSpecular shader for upgrade reasons.
    Properties
    {
        [Toggle(_BASEALPHA_AS_ROUGHNESS)]_BASEALPHA_AS_ROUGHNESS("color alpha as roughness", Float) = 0
        [MainTexture] _BaseMap("Base Map (RGB) Smoothness / Alpha (A)", 2D) = "white" {}
        [MainColor]   _BaseColor("Base Color", Color) = (1, 1, 1, 1)
        _BaseColorWeight("BaseColorWeight", Range(0.0, 1.0)) = 1.0
        
        _ReflectionsColor("Reflection Color", Color) = (0.5, 0.5, 0.5, 0.5)
        _ReflectionsWeight("Reflection Weight", Float) = 1.0
        _ReflectionOR("Reflection OR", Float) = 2.0
        
        _Mettallic("Metalness", Range(0, 1)) = 0.0
        _ReflectionRoughness("Reflection Roughness", Range(0, 1)) = 0.0

        [Toggle(_NORMALMAP)]_NORMALMAP("use normal map", Float) = 0
        [HideInInspector] _BumpScale("Scale", Float) = 1.0
        [NoScaleOffset] _BumpMap("Normal Map", 2D) = "bump" {}
        
    }

    SubShader
    {
        Tags
        {
            "RenderType" = "Opaque"
            "RenderPipeline" = "UniversalPipeline"
            "UniversalMaterialType" = "SimpleLit"
            "IgnoreProjector" = "True"
        }
        LOD 300

        Pass
        {
            Name "ForwardLit"
            Tags
            {
                "LightMode" = "UniversalForward"
            }

            // -------------------------------------
            // Render State Commands
            // Use same blending / depth states as Standard shader
            Blend srcalpha oneminussrcalpha
            ZWrite On
            Cull back

            HLSLPROGRAM
            #pragma target 2.0

            // -------------------------------------
            // Shader Stages
            #pragma vertex LitPassVertex
            #pragma fragment LitPassFragment

            // -------------------------------------
            // Material Keywords
            #pragma shader_feature_local _NORMALMAP
            #pragma shader_feature_local_fragment _BASEALPHA_AS_ROUGHNESS

            // -------------------------------------
            // Universal Pipeline keywords
            #pragma multi_compile _ EVALUATE_SH_MIXED
            
            // -------------------------------------
            // Unity defined keywords
            #pragma multi_compile_fog

            //--------------------------------------
            // GPU Instancing
            #pragma multi_compile_instancing

            //--------------------------------------
            // Defines
            #define BUMP_SCALE_NOT_SUPPORTED 1
            #define _SPECULAR_SETUP 1
            #define _ENVIRONMENTREFLECTIONS_OFF
            #define RECIEVE_REALTIME_SHADOWS 1  
            
            // -------------------------------------
            // Includes
            #include "./SceneObjectInput.hlsl"
            #include "./SceneObjectForwardPass.hlsl"
            ENDHLSL
        }

        Pass
        {
            Name "ShadowCaster"
            Tags
            {
                "LightMode" = "ShadowCaster"
            }

            // -------------------------------------
            // Render State Commands
            ZWrite On
            ZTest LEqual
            ColorMask 0
            Cull Back

            HLSLPROGRAM
            #pragma target 2.0

            // -------------------------------------
            // Shader Stages
            #pragma vertex ShadowPassVertex
            #pragma fragment ShadowPassFragment
            

            //--------------------------------------
            // GPU Instancing
            #pragma multi_compile_instancing
            

            // -------------------------------------
            // Includes
            #include "Packages/com.unity.render-pipelines.universal/Shaders/SimpleLitInput.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/Shaders/ShadowCasterPass.hlsl"
            ENDHLSL
        }

    }

    Fallback  "Hidden/Universal Render Pipeline/FallbackError"
}
