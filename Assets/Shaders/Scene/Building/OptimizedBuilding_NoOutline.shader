//FK
Shader "Elex/Scene/OptimizedBuilding_NoOutline"
{
    Properties
    {
    	[Toggle(_METAL)]_Metal("Metal",Float)=0
        [MainTexture]_BaseMap("Base Map : Albedo(RGB) Occlusion(A)", 2D)="white"{}
        [NoScaleOffset]_MaskTex("Mask Texture : Normal(RG) Smoothness(B) Metallic/Alpha(A)",2D)="linearGrey"{}
        [MainColor]_BaseColor("Base Color (RGBA)", Color)=(1,1,1,1)
        [ShowProperty(_ALPHATEST_ON)]_Cutoff("Cutoff", Range(0,1))=0.5
        [OptimizedBuilding(_METAL,_TRANSPARENT,_ALPHATEST_ON)]_Metallic("Metallic",Range(0,1))=1
        [Toggle(_ADJUSTMENT)]_Adjustment("Adjustment",Float)=0
        [ShowProperty(_ADJUSTMENT)]_BumpScale("Bump Scale",Float)=1
        [OptimizedBuilding(_METAL,_TRANSPARENT,_ALPHATEST_ON,_ADJUSTMENT)]_MetallicScale("Metallic Scale", Range(0,1))=1
        [ShowProperty(_ADJUSTMENT)]_SmoothnessScale("Smoothness Scale", Range(0,1))=1
        [ShowProperty(_ADJUSTMENT)]_OcclusionStrength("Occlusion Strength", Range(0,1))=1
        [KeywordEnum(NONE,VERTEX,UV0,UV1,UV2)]_Emission("Emission",Float)=0
        [ShowProperty(_EMISSION_VERTEX,_EMISSION_UV0,_EMISSION_UV1,_EMISSION_UV2)][HDR]_EmissionColor("Emission Color (RGB)", Color)=(0,0,0)
        [ShowProperty(_EMISSION_UV0,_EMISSION_UV1,_EMISSION_UV2)][NoScaleOffset]_EmissionMap("Emission Map (RGB)", 2D)="white"{}
        [Space(20)]
        [Toggle(_TRANSPARENT)]_Transparent("Transparent", Float)=0
        [Toggle(_ALPHATEST_ON)]_AlphaClip("Alpha Clip", Float)=0
    	[Space(20)]
    	[Toggle(_CUSTOM_CUBE)]CustomCube("CUSTOM_CUBE",Float) = 0
    	[ShowProperty(_CUSTOM_CUBE)]_CubeMap ("Reflection Cube", CUBE) = "" {}
        [ShowProperty(_CUSTOM_CUBE)]_BaseVec ("BaseVec",vector)=(0,1,0,0)
    	[ShowProperty(_CUSTOM_CUBE)]_IBLIntensity("IBL Intensity",  Range(0,1)) = 1
    	[Space(20)]
        [Enum(UnityEngine.Rendering.CullMode)]_Cull("Cull", Float)=2
        [ToggleUI]_ZWrite("ZWrite", Float)=1
//        [ToggleOff]_Receive_Shadows("Receive Shadows",Float)=1   //Flame has modified shadows.hlsl MainLightRealtimeShadow
        [HideInInspector][Enum(UnityEngine.Rendering.BlendMode)]_SrcBlend("Src Blend", Float)=1
        [HideInInspector][Enum(UnityEngine.Rendering.BlendMode)]_DstBlend("Dst Blend", Float)=0
//        [Enum(UnityEngine.Rendering.BlendMode)]_SrcBlendAlpha("Src Blend Alpha", Float)=1
//        [Enum(UnityEngine.Rendering.BlendMode)]_DstBlendAlpha("Dst Blend Alpha", Float)=0
    	
    	//used for edgeMask pass
//		[HideInInspector] _MaskColor("Mask Color", Color) = (1, 1, 1, 1)
    }
    
    SubShader
    {
    	LOD 500
        Tags{"RenderType"="Opaque" "Queue"="Geometry" "RenderPipeline"="UniversalPipeline" 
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
            #pragma shader_feature_local_fragment _TRANSPARENT
			#pragma shader_feature_local_fragment _ALPHATEST_ON
            #pragma shader_feature_local _METAL
            #pragma shader_feature_local_fragment _ADJUSTMENT
            #pragma shader_feature_local_fragment _CUSTOM_CUBE
            #pragma shader_feature_local _EMISSION_NONE _EMISSION_VERTEX _EMISSION_UV0 _EMISSION_UV1 _EMISSION_UV2
			#pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
            #define EVALUATE_SH_VERTEX
            #pragma multi_compile _ LIGHTMAP_SHADOW_MIXING
            #pragma multi_compile _ LIGHTMAP_ON
            #pragma multi_compile _ SHADOWS_SHADOWMASK
//			#pragma shader_feature_local _RECEIVE_SHADOWS_OFF      //Flame has modified shadows.hlsl MainLightRealtimeShadow
			#if !defined(SHADOWS_SHADOWMASK)
				#define RECIEVE_REALTIME_SHADOWS 1
			#endif
			#pragma multi_compile_instancing
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
            #include "../../Include/OptimizedBuildingInput.hlsl"
			#include "../../Include/OptimizedHLSL.hlsl"
			#include "../../Include/OptimizedLit.hlsl"
            #include "../../Include/Math/Matrix.hlsl"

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
				#ifdef _METAL
					half3 tangentWS               : TEXCOORD2;
					half3 bitangentWS             : TEXCOORD3;
					half3 normalWS                : TEXCOORD4;
				#else
					half3 halfDirTS               : TEXCOORD2;
					half3 lightDirTS              : TEXCOORD3;
				#endif 
				#ifdef LIGHTMAP_ON
					float2 staticLightmapUV       : TEXCOORD5;
				#else
					half3 vertexSH                : TEXCOORD5;
				#endif	
				#ifdef REQUIRES_VERTEX_SHADOW_COORD_INTERPOLATOR
					float4 shadowCoord            : TEXCOORD6;
				#endif
				#ifdef _EMISSION_VERTEX
					half3 vertexColor             : TEXCOORD7;
				#endif
			    float4 positionCS             : SV_POSITION;
			    UNITY_VERTEX_INPUT_INSTANCE_ID
			}; 
			
            Varyings LitPassVertex(Attributes input)
			{
			    Varyings output=(Varyings)0;
			    UNITY_SETUP_INSTANCE_ID(input);
			    UNITY_TRANSFER_INSTANCE_ID(input,output);
				float3 positionWS=mul(UNITY_MATRIX_M,float4(input.positionOS.xyz,1)).xyz;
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
			    #ifdef _METAL
			    	output.tangentWS=tangentWS;
			    	output.bitangentWS=bitangentWS;
			    	output.normalWS=normalWS;
			    #else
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
			    #endif
				output.uv.xy=TRANSFORM_TEX(input.texcoord,_BaseMap);
				#ifdef _EMISSION_VERTEX
			    	output.vertexColor.rgb=input.color.rgb;
			    #elif _EMISSION_UV0
			    	output.uv.zw=output.uv.xy;
			    #elif _EMISSION_UV1
			    	output.uv.zw=TRANSFORM_TEX(input.texcoord1,_BaseMap);
			    #elif _EMISSION_UV2
			    	output.uv.zw=TRANSFORM_TEX(input.texcoord2,_BaseMap);
			    #endif
				#if defined(LIGHTMAP_ON)
					output.staticLightmapUV=input.texcoord1.xy*unity_LightmapST.xy+unity_LightmapST.zw;
				#else
					output.vertexSH.xyz=SampleSH(normalWS);
				#endif
				#if defined(REQUIRES_VERTEX_SHADOW_COORD_INTERPOLATOR)
				    output.shadowCoord=TransformWorldToShadowCoord(positionWS);
				#endif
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
			    half4 masks=SAMPLE_TEXTURE2D(_MaskTex,sampler_MaskTex,uv);
			    #ifdef _TRANSPARENT
			    	half alpha=masks.a*_BaseColor.a;
			    	#ifdef _ALPHATEST_ON
			    		clip(alpha-_Cutoff);
			    	#endif
			    #else
			    	#ifdef _ALPHATEST_ON
			    		clip(masks.a*_BaseColor.a-_Cutoff);
			    	#endif
			    	half alpha=1;
			    #endif
			    half4 baseColor=SAMPLE_TEXTURE2D(_BaseMap,sampler_BaseMap,uv);
			    half3 albedo=baseColor.rgb*_BaseColor.rgb;
			    #ifdef _METAL
			    	#if defined(_TRANSPARENT) || defined(_ALPHATEST_ON)
			    		half metallic=_Metallic;
			    	#else
			    		half metallic=masks.a;
			    		#ifdef _ADJUSTMENT
			    			metallic=_MetallicScale;
			    		#endif
			    	#endif
			    #endif
			    half smoothness=masks.b;
			    #ifdef _ADJUSTMENT
			    	smoothness=_SmoothnessScale;
			    #endif
				half perceptualRoughness=1-smoothness;
				perceptualRoughness=clamp(perceptualRoughness,0.12,1);
				half roughness=perceptualRoughness*perceptualRoughness;
				#ifdef _ADJUSTMENT
					half ao=LerpWhiteTo(baseColor.a,_OcclusionStrength);
					half3 normalTS=FKUnpackNormalScale(masks.rg,_BumpScale);
				#else
					half ao=baseColor.a;
					half3 normalTS=FKUnpackNormal(masks.rg);
				#endif
			    half3 diffColor=albedo;
				#ifdef _METAL
					diffColor*=1-metallic;
					half3 specColor=lerp(kDieletricSpec.rgb,albedo,metallic);
				#endif
			    
			    float3 positionWS=input.positionWS.xyz;   
			    #ifdef _METAL
			   		half3 normalWS = TransformTangentToWorld(normalTS,half3x3(input.tangentWS.xyz,input.bitangentWS.xyz,input.normalWS.xyz));
				    normalWS=FKSafeNormalize(normalWS);
				    float3 viewDirWS=_WorldSpaceCameraPos-positionWS;
				    viewDirWS=FKSafeNormalize(viewDirWS);
				    half3 lightDirWS=_MainLightPosition.xyz;
				    half ldotn=saturate(dot(lightDirWS,normalWS));
//				    half vdotn=saturate(dot(viewDirWS,normalWS));   //question  
				    half vdotn=abs(dot(viewDirWS,normalWS));
		    		half3 halfDirWS=FKSafeNormalize(lightDirWS+viewDirWS);
					half hdotn=saturate(dot(halfDirWS,normalWS));
			    	half3 VF=FKEnvBRDFApprox(perceptualRoughness,vdotn,specColor);
				#else
					half3 lightDirTS=FKSafeNormalize(input.lightDirTS);
					#ifdef _ADJUSTMENT
						normalTS=FKSafeNormalize(normalTS);
					#endif
				    half ldotn=saturate(dot(lightDirTS,normalTS));
		    		half3 halfDirTS=FKSafeNormalize(input.halfDirTS);
	    			half hdotn=saturate(dot(halfDirTS,normalTS));
	    			half3 VF=kDieletricSpec.rgb;	
			    #endif
			   
			    half3 color=0;
			    half3 bakedGI=SAMPLE_GI(input.staticLightmapUV,input.vertexSH.xyz,0);
    			half4 shadowMask=SAMPLE_SHADOWMASK(input.staticLightmapUV);
			    half3 giDiffuse=bakedGI*diffColor;
			    color+=giDiffuse*ao;
			    #ifdef _METAL
				    half3 reflectVector=reflect(-viewDirWS,normalWS);
				    half mip=PerceptualRoughnessToMipmapLevel(perceptualRoughness);
					#ifdef _CUSTOM_CUBE
					float3x3 rotMatrix = RotationMatrix(_BaseVec.x, _BaseVec.y, _BaseVec.z);
					reflectVector = mul(rotMatrix, reflectVector);
					half4 encodedIrradiance=SAMPLE_TEXTURECUBE_LOD(_CubeMap,sampler_CubeMap,reflectVector,mip);
					#else
	    			half4 encodedIrradiance=SAMPLE_TEXTURECUBE_LOD(unity_SpecCube0,samplerunity_SpecCube0,reflectVector,mip);
					#endif	
					#if defined(UNITY_USE_NATIVE_HDR)
					    half3 irradiance=encodedIrradiance.rgb;
					#else
					    half3 irradiance=DecodeHDREnvironment(encodedIrradiance,unity_SpecCube0_HDR);
					#endif
				    half3 giSpecular=irradiance*VF;  
					#ifndef _CUSTOM_CUBE
				    color+=giSpecular*ao;
					#endif
				#endif  
				
			    float4 shadowCoord;
				#if defined(REQUIRES_VERTEX_SHADOW_COORD_INTERPOLATOR)
				    shadowCoord=input.shadowCoord;
				#elif defined(MAIN_LIGHT_CALCULATE_SHADOWS)
				    shadowCoord=TransformWorldToShadowCoord(positionWS);
				#else
				    shadowCoord=0;
				#endif   
			    half realtimeShadow=MainLightRealtimeShadow(shadowCoord);
				#ifdef CALCULATE_BAKED_SHADOWS
				    half bakedShadow=BakedShadow(shadowMask,_MainLightOcclusionProbes);
				#else
				    half bakedShadow=half(1.0);
				#endif
				#ifdef MAIN_LIGHT_CALCULATE_SHADOWS
				    half shadowFade=GetMainLightShadowFade(positionWS);
				#else
				    half shadowFade=half(1.0);
				#endif
				half mainLightAttenuation=MixRealtimeAndBakedShadows(realtimeShadow,bakedShadow,shadowFade);
				
	    		half D=FKGGXTerm(hdotn,roughness);
//	    		D*=1+perceptualRoughness;                           //question
			    half3 brdf=diffColor+D*VF*0.25;
				half3 lightColor=_MainLightColor.rgb*mainLightAttenuation;
			    color+=brdf*lightColor*ldotn*mainLightAttenuation;
				
				#ifdef _METAL
					#ifdef _CUSTOM_CUBE
				color = lerp(color, irradiance * ao * _IBLIntensity, metallic);
					#endif
				#endif
				#ifndef _EMISSION_NONE
					#ifdef _EMISSION_VERTEX
						half3 emission=input.vertexColor.rgb*_EmissionColor.rgb;
					#else
						half3 emission=SAMPLE_TEXTURE2D(_EmissionMap,sampler_EmissionMap,input.uv.zw).rgb*_EmissionColor.rgb;
					#endif 
//					emission*=albedo;
					color+=emission;
				#endif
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
			#include "../../Include/OptimizedBuildingInput.hlsl"
			#include "../../Include/OptimizedBuildingShadowPass.hlsl"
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
			#include "../../Include/OptimizedBuildingInput.hlsl"		
			#include "../../Include/OptimizedBuildingMetaPass.hlsl"
		    ENDHLSL
		}

//		Pass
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
//            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
//
//            // float4 _MaskColor;
//
//            struct Attributes
//            {
//                float4 positionOS : POSITION;
//            };
//
//            struct Varyings
//            {
//                float4 vertex : SV_POSITION;
//            };
//
//            Varyings vert(Attributes input)
//            {
//                Varyings output = (Varyings)0;
//                VertexPositionInputs vertexInput = GetVertexPositionInputs(input.positionOS.xyz);
//                output.vertex = vertexInput.positionCS;
//
//                return output;
//            }
//
//            float4 frag(Varyings input) : SV_Target
//            {
//                return float4(1,1,1,1);
//            }
//
//            ENDHLSL
//        }
    }
    
    
    
    SubShader
    {
    	LOD 300
        Tags{"RenderType"="Opaque" "Queue"="Geometry" "RenderPipeline"="UniversalPipeline" 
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
            #pragma shader_feature_local_fragment _TRANSPARENT
			#pragma shader_feature_local_fragment _ALPHATEST_ON
            #pragma shader_feature_local _METAL
            #pragma shader_feature_local_fragment _ADJUSTMENT
            #pragma shader_feature_local _EMISSION_NONE _EMISSION_VERTEX _EMISSION_UV0 _EMISSION_UV1 _EMISSION_UV2
            #define EVALUATE_SH_VERTEX
            #pragma multi_compile _ LIGHTMAP_ON
            #pragma multi_compile _ SHADOWS_SHADOWMASK
//			#pragma shader_feature_local _RECEIVE_SHADOWS_OFF      //Flame has modified shadows.hlsl MainLightRealtimeShadow
			#define RECIEVE_REALTIME_SHADOWS 0
			#pragma multi_compile_instancing
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
            #include "../../Include/OptimizedBuildingInput.hlsl"
			#include "../../Include/OptimizedHLSL.hlsl"
			#include "../../Include/OptimizedLit.hlsl"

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
				#ifdef _METAL
					half3 normalWS                : TEXCOORD4;
				#else
					half3 halfDirTS               : TEXCOORD2;
					half3 lightDirTS              : TEXCOORD3;
				#endif 
				#ifdef LIGHTMAP_ON
					float2 staticLightmapUV       : TEXCOORD5;
				#else
					half3 vertexSH                : TEXCOORD5;
				#endif	
				#ifdef _EMISSION_VERTEX
					half3 vertexColor             : TEXCOORD7;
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
			    #ifdef _METAL
			    	output.normalWS=normalWS;
			    #else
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
			    #endif
				output.uv.xy=TRANSFORM_TEX(input.texcoord,_BaseMap);
				#ifdef _EMISSION_VERTEX
			    	output.vertexColor.rgb=input.color.rgb;
			    #elif _EMISSION_UV0
			    	output.uv.zw=output.uv.xy;
			    #elif _EMISSION_UV1
			    	output.uv.zw=TRANSFORM_TEX(input.texcoord1,_BaseMap);
			    #elif _EMISSION_UV2
			    	output.uv.zw=TRANSFORM_TEX(input.texcoord2,_BaseMap);
			    #endif
				#if defined(LIGHTMAP_ON)
					output.staticLightmapUV=input.texcoord1.xy*unity_LightmapST.xy+unity_LightmapST.zw;
				#else
					output.vertexSH.xyz=SampleSH(normalWS);
				#endif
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
			    half4 masks=SAMPLE_TEXTURE2D(_MaskTex,sampler_MaskTex,uv);
			    #ifdef _TRANSPARENT
			    	half alpha=masks.a*_BaseColor.a;
			    	#ifdef _ALPHATEST_ON
			    		clip(alpha-_Cutoff);
			    	#endif
			    #else
			    	#ifdef _ALPHATEST_ON
			    		clip(masks.a*_BaseColor.a-_Cutoff);
			    	#endif
			    	half alpha=1;
			    #endif
			    half4 baseColor=SAMPLE_TEXTURE2D(_BaseMap,sampler_BaseMap,uv);
			    half3 albedo=baseColor.rgb*_BaseColor.rgb;
			    #ifdef _METAL
			    	#if defined(_TRANSPARENT) || defined(_ALPHATEST_ON)
			    		half metallic=_Metallic;
			    	#else
			    		half metallic=masks.a;
			    		#ifdef _ADJUSTMENT
			    			metallic=_MetallicScale;
			    		#endif
			    	#endif
			    #endif
			    half smoothness=masks.b;
			    #ifdef _ADJUSTMENT
			    	smoothness=_SmoothnessScale;
			    #endif
				half perceptualRoughness=1-smoothness;
				perceptualRoughness=clamp(perceptualRoughness,0.12,1);
				half roughness=perceptualRoughness*perceptualRoughness;
				#ifdef _ADJUSTMENT
					half ao=LerpWhiteTo(baseColor.a,_OcclusionStrength);
				#else
					half ao=baseColor.a;
				#endif
			    half3 diffColor=albedo;
				#ifdef _METAL
					diffColor*=1-metallic;
					half3 specColor=lerp(kDieletricSpec.rgb,albedo,metallic);
				#endif
			    
			    float3 positionWS=input.positionWS.xyz;   
			    #ifdef _METAL
				    half3 normalWS=FKSafeNormalize(input.normalWS);
				    float3 viewDirWS=_WorldSpaceCameraPos-positionWS;
				    viewDirWS=FKSafeNormalize(viewDirWS);
				    half3 lightDirWS=_MainLightPosition.xyz;
				    half ldotn=saturate(dot(lightDirWS,normalWS));
				    half vdotn=abs(dot(viewDirWS,normalWS));
		    		half3 halfDirWS=FKSafeNormalize(lightDirWS+viewDirWS);
					half hdotn=saturate(dot(halfDirWS,normalWS));
			    	half3 VF=FKEnvBRDFApprox(perceptualRoughness,vdotn,specColor);
				#else
					half3 lightDirTS=FKSafeNormalize(input.lightDirTS);
				    half ldotn=saturate(lightDirTS.z);
		    		half3 halfDirTS=FKSafeNormalize(input.halfDirTS);
	    			half hdotn=saturate(halfDirTS.z);
	    			half3 VF=kDieletricSpec.rgb;	
			    #endif
			   
			    half3 color=0;
			    half3 bakedGI=SAMPLE_GI(input.staticLightmapUV,input.vertexSH.xyz,0);
    			half4 shadowMask=SAMPLE_SHADOWMASK(input.staticLightmapUV);
			    half3 giDiffuse=bakedGI*diffColor;
			    color+=giDiffuse*ao;
			    #ifdef _METAL
				    half3 reflectVector=reflect(-viewDirWS,normalWS);
				    half mip=PerceptualRoughnessToMipmapLevel(perceptualRoughness);
	    			#ifdef _CUSTOM_CUBE
					float3x3 rotMatrix = RotationMatrix(_BaseVec.x, _BaseVec.y, _BaseVec.z);
					reflectVector = mul(rotMatrix, reflectVector);
					half4 encodedIrradiance=SAMPLE_TEXTURECUBE_LOD(_CubeMap,sampler_CubeMap,reflectVector,mip);
					#else
	    			half4 encodedIrradiance=SAMPLE_TEXTURECUBE_LOD(unity_SpecCube0,samplerunity_SpecCube0,reflectVector,mip);
					#endif	
				    #if defined(UNITY_USE_NATIVE_HDR)
					    half3 irradiance=encodedIrradiance.rgb;
					#else
					    half3 irradiance=DecodeHDREnvironment(encodedIrradiance,unity_SpecCube0_HDR);
					#endif
				    half3 giSpecular=irradiance*VF;  
				#ifndef _CUSTOM_CUBE
				    color+=giSpecular*ao;
				#endif
				#endif  
				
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
				#ifdef _METAL
					#ifdef _CUSTOM_CUBE
				color = lerp(color, irradiance * ao * _IBLIntensity, metallic);
					#endif
				#endif
				#ifndef _EMISSION_NONE
					#ifdef _EMISSION_VERTEX
						half3 emission=input.vertexColor.rgb*_EmissionColor.rgb;
					#else
						half3 emission=SAMPLE_TEXTURE2D(_EmissionMap,sampler_EmissionMap,input.uv.zw).rgb*_EmissionColor.rgb;
					#endif 
					color+=emission;
				#endif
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
			#include "../../Include/OptimizedBuildingInput.hlsl"
			#include "../../Include/OptimizedBuildingShadowPass.hlsl"
            ENDHLSL
        }
		
//		Pass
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
//
//            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
//
//            float4 _MaskColor;
//
//            struct Attributes
//            {
//                float4 positionOS : POSITION;
//            	UNITY_VERTEX_INPUT_INSTANCE_ID
//            };
//
//            struct Varyings
//            {
//                float4 vertex : SV_POSITION;
//            	UNITY_VERTEX_INPUT_INSTANCE_ID
//            };
//
//            Varyings vert(Attributes input)
//            {
//                Varyings output = (Varyings)0;
//            	UNITY_SETUP_INSTANCE_ID(input);
//			    UNITY_TRANSFER_INSTANCE_ID(input,output);
//            	VertexPositionInputs vertexInput = GetVertexPositionInputs(input.positionOS.xyz);
//                output.vertex = vertexInput.positionCS;
//
//                return output;
//            }
//
//            float4 frag(Varyings input) : SV_Target
//            {
//            	UNITY_SETUP_INSTANCE_ID(input);
//                return float4(1,0,0,0);
//            }
//
//            ENDHLSL
//        }
    }
    CustomEditor "UnityEditor.OptimizedBuildingShaderGUI"
}