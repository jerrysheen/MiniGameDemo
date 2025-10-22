//FK
Shader "Elex/Zombie/Building_2d"
{
    Properties
    {
//    	[Toggle(_METAL)]_Metal("Metal",Float)=0
        [MainTexture]_BaseMap("Base Map : Albedo(RGB) Occlusion(A)", 2D)="white"{}
//        [NoScaleOffset]_MaskTex("Mask Texture : Normal(RG) Smoothness(B) Metallic/Alpha(A)",2D)="linearGrey"{}
        [MainColor]_BaseColor("Base Color (RGBA)", Color)=(1,1,1,1)
    	 _Saturation("饱和度控制",  Range(0,1)) = 1
//        [OptimizedBuilding(_METAL,_TRANSPARENT,_ALPHATEST_ON)]_Metallic("Metallic",Range(0,1))=1
//        [Toggle(_ADJUSTMENT)]_Adjustment("Adjustment",Float)=0
//        [ShowProperty(_ADJUSTMENT)]_BumpScale("Bump Scale",Float)=1
//        [OptimizedBuilding(_METAL,_TRANSPARENT,_ALPHATEST_ON,_ADJUSTMENT)]_MetallicScale("Metallic Scale", Range(0,1))=1
//        [ShowProperty(_ADJUSTMENT)]_SmoothnessScale("Smoothness Scale", Range(0,1))=1
////        [ShowProperty(_ADJUSTMENT)]_OcclusionStrength("Occlusion Strength", Range(0,1))=1
        [HideInInspector][KeywordEnum(NONE,VERTEX,UV0,UV1,UV2)]_Emission("Emission",Float)=0
//        [ShowProperty(_EMISSION_VERTEX,_EMISSION_UV0,_EMISSION_UV1,_EMISSION_UV2)][HDR]_EmissionColor("Emission Color (RGB)", Color)=(0,0,0)
//        [ShowProperty(_EMISSION_UV0,_EMISSION_UV1,_EMISSION_UV2)][NoScaleOffset]_EmissionMap("Emission Map (RGB)", 2D)="white"{}
//    	[ShowProperty(_EMISSION_UV0,_EMISSION_UV1,_EMISSION_UV2)]_UVAnimVec ("UVAnimVec",vector)=(0,1,0,0)
//        [Space(20)]
//        [Toggle(_TRANSPARENT)]_Transparent("Transparent", Float)=1
//    	 [Toggle(_ADJUSTMENT)]_Adjustment("Adjustment",Float)=0
//    	[ShowProperty(_TRANSPARENT)]_BackOpacity("Back Opacity", Range(0,1))=0.5
//        [Toggle(_ALPHATEST_ON)]_AlphaClip("Alpha Clip", Float)=0
//    	[ShowProperty(_ALPHATEST_ON)]_Cutoff("Cutoff", Range(0,1))=0.5
    	
//    	[Space(20)]
//    	[Toggle(_CUSTOM_CUBE)]CustomCube("CUSTOM_CUBE",Float) = 0
//    	[ShowProperty(_CUSTOM_CUBE)]_CubeMap ("Reflection Cube", CUBE) = "" {}
//        [ShowProperty(_CUSTOM_CUBE)]_BaseVec ("BaseVec",vector)=(0,1,0,0)
//    	[ShowProperty(_CUSTOM_CUBE)]_IBLIntensity("IBL Intensity",  Range(0,1)) = 1
    	[Space(20)]
        [Enum(UnityEngine.Rendering.CullMode)]_Cull("Cull", Float)=2
        [ToggleUI]_ZWrite("ZWrite", Float)=0
//        [ToggleOff]_Receive_Shadows("Receive Shadows",Float)=1   //Flame has modified shadows.hlsl MainLightRealtimeShadow
        [HideInInspector][Enum(UnityEngine.Rendering.BlendMode)]_SrcBlend("Src Blend", Float)=1
        [HideInInspector][Enum(UnityEngine.Rendering.BlendMode)]_DstBlend("Dst Blend", Float)=0
        [Enum(UnityEngine.Rendering.BlendMode)]_SrcBlendAlpha("Src Blend Alpha", Float)=1
        [Enum(UnityEngine.Rendering.BlendMode)]_DstBlendAlpha("Dst Blend Alpha", Float)=0
    	
    	//used for edgeMask pass
		[HideInInspector] _MaskColor("Mask Color", Color) = (1, 1, 1, 1)
    }
    
    SubShader
    {
    	LOD 100
        Tags{
        	"RenderType" = "Transparent"
        	"Queue" = "Transparent-10"
        	"RenderPipeline"="UniversalPipeline" 
             "UniversalMaterialType"="Lit"
        	"IgnoreProjector"="True"}
        Pass
        {
            Name "ForwardLit"
            Tags{"LightMode"="UniversalForward"}
//           	Blend[_SrcBlend][_DstBlend], [_SrcBlendAlpha][_DstBlendAlpha]
//           	Blend[_SrcAlpha ][_OneMinusSrcAlpha]
		    Blend [_SrcBlend][_DstBlend], [_SrcBlendAlpha][_DstBlendAlpha]
           	ZWrite[_ZWrite]
            Cull[_Cull]
            
            HLSLPROGRAM
			#pragma multi_compile _ FOG_LINEAR
            #pragma vertex LitPassVertex
            #pragma fragment LitPassFragment
            // #pragma shader_feature_local_fragment _TRANSPARENT
			// #pragma shader_feature_local_fragment _ALPHATEST_ON

			#pragma multi_compile_instancing
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
   //          #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
   // #include "../Include/ZombieBuildingInput.hlsl"
			#include "../Include/ZombieLighting.hlsl"
			// #include "../Include/OptimizedHLSL.hlsl"
            // #include "../Include/Math/Matrix.hlsl"
			CBUFFER_START(UnityPerMaterial)
			    float4 _BaseMap_ST;
			    half4 _BaseColor;
				half _Saturation;
			    // half _Cutoff;
			CBUFFER_END
						
			TEXTURE2D(_BaseMap);            SAMPLER(sampler_BaseMap);

			
            struct Attributes
			{
			    float4 positionOS       : POSITION;
			    half4 color             : COLOR;
			    float2 texcoord         : TEXCOORD0;
			    UNITY_VERTEX_INPUT_INSTANCE_ID
			};

            struct Varyings
			{
			    float4 uv                     : TEXCOORD0;
				float3 positionWS             : TEXCOORD1;
    			half fogFactor					  : TEXCOORD4;
				float4 positionCS             : SV_POSITION;
			    UNITY_VERTEX_INPUT_INSTANCE_ID
			}; 
			
            Varyings LitPassVertex(Attributes input)
			{
			    Varyings output=(Varyings)0;
			    UNITY_SETUP_INSTANCE_ID(input);
			    UNITY_TRANSFER_INSTANCE_ID(input,output);
            	output.uv.xy = input.texcoord;
				float3 positionWS=mul(UNITY_MATRIX_M,float4(input.positionOS.xyz,1)).xyz;
            	output.positionWS.xyz=positionWS;
				float4 positionCS=mul(UNITY_MATRIX_VP,float4(positionWS,1));
			    output.positionCS=positionCS;
            	output.fogFactor = ComputeFogFactor( positionCS.z );
            	
			    return output;
			}
			
			half4 LitPassFragment(Varyings input) : SV_Target
			{
			    UNITY_SETUP_INSTANCE_ID(input);
			    float2 uv = input.uv.xy;
				half4 baseColor = SAMPLE_TEXTURE2D(_BaseMap, sampler_BaseMap, uv);
				half3 albedo = baseColor.rgb * _BaseColor.rgb;
			    half3 color=0;
			 
				color.rgb = albedo;
				//saturation logic
				float lum = luminance(color.rgb);
				color.rgb = lerp(float3(lum,lum,lum), color.rgb, _Saturation);
				color.rgb = MixFog(color.rgb, input.fogFactor);
			    return half4(color,baseColor.a);
			}
            ENDHLSL
        }
        
    }
    
    CustomEditor "UnityEditor.OptimizedBuildingShaderGUI"
}














































