Shader "Elex/ECS_AnimationInstanceLit"
{
    Properties
    {
        [Header(Color)]
        [Space(10)]
        _MainColor("MainColor",color) = (1,1,1,1)
        _Metallic("Metallic",Range(0,1)) = 0
        _MetallicColor("_MetallicColor",color) = (0,0,0,0)
        _SpecularColor("_SpecularColor",color) = (0,0,0,0)
        _Smoothness("_Smoothness",Range(0,1)) = 0
        _CubeIntensity("_CubeIntensity",Range(0,5)) = 0
        _RimColor("_RimColor",color) = (0,0,0,0)
        [Space(10)]
        [Header(Map)]
        [Space(10)]
        _MaskTex("ColorMask",2D) = "white"{}
        _MainTex("MainTex",2D) = "white"{}
        _SkinningTex("SkinningTex",2D) = "black"{}
        _CurFramIndex("_CurFramIndex", Range(0,1024)) = 1.0
        _PreFramIndex("_PreFramIndex", Range(0,1024)) = 1.0
        _TransProgress("_TransProgress", Range(0,1.0)) = 1.0
        _SkinningTexSize("_SkinningTexSize", Vector) = (128, 128, 1.0, 1.0)
                /*[HideInInspector]*/ _PlanarShadowColor("_PlanarShadowColor",color) = (0.0,0.0,0.0,0.38)
        /*[HideInInspector]*/ _ShadowFalloff("ShadowFalloff", Range(0,1.0)) = 1.0
        [HideInInspector] _UpwardShift("UpwardShift", Range(0,1.0)) = 0.0
        [HideInInspector] _HorizontalPlane("_HorizontalPlane", Range(0,1.0)) = 0.0
    }
    SubShader
    {
        Tags
        {
            "RenderType" = "Opaque" "RenderPipeline" = "UniversalPipeline" "ShaderModel"="4.5"
        }
        LOD 100
        Pass
        {
            Name "ForwardBase"
            Tags
            {
                "LightMode" = "UniversalForward"
            }
            Cull Back

            HLSLPROGRAM
            #pragma target 4.5
            #pragma vertex AnimationVert
            #pragma fragment AnimationFrag
            #pragma multi_compile_instancing
            #pragma multi_compile _ DOTS_INSTANCING_ON

            #include "Assets/Shaders/Include/Math/ECS_AnimationLitInput.hlsl"
            #include "Assets/Shaders/Include/AnimationInstancing/AnimationInstancing.hlsl"
            
            ENDHLSL
        }
        
//        Pass
//        {
//            Name "PlannarShadow"
//            Tags
//            {
//                "LightMode"="PlannarShadow"
//            }
//            Stencil
//            {
//                Ref 0
//                Comp equal
//                Pass incrWrap
//                Fail keep
//                ZFail keep
//            }
//            Cull Back
//            Blend SrcAlpha OneMinusSrcAlpha
//            ZWrite off
//            Offset -1 , 0
//            HLSLPROGRAM
//            #pragma target 4.5
//            #pragma vertex AnimationPlannarVert
//            #pragma fragment PlannarShadowFrag
//            #pragma multi_compile_instancing
//            #pragma multi_compile _ DOTS_INSTANCING_ON
//
//            #include "Assets/Shaders/Include/Math/ECS_AnimationLitInput.hlsl"
//            #include "Assets/Shaders/Include/Shadow/PlannarShadow.hlsl"
//            ENDHLSL
//        }
    }

}