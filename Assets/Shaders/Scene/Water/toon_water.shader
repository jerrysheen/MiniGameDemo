Shader "Custom/toon_water"
{
    Properties
    {
//        [Toggle(_SSS)]_Sss("SSS",Float)=0
//        [Toggle(_REFRACTION)]_Refraction("Refraction",Float)=0
//        [Toggle(_REFLECTION)]_Reflection("Reflection",Float)=0
//        [Toggle(_PBR_SPECULAR)]_PBR_Specular("PBR Specular",Float)=0
//        
        [HideInInspector]_Foam_Distort_Noise("foam distort noise",2D) = "white"{}
    }
    SubShader
    {
        Tags {
            "RenderPipeline" = "UniversalPipeline" "RenderType"="Transparent" "Queue"="Transparent"
        }
        LOD 500
        Pass
        {
            Name "ForwardLit"
             Tags
            {
                "LightMode" = "UniversalForward"
            }
            
            Blend SrcAlpha OneMinusSrcAlpha
             
            HLSLPROGRAM
            // #pragma shader_feature _SMOOTHNESS_ONEMINUS
            // #pragma enable_d3d11_debug_symbols
           
            #pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE _MAIN_LIGHT_SHADOWS_SCREEN
            // #pragma multi_compile _ _ADDITIONAL_LIGHTS_VERTEX _ADDITIONAL_LIGHTS
            // #pragma multi_compile _ _ADDITIONAL_LIGHT_SHADOWS
            //#pragma multi_compile_fragment _ _SHADOWS_SOFT
            #pragma multi_compile_fog
            #pragma vertex vert
            #pragma fragment frag
            #include "Assets/Shaders/Scene/Water/toon_water_common.hlsl"
            
            ENDHLSL
        }
    }
    
}
