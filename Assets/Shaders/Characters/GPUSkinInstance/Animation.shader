Shader "Elex/AnimationInstance"
{
    Properties
    {
        [Header(Color)]
        [Space(10)]
        _MainColor("MainColor",color) = (1,1,1,1)
        _EmissionColor("_EmissionColor",color) = (0,0,0,0)
        _MetallicColor("_MetallicColor",color) = (0,0,0,0)
        _Metallic("Metallic",Range(0,1)) = 0
        _SpecularColor("_SpecularColor",color) = (0,0,0,0)
        _Smoothness("_Smoothness",Range(0,1)) = 0
        _CubeIntensity("_CubeIntensity",Range(0,1)) = 0
        _SpecularPow("高光pow", int) = 0
        _RimColor("_RimColor",color) = (0,0,0,0)
        [Space(10)]
        [Header(Map)]
        [Space(10)]
        _MainTex("MainTex, alpha通道作为光滑度",2D) = "white"{}
        _SkinningTex("SkinningTex",2D) = "black"{}
        [HideInInspector]_CurFramIndex("_CurFramIndex", float) = 0
        [HideInInspector]_PreFramIndex("_PreFramIndex", float) = 0
        [HideInInspector]_TransProgress("_TransProgress", float) = 0
        [HideInInspector]_SkinningTexSize("_SkinningTexSize", Vector) = (128.0, 128.0, 0.0078125, 0.0078125)
 
//        [HideInInspector] _InstanceShadowDecayRate("Decay Factor (衰减因子)", Range(0.0, 1.0)) = 0.35
//    	[HideInInspector] _InstanceHorizontalPlane("Shadow Plane (阴影平面)", Range(0, 10)) = 0.01
//	    [HideInInspector] _InstanceShadowFadeParams("Fade Params (衰减参数，x,y 为 y*(1-dis)^x)", Vector) = (2.5, 0.5, 0.0, 0.0)
//    	[HideInInspector] _InstanceLightDirection("Light Direction (平面阴影光源方向)", Vector) = (0.40273, 0.83568, -0.37342, 1) 
//    	[HideInInspector] [HDR] _InstanceShadowColor("Shadow Color (阴影颜色)", Color) = (0,0,0,0.5)
    }
    
    SubShader
    {
        Tags
        {
            "RenderType" = "Opaque" "RenderPipeline" = "UniversalPipeline"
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
            #pragma target 3.0
            #pragma vertex AnimationVert
            #pragma fragment AnimationFrag
            #pragma multi_compile_instancing
            #define CUSTOM_ANIMATION_INPUT
            //#pragma enable_d3d11_debug_symbols
            
            #include "Assets/Shaders/Include/Math/AnimationInput.hlsl"
            // #include "Assets/Shaders/Include/Math/AnimationDQ.hlsl"
            // #include "Assets/Shaders/Include/HSV.hlsl"
            #include "Assets/Shaders/Include/AnimationInstancing/AnimationInstancing.hlsl"
            ENDHLSL
        }
        Pass
        {
            Name "PlannarShadow"
            Tags
            {
                "LightMode"="PlannarShadow"
            }
            Stencil
            {
                Ref 0
                Comp equal
                Pass incrWrap
                Fail keep
                ZFail keep
            }
            Cull Back
            Blend SrcAlpha OneMinusSrcAlpha
            ZWrite off
            Offset -1 , 0
            HLSLPROGRAM
            #pragma target 3.0
            #pragma vertex AnimationPlannarVert
            #pragma fragment PlannarShadowFrag
            #pragma multi_compile_instancing
            #define CUSTOM_ANIMATION_INPUT

            //#pragma enable_d3d11_debug_symbols
            #include "Assets/Shaders/Include/Math/AnimationInput.hlsl"
            #include "Assets/Shaders/Include/Shadow/PlannarShadow.hlsl"
            ENDHLSL
        }

        Pass
        {
            Name "OutLineGPUSkin"
            Tags
            {
                "LightMode"="OutLineGPUSkin"
            }
            Stencil
            {
                Ref 0
                Comp equal
                Pass incrWrap
                Fail keep
                ZFail keep
            }
            Cull Front
            Blend SrcAlpha OneMinusSrcAlpha
            ZWrite On
            Offset -1 , 0
            HLSLPROGRAM
            #pragma target 3.0
            #pragma vertex AnimationVertOutline
            #pragma fragment AnimationFragOutline
            #pragma multi_compile_instancing
            #define CUSTOM_ANIMATION_INPUT

            //#pragma enable_d3d11_debug_symbols
             #include "Assets/Shaders/Include/AnimationInstancing/AnimationInstancing.hlsl"
            #include "Assets/Shaders/Include/Math/AnimationInput.hlsl"
            #include "Assets/Shaders/Include/Shadow/PlannarShadow.hlsl"

            AnimationOutPut AnimationVertOutline(AnimationInput input)
            {
                AnimationOutPut output = (AnimationOutPut)0;

                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_TRANSFER_INSTANCE_ID(input, output);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(output);

                float4 vert = SkinDQ(input.uv1, input.uv2, input.vertex);
                float4 normal = SkinDQRotation(input.uv1, input.uv2, input.normal);

                float3 nov = mul(UNITY_MATRIX_IT_MV,normal).xyz;
                nov = mul(float4(nov,0), UNITY_MATRIX_I_P).xyz;
                //OUTLINE
                vert.xy += normalize(normal.xy) * vert.w * _InstanceOutlineWeight; //
                
                output.vertex = TransformObjectToHClip(vert.xyz);
                // output.normal = TransformObjectToWorldDir(normal.xyz);
                // output.uv = input.uv;
                // output.worldPos = TransformObjectToWorld(vert.xyz);
                output.fogCoord = ComputeFogFactor(input.vertex.z);
                return output;
            }
            
            float4 AnimationFragOutline(AnimationOutPut i) :COLOR
            {
                UNITY_SETUP_INSTANCE_ID(i);
                // float3 centerPos = UNITY_MATRIX_M._m03_m13_m23;
				            
                // float4 color = _InstanceShadowColor;
                // color.xyz = _InstanceShadowColor.xyz;
                // float2 deltaVector = i.vertex.xz - centerPos.xz;
                // float dis = deltaVector.x * deltaVector.x + deltaVector.y * deltaVector.y;
				            //
                // dis = max(dis * _InstanceShadowDecayRate, 0.01);
                // dis = 1 / dis;
                // color.w = saturate(pow(dis, _InstanceShadowFadeParams.x) * _InstanceShadowFadeParams.y) * _InstanceShadowColor.w;
				half3 color = _InstanceOutlineColor.rgb;
                color = MixFog(color, i.fogCoord);
                return half4(color, 1.0);
            }

            ENDHLSL
        }
    }

}