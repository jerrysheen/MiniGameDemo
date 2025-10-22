Shader "Elex/Zombie/AnimationInstance"
{
    Properties
    {
        [Header(Color)]
        [Space(10)]
        _MainColor("MainColor",color) = (1,1,1,1)
        _Softness("柔和度", Range(-1,1)) = 0
	
//		_Alpha("Alpha",Range(0,1))=1
//		_Normal("Normal", 2D) = "bump" {}
		[space(10)]
		[Toggle]_FresnelSwitch("FresnelSwitch", Float) = 0
		[HDR]_FresnelColor("FresnelColor", Color) = (0.1452894,0,1,0)
		_FresnelScale("FresnelScale", Range( 0 , 2)) = 1
		_FresnelPower("FresnelPower", Range( 0 , 10)) = 3
        
        _EmissionColor("_EmissionColor",color) = (0,0,0,0)
//        _MetallicColor("_MetallicColor",color) = (0,0,0,0)
//        _Metallic("Metallic",Range(0,1)) = 0
//        _SpecularColor("_SpecularColor",color) = (0,0,0,0)
//        _Smoothness("_Smoothness",Range(0,1)) = 0
//        _CubeIntensity("_CubeIntensity",Range(0,1)) = 0
//        _SpecularPow("高光pow", int) = 0
        _RimColor("_RimColor",color) = (0,0,0,0)
        [HDR] _ShadowColor("Shadow Color", Color) = (0,0,0)
        [Space(10)]
        [Header(Map)]
        [Space(10)]
        _MainTex("MainTex, alpha通道作为光滑度",2D) = "white"{}
        _SkinningTex("SkinningTex",2D) = "black"{}
        [HideInInspector]_CurFramIndex("_CurFramIndex", float) = 0
        [HideInInspector]_PreFramIndex("_PreFramIndex", float) = 0
        [HideInInspector]_TransProgress("_TransProgress", float) = 0
        [HideInInspector]_SkinningTexSize("_SkinningTexSize", Vector) = (128.0, 128.0, 0.0078125, 0.0078125)
 
        //used for edgeMask pass
		[HideInInspector] _MaskColor("Mask Color", Color) = (1, 1, 1, 1)
		
		[Space(20)]
//		[Toggle]_OutLine("勾边pass", FLoat) = 0
		_OutColor("勾边颜色", Color) = (0, 0, 0, 1)
		_EdgeWidth("勾边宽度",  FLoat) = 0.3
		_Stencil("模板优先级",  int) = 2
//		_MaxEdgeWidth("勾边最大宽度",  FLoat) = 50
		[Toggle(_SCREENSPACE_FIX)]_ScreenSpaceFix("屏幕空间修正（远近一样粗）", FLoat) = 0
        
//      [HideInInspector] _InstanceShadowDecayRate("Decay Factor (衰减因子)", Range(0.0, 1.0)) = 0.35
//    	[HideInInspector] _InstanceHorizontalPlane("Shadow Plane (阴影平面)", Range(0, 10)) = 0.01
//	    [HideInInspector] _InstanceShadowFadeParams("Fade Params (衰减参数，x,y 为 y*(1-dis)^x)", Vector) = (2.5, 0.5, 0.0, 0.0)
//    	[HideInInspector] _InstanceLightDirection("Light Direction (平面阴影光源方向)", Vector) = (0.40273, 0.83568, -0.37342, 1) 
//    	[HideInInspector] [HDR] _InstanceShadowColor("Shadow Color (阴影颜色)", Color) = (0,0,0,0.5)
    }
    
    SubShader
    {
        Tags
        {
            "RenderType" = "Opaque+2"
        }
        LOD 100
        Pass
        {
            Name "ForwardBase"
            Tags
            {
                //"LightMode" = "UniversalForward"
            }
            Cull Back

            HLSLPROGRAM
            #pragma target 3.0
            #pragma vertex AnimationVertNPR
            #pragma fragment AnimationFragNPR
            #pragma multi_compile_instancing
            #define CUSTOM_ANIMATION_INPUT
            //#pragma enable_d3d11_debug_symbols
            
            #include "Assets/Shaders/Include/Math/AnimationInput.hlsl"
            // #include "Assets/Shaders/Include/Math/AnimationDQ.hlsl"
            // #include "Assets/Shaders/Include/HSV.hlsl"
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
//            #pragma target 3.0
//            #pragma vertex AnimationPlannarVert
//            #pragma fragment PlannarShadowFrag
//            #pragma multi_compile_instancing
//            #define CUSTOM_ANIMATION_INPUT
//
//            //#pragma enable_d3d11_debug_symbols
//            #include "Assets/Shaders/Include/Math/AnimationInput.hlsl"
//            #include "Assets/Shaders/Include/Shadow/PlannarShadow.hlsl"
//            ENDHLSL
//        }
//
//        Pass
//        {
//            Name "OutLine"
//            Tags
//            {
//                "LightMode"="OutLine"
//            }
//           	Stencil {
//                Ref [_Stencil]
//                Comp NotEqual // 不相等才通过，那么相等的都会被pass，所以着色区域不会做任何渲染，因为前面着色区域Ref都是2
//                Pass Keep     // Stencil Buffer默认值是0，所以其他地方就保留啦
//			}
//            Cull Front
//            Blend SrcAlpha OneMinusSrcAlpha
//            ZWrite On
//            Offset -1 , 0
//            HLSLPROGRAM
//            #pragma target 3.0
//            #pragma vertex AnimationVertOutline
//            #pragma fragment AnimationFragOutline
//            #pragma multi_compile_instancing
//            #define CUSTOM_ANIMATION_INPUT
//
//            //#pragma enable_d3d11_debug_symbols
//            #include "Assets/Shaders/Include/Math/AnimationInput.hlsl"
//            #include "Assets/Shaders/Include/AnimationInstancing/AnimationInstancing.hlsl"
//         
//            #include "Assets/Shaders/Include/Shadow/PlannarShadow.hlsl"
//
//            AnimationOutPut AnimationVertOutline(AnimationInput input)
//            {
//                AnimationOutPut output = (AnimationOutPut)0;
//
//                UNITY_SETUP_INSTANCE_ID(input);
//                UNITY_TRANSFER_INSTANCE_ID(input, output);
//                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(output);
//
//                float4 vert = SkinDQ(input.uv1, input.uv2, input.vertex);
//                float4 normal = SkinDQRotation(input.uv1, input.uv2, input.normal);
//
//                float3 nov = mul(UNITY_MATRIX_IT_MV,normal).xyz;
//                nov = mul(float4(nov,0), UNITY_MATRIX_I_P).xyz;
//                //OUTLINE
//                float width = min(_EdgeWidth, _OutlineMaxWidth);
//                #if _SCREENSPACE_FIX
//	                float3 nov = mul(UNITY_MATRIX_IT_MV,float4(normal.xyz,0)).xyz;
//            		nov = mul(float4(normalize(nov),0), UNITY_MATRIX_I_P).xyz;
//            		float ctrlCSw = output.vert.w;// clamp(output.vertex.w,0,80); 
//	                vert.xy += normalize(nov.xy) * 0.01 * ctrlCSw * width; //
//            	#else
////					VertexPositionInputs vertexInput = GetVertexPositionInputs(vert.xyz + normalize(normal.xyz) * 0.3 * width);
////	                output.vertex = vertexInput.positionCS;
//                    vert.xyz += + normalize(normal.xyz) * 0.3 * width;
//            	#endif
//                
//
//                output.vertex = TransformObjectToHClip(vert.xyz);
//                output.normal = TransformObjectToWorldDir(normal.xyz);
//                output.uv = input.uv;
//                output.worldPos = TransformObjectToWorld(vert.xyz);
//                
//                // output.normal = TransformObjectToWorldDir(normal.xyz);
//                // output.uv = input.uv;
//                // output.worldPos = TransformObjectToWorld(vert.xyz);
//                output.fogCoord = ComputeFogFactor(input.vertex.z);
//                return output;
//            }
//            
//            float4 AnimationFragOutline(AnimationOutPut i) :COLOR
//            {
//                UNITY_SETUP_INSTANCE_ID(i);
//                // float3 centerPos = UNITY_MATRIX_M._m03_m13_m23;
//				            
//                // float4 color = _InstanceShadowColor;
//                // color.xyz = _InstanceShadowColor.xyz;
//                // float2 deltaVector = i.vertex.xz - centerPos.xz;
//                // float dis = deltaVector.x * deltaVector.x + deltaVector.y * deltaVector.y;
//				            //
//                // dis = max(dis * _InstanceShadowDecayRate, 0.01);
//                // dis = 1 / dis;
//                // color.w = saturate(pow(dis, _InstanceShadowFadeParams.x) * _InstanceShadowFadeParams.y) * _InstanceShadowColor.w;
//                half3 color = _OutColor.rgb;
//                color = MixFog(color, i.fogCoord);
//                return half4(color, 1.0);
//            }
//
//            ENDHLSL
//        }
//
//        Pass
//        {
//            Name "EdgeMask"
//            Tags{"LightMode" = "EdgeMask"}
//
//            ZWrite On
//            Cull[_Cull]
//
//            HLSLPROGRAM
//            // Required to compile gles 2.0 with standard srp library
//            #pragma target 2.0
//
//            #pragma vertex vert
//            #pragma fragment frag
//			#pragma multi_compile_instancing
//            #define CUSTOM_ANIMATION_INPUT
//
//            // #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
//            #include "Assets/Shaders/Include/AnimationInstancing/AnimationInstancing.hlsl"
//            #include "Assets/Shaders/Include/Math/AnimationInput.hlsl"
//            // #include "Assets/Shaders/Include/Shadow/PlannarShadow.hlsl"
//   //          CBUFFER_START(UnityPerMaterial)
//   //          float4 _MaskColor;
//			// CBUFFER_END
//            
//    //         struct Attributes
//    //         {
//    //             float4 positionOS : POSITION;
//				// float3 normalOS : NORMAL;
//    //         };
//    //
//    //         struct Varyings
//    //         {
//    //             float4 vertex : SV_POSITION;
//    //         };
//
//            AnimationOutPut vert(AnimationInput input)
//            {
//            	AnimationOutPut output = (AnimationOutPut)0;
//            	
//            	UNITY_SETUP_INSTANCE_ID(input);
//				UNITY_TRANSFER_INSTANCE_ID(input, output);
//            	UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(output);
//            	
//                
//				float4 vert = SkinDQ(input.uv1, input.uv2, input.vertex);
//                float4 normal = SkinDQRotation(input.uv1, input.uv2, input.normal);
//
//                float3 nov = mul(UNITY_MATRIX_IT_MV,normal).xyz;
//                nov = mul(float4(nov,0), UNITY_MATRIX_I_P).xyz;
//                //OUTLINE
//                float width = min(_EdgeWidth, _OutlineMaxWidth);
////                 #if _SCREENSPACE_FIX
//// 	                float3 nov = mul(UNITY_MATRIX_IT_MV,float4(normal.xyz,0)).xyz;
////             		nov = mul(float4(normalize(nov),0), UNITY_MATRIX_I_P).xyz;
////             		float ctrlCSw = output.vert.w;// clamp(output.vertex.w,0,80); 
//// 	                vert.xy += normalize(nov.xy) * 0.01 * ctrlCSw * width; //
////             	#else
//// //					VertexPositionInputs vertexInput = GetVertexPositionInputs(vert.xyz + normalize(normal.xyz) * 0.3 * width);
//// //	                output.vertex = vertexInput.positionCS;
////                     vert.xyz += + normalize(normal.xyz) * 0.3 * width;
////             	#endif
//            	
//                output.vertex = TransformObjectToHClip(vert.xyz);
//                return output;
//            }
//
//            float4 frag(AnimationOutPut input) : SV_Target
//            {
//            	UNITY_SETUP_INSTANCE_ID(input);
//                return float4(1,0,0,0);
//            }
//
//            ENDHLSL
//        }
    }

}