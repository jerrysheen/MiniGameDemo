//FK
Shader "Elex/Zombie/Depth_Fog"
{
    Properties
    {
    	
        [MainTexture]_BaseMap("Mask Map", 2D)="white"{}
        [MainColor]_BaseColor("Base Color (RGBA)", Color)=(1,1,1,1)
        
    	[HideInInspector][KeywordEnum(NONE,VERTEX,UV0,UV1,UV2)]_Emission("Emission",Float)=0
        _max_visibility("最大视觉深度", Range(0,100))=50
    	_power("衰减速率", Range(0.1,20)) = 1
    	[Space(20)]
    	[Enum(UnityEngine.Rendering.CullMode)]_Cull("Cull", Float)=2
        [ToggleUI]_ZWrite("ZWrite", Float)=0
//    	[Enum(UnityEngine.Rendering.BlendMode)]_SrcBlend("Src Blend", Float)=1
//        [Enum(UnityEngine.Rendering.BlendMode)]_DstBlend("Dst Blend", Float)=0
        [Enum(UnityEngine.Rendering.BlendMode)]_SrcBlendAlpha("Src Blend Alpha", Float)=1
        [Enum(UnityEngine.Rendering.BlendMode)]_DstBlendAlpha("Dst Blend Alpha", Float)=0
    	
    }
    
    SubShader
    {
    	LOD 100
    	
        Tags{
        	"RenderType" = "Transparent"
        	"Queue" = "Transparent-10"
        	"RenderPipeline"="UniversalPipeline" 
             "UniversalMaterialType"="Lit"
        	"IgnoreProjector"="True"
        }
        
        Pass
        {
            Name "ForwardLit"
            Tags{"LightMode"="UniversalForward"}

            Blend [_SrcBlendAlpha][_DstBlendAlpha]
           	ZWrite[_ZWrite]
            Cull[_Cull]
            
            HLSLPROGRAM
			#pragma multi_compile _ FOG_LINEAR

            #pragma vertex LitPassVertex
            #pragma fragment LitPassFragment

			// #pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
            #define EVALUATE_SH_VERTEX
            // #pragma multi_compile _ LIGHTMAP_SHADOW_MIXING
            // #pragma multi_compile _ LIGHTMAP_ON
            // #pragma multi_compile _ SHADOWS_SHADOWMASK
//			#pragma shader_feature_local _RECEIVE_SHADOWS_OFF      //Flame has modified shadows.hlsl MainLightRealtimeShadow
			#if !defined(SHADOWS_SHADOWMASK)
				#define RECIEVE_REALTIME_SHADOWS 1
			#endif
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
			#include "../Include/OptimizedHLSL.hlsl"

			CBUFFER_START(UnityPerMaterial)
				float4 _BaseColor;
				float4 _BaseMap_ST;
				float4 _BaseMap_TexelSize;
				float4 _CameraDepthTexture_TexelSize;
				float _power;
				float _max_visibility;
			CBUFFER_END
		
			TEXTURE2D(_BaseMap);
            TEXTURE2D(_CameraDepthTexture);
            SAMPLER(sampler_BaseMap);
            SAMPLER(sampler_CameraDepthTexture);

            struct Attributes
			{
			    float4 positionOS       : POSITION;
			    float3 normalOS         : NORMAL;
			    float4 tangentOS        : TANGENT;
			    half4 color             : COLOR;
			    float2 texcoord         : TEXCOORD0;
			    float2 texcoord1        : TEXCOORD1;
			    float2 texcoord2        : TEXCOORD2;
			};

            struct Varyings
			{
			    float4 uv                     : TEXCOORD0;
				float3 positionWS             : TEXCOORD1;
				half3 normalWS                : TEXCOORD2;
            	half fogFactor					  : TEXCOORD4;
			    float4 positionCS             : SV_POSITION;
			}; 
			
            Varyings LitPassVertex(Attributes input)
			{
			    Varyings output=(Varyings)0;
				float3 positionWS=mul(UNITY_MATRIX_M,float4(input.positionOS.xyz,1)).xyz;
            	output.positionWS.xyz=positionWS;
				float4 positionCS=mul(UNITY_MATRIX_VP,float4(positionWS,1));
			    output.positionCS=positionCS;
            	
			    float3 normalWS=mul(input.normalOS,(float3x3)UNITY_MATRIX_I_M);
        		normalWS=FKSafeNormalize(normalWS);

			    output.normalWS=normalWS;

			    float3 viewDirWS=_WorldSpaceCameraPos-positionWS;
			    half3 lightDirWS=_MainLightPosition.xyz;
			    viewDirWS=FKSafeNormalize(viewDirWS);

				output.uv.xy = TRANSFORM_TEX(input.texcoord, _BaseMap);
				// output.normalizedScreenSpaceUV = GetNormalizedScreenSpaceUV(input.positionCS);
            	// output.uv.zw += _UVAnimVec.xy * _Time.y;
				
            	output.fogFactor = ComputeFogFactor( positionCS.z );
			    return output;
			}
			
			float2 Calculate_Depth(Varyings input_data, float2 normalizedScreenSpaceUV)
			{
			    float3 position_VS = TransformWorldToView(input_data.positionWS);
			    float d = length(position_VS.xyz/position_VS.z);
			    float rawD = SAMPLE_DEPTH_TEXTURE(_CameraDepthTexture,sampler_LinearClamp, normalizedScreenSpaceUV);
			    float bottom_depth_VS = LinearEyeDepth(rawD,_ZBufferParams) * d;
			    
			    float water_depth_VS = length(GetCameraPositionWS().xyz - input_data.positionWS);
			    float diff_depth_VS = abs(bottom_depth_VS - water_depth_VS);

			    return float2(diff_depth_VS,0);
			}
			
			half4 LitPassFragment(Varyings input) : SV_Target
			{
				float2 normalizedScreenSpaceUV = GetNormalizedScreenSpaceUV(input.positionCS);
				half3 coef = SAMPLE_TEXTURE2D (_BaseMap, sampler_BaseMap, input.uv);
				float depth = Calculate_Depth(input, normalizedScreenSpaceUV).r;
                float alpha  = saturate(pow(depth/_max_visibility, _power) * coef.r);
			    half3 color = _BaseColor.rgb;;
				color.rgb = MixFog(color.rgb, input.fogFactor);
			    return half4(color,alpha);
			}
            ENDHLSL
        }
        
    }
    
    CustomEditor "UnityEditor.OptimizedBuildingShaderGUI"
}