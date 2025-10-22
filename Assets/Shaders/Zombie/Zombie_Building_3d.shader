//FK
Shader "Elex/Zombie/Building_3d_LM"
{
    Properties
    {
//    	[Toggle(_METAL)]_Metal("Metal",Float)=0
        [MainTexture]_BaseMap("Base Map", 2D)="white"{}
//        [NoScaleOffset]_MaskTex("Mask Texture : Normal(RG) Smoothness(B) Metallic/Alpha(A)",2D)="linearGrey"{}
        [MainColor]_BaseColor("Base Color (RGBA)", Color)=(1,1,1,1)
//    	 _Saturation("饱和度控制",  Range(0,1)) = 1
    	

        [HideInInspector][KeywordEnum(NONE,VERTEX,UV0,UV1,UV2)]_Emission("Emission",Float)=0
    	[Space(20)]
    	[Toggle(_TRANSPARENT)]_Transparent("Transparent", Float)=0
        [Toggle(_ALPHATEST_ON)]_AlphaClip("Alpha Clip", Float)=0
    	[ShowProperty(_ALPHATEST_ON)]_Cutoff("Cutoff", Range(0,1))=0.5
    	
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
        Tags{"RenderType"="Opaque" "Queue"="Geometry-4" "RenderPipeline"="UniversalPipeline" 
             "UniversalMaterialType"="Lit" "IgnoreProjector"="True"}
        Pass
        {
            Name "ForwardLit"
            Tags{"LightMode"="UniversalForward"}
//           	Blend[_SrcBlend][_DstBlend], [_SrcBlendAlpha][_DstBlendAlpha]
           	Blend[_SrcBlend][_DstBlend]
            ZWrite[_ZWrite]
            Cull[_Cull]
            
            HLSLPROGRAM
            #pragma vertex LitPassVertex
            #pragma fragment LitPassFragment
            #pragma multi_compile _ FOG_LINEAR
            #pragma shader_feature_local_fragment _TRANSPARENT
			#pragma shader_feature_local_fragment _ALPHATEST_ON
            #pragma shader_feature_local_fragment _ADJUSTMENT
            // #pragma shader_feature_local _EMISSION_NONE _EMISSION_VERTEX _EMISSION_UV0 _EMISSION_UV1 _EMISSION_UV2
            #define EVALUATE_SH_VERTEX
            #pragma multi_compile _ LIGHTMAP_ON
            #pragma multi_compile _ SHADOWS_SHADOWMASK
//			#pragma shader_feature_local _RECEIVE_SHADOWS_OFF      //Flame has modified shadows.hlsl MainLightRealtimeShadow
			#define RECIEVE_REALTIME_SHADOWS 0
			#pragma multi_compile_instancing
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
            #include "../Include/ZombieBuildingInput.hlsl"
			#include "../Include/OptimizedHLSL.hlsl"
			#include "../Include/OptimizedLit.hlsl"

            struct Attributes
			{
			    float4 positionOS       : POSITION;
			    float3 normalOS         : NORMAL;
			    float4 tangentOS        : TANGENT;
			    half4 color             : COLOR;
			    float2 texcoord         : TEXCOORD0;
			    float2 texcoord1        : TEXCOORD1;
			    float2 texcoord2        : TEXCOORD2;
			    UNITY_VERTEX_INPUT_INSTANCE_ID
			};

            struct Varyings
			{
			    float4 uv                     : TEXCOORD0;
				float3 positionWS             : TEXCOORD1;

				half3 halfDirTS               : TEXCOORD2;
				half3 lightDirTS              : TEXCOORD3;
            	half fogFactor					  : TEXCOORD4;
				#ifdef LIGHTMAP_ON
					float2 staticLightmapUV       : TEXCOORD5;
				#else
					half3 vertexSH                : TEXCOORD5;
				#endif	
			    float4 positionCS             : SV_POSITION;
            	
			    UNITY_VERTEX_INPUT_INSTANCE_ID
			}; 
			
            Varyings LitPassVertex(Attributes input)
			{
			    Varyings output=(Varyings)0;
			    UNITY_SETUP_INSTANCE_ID(input);
			    UNITY_TRANSFER_INSTANCE_ID(input,output);
				float3 positionWS=mul(UNITY_MATRIX_M,input.positionOS).xyz;
				output.positionWS.xyz=positionWS;
				float4 positionCS=mul(UNITY_MATRIX_VP,float4(positionWS,1));
			    output.positionCS=positionCS;
			    float3 normalWS=mul(input.normalOS,(float3x3)UNITY_MATRIX_I_M);
        		normalWS=FKSafeNormalize(normalWS);
			    float3 tangentWS=mul((float3x3)UNITY_MATRIX_M,input.tangentOS.xyz);
			    tangentWS=FKSafeNormalize(tangentWS);
			    float sgn=input.tangentOS.w*(unity_WorldTransformParams.w>=0?1:-1);
			    float3 bitangentWS=sgn*cross(normalWS,tangentWS.xyz);
			    bitangentWS=FKSafeNormalize(bitangentWS);
			    float3 viewDirWS=_WorldSpaceCameraPos-positionWS;
			    half3 lightDirWS=_MainLightPosition.xyz;
			    viewDirWS=FKSafeNormalize(viewDirWS);
			    float3 halfDirWS=viewDirWS+lightDirWS;
			    halfDirWS=FKSafeNormalize(halfDirWS);
			    float3x3 W2T=float3x3(tangentWS,bitangentWS,normalWS);
			    half3 halfDirTS=mul(W2T,halfDirWS);
			    half3 lightDirTS=mul(W2T,lightDirWS);
			    output.halfDirTS=halfDirTS;
			    output.lightDirTS=lightDirTS;

				output.uv.xy=TRANSFORM_TEX(input.texcoord,_BaseMap);
				#if defined(LIGHTMAP_ON)
					output.staticLightmapUV=input.texcoord1.xy*unity_LightmapST.xy+unity_LightmapST.zw;
				#else
					output.vertexSH.xyz=SampleSH(normalWS);
				#endif
            	output.fogFactor = ComputeFogFactor( positionCS.z );
			    return output;
			}
			
			half4 LitPassFragment(Varyings input) : SV_Target
			{
			    UNITY_SETUP_INSTANCE_ID(input);
			    uint meshRenderingLayers=GetMeshRenderingLayer();
			    uint mainLightLayerMask=_MainLightLayerMask;
			    if(!IsMatchingLightLayer(mainLightLayerMask,meshRenderingLayers))
			    {
			    	return 0;
			    }

			    float2 uv=input.uv.xy;
			    // half4 masks=SAMPLE_TEXTURE2D(_MaskTex,sampler_MaskTex,uv);
				half4 baseColor=SAMPLE_TEXTURE2D(_BaseMap,sampler_BaseMap,uv);
			    #ifdef _TRANSPARENT
			    	half alpha = baseColor.a;
			    	#ifdef _ALPHATEST_ON
			    		clip(alpha-_Cutoff);
			    	#endif
			    #else
			    	#ifdef _ALPHATEST_ON
			    		clip(_BaseColor.a-_Cutoff);
			    	#endif
			    	half alpha = 1;
			    #endif
			
			    half3 albedo=baseColor.rgb*_BaseColor.rgb;
			   
			    half smoothness=0;//masks.b;
			    // #ifdef _ADJUSTMENT
			    // 	smoothness=_SmoothnessScale;
			    // #endif
				half perceptualRoughness=1-smoothness;
				perceptualRoughness=clamp(perceptualRoughness,0.12,1);
				half roughness=perceptualRoughness*perceptualRoughness;
				// #ifdef _ADJUSTMENT
				// 	half ao=LerpWhiteTo(baseColor.a,_OcclusionStrength);
				// #else
					half ao=baseColor.a;
				// #endif
			    half3 diffColor=albedo;
			    
			    float3 positionWS=input.positionWS.xyz;   
				half3 lightDirTS=FKSafeNormalize(input.lightDirTS);
			    half ldotn=saturate(lightDirTS.z);
		    	half3 halfDirTS=FKSafeNormalize(input.halfDirTS);
	    		half hdotn=saturate(halfDirTS.z);
	    		half3 VF=kDieletricSpec.rgb;	
				
			    half3 color=0;
			    half3 bakedGI=SAMPLE_GI(input.staticLightmapUV,input.vertexSH.xyz,0);
    			half4 shadowMask=SAMPLE_SHADOWMASK(input.staticLightmapUV);
			    half3 giDiffuse=bakedGI*diffColor;
			    color+=giDiffuse*ao;
				
				#ifdef CALCULATE_BAKED_SHADOWS
				    half bakedShadow=BakedShadow(shadowMask,_MainLightOcclusionProbes);
				#else
				    half bakedShadow=half(1.0);
				#endif
				half mainLightAttenuation=bakedShadow;
				
	    		half D=FKGGXTerm(hdotn,roughness);
			    half3 brdf=diffColor+D*VF*0.25;
				half3 lightColor=_MainLightColor.rgb*mainLightAttenuation;
			    color+=brdf*lightColor*ldotn*mainLightAttenuation;
				color.rgb = MixFog(color.rgb, input.fogFactor);
			    return half4(color,alpha);
			}
            ENDHLSL
        }
				
		Pass
        {
            Name "ShadowCaster"
            Tags{"LightMode"="ShadowCaster"}
            ZWrite On
            ZTest LEqual
            ColorMask 0
            Cull[_Cull]
            HLSLPROGRAM
			#pragma target 2.0
            #pragma vertex ShadowPassVertex
            #pragma fragment ShadowPassFragment
            #pragma shader_feature_local _ALPHATEST_ON
            #pragma multi_compile_instancing
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
			#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/CommonMaterial.hlsl"
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Shadows.hlsl"
			#include "../Include/OptimizedBuildingInput.hlsl"
			#include "../Include/OptimizedBuildingShadowPass.hlsl"
            ENDHLSL
        }

		 Pass
		{
			Name "Meta"
			Tags{"LightMode" = "Meta"}
			Cull Off
			HLSLPROGRAM
			#pragma target 2.0
			#pragma vertex UniversalVertexMeta
			#pragma fragment UniversalFragmentMetaLit
           #pragma shader_feature_local_fragment _TRANSPARENT
			#pragma shader_feature_local_fragment _ALPHATEST_ON
            #pragma shader_feature_local _METAL
            #pragma shader_feature_local_fragment _ADJUSTMENT
            #pragma shader_feature_local _EMISSION_NONE _EMISSION_VERTEX _EMISSION_UV0 _EMISSION_UV1 _EMISSION_UV2
			#pragma shader_feature EDITOR_VISUALIZATION
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
			#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/MetaPass.hlsl"
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
			#include "../Include/OptimizedBuildingInput.hlsl"		
			#include "../Include/OptimizedBuildingMetaPass.hlsl"
		    ENDHLSL
		}

		Pass
        {
            Name "EdgeMask"
            Tags{"LightMode" = "EdgeMask"}

            ZWrite On
            Cull[_Cull]

            HLSLPROGRAM
            // Required to compile gles 2.0 with standard srp library
            #pragma target 2.0

            #pragma vertex vert
            #pragma fragment frag

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"

            float4 _MaskColor;

            struct Attributes
            {
                float4 positionOS : POSITION;
            	UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            struct Varyings
            {
                float4 vertex : SV_POSITION;
            	UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            Varyings vert(Attributes input)
            {
                Varyings output = (Varyings)0;
            	UNITY_SETUP_INSTANCE_ID(input);
			    UNITY_TRANSFER_INSTANCE_ID(input,output);
            	VertexPositionInputs vertexInput = GetVertexPositionInputs(input.positionOS.xyz);
                output.vertex = vertexInput.positionCS;

                return output;
            }

            float4 frag(Varyings input) : SV_Target
            {
            	UNITY_SETUP_INSTANCE_ID(input);
                return float4(1,0,0,0);
            }

            ENDHLSL
        }
    }
    
    CustomEditor "UnityEditor.OptimizedBuildingShaderGUI"
}














































