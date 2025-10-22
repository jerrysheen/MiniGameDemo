Shader "Universal Render Pipeline/UniqueShadowCaster"
{
    Properties
    {
        [KeywordEnum(ON,OFF)] _CUT("CUT",float) = 1
        _Cutoff("cutoff",Range(0,1)) = 1
    }
    
    HLSLINCLUDE
    
    //#ifndef URP_INPUT_INCLUDED
    //#define URP_INPUT_INCLUDED
    //

    //#endif //URP_INPUT_INCLUDED
    //
    ENDHLSL
    
    SubShader
    {    
        Pass
        {
            Name "UniqueShadowCaster"
            Tags { "LightMode" = "UniqueShadowCaster" }
            ZWrite On
            ZTest LEqual
            //ColorMask 0
            Cull[_Cull]
            
            HLSLPROGRAM
           // #pragma exclude_renderers gles gles3 glcore
            #pragma target 4.5

            //--------------------------------------
            // GPU Instancing
            #pragma multi_compile_instancing
            #pragma multi_compile _ DOTS_INSTANCING_ON

            // -------------------------------------
            // Universal Pipeline keywords
            #pragma shader_feature __ UseUniqueShadow
            

            #pragma vertex vert
            #pragma fragment fragCaster

            #include "./UniqueShadowCaster.hlsl"

            ENDHLSL
        }
    }
    
    FallBack "Hidden/Universal Render Pipeline/FallbackError"
 //   CustomEditor "URP.Editor.GlassShaderGUI"
}
