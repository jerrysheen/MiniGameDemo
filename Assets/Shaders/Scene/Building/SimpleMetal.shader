Shader "Elex/Scene/Simple Metal"
{
	Properties
	{
		[Toggle(UV1)]_UV1("Use UV1",Float)=0
        _BaseMap ("Base(RGB) Alpha(A)", 2D) = "white" {}
        _Color ("Base Color", Color) = (1,1,1,1)
        [NoScaleOffset]_NormalMap("Normal Map", 2D) = "bump" {}
	    _BumpScale ("Bump Scale", Float) = 1
        _MaskTex("R:Metallic G:AO B:Emission A:Smoothness", 2D) = "white" {}
        [Toggle(_SKYBOX)]_Skybox("Use Skybox",Float)=0
        [NoScaleOffset]_CubeMap("Cube Map",Cube)=""{}
        _CubeIntensity("Cube Intensity",Float) =1
        [HDR]_CubeColor("Cube Color",Color)=(1,1,1,1)
        _ReflectDir("Reflect Direction (XYZ)",Vector)=(0,0,0,0)
		_EmissionColor("Emission Color (RGB)",Color)=(0,0,0,1)
        [HideInInspector] _Cull("Cull", Float) = 2.0
        [Enum(UnityEngine.Rendering.BlendMode)]_SrcBlend("Src Blend Mode",Float) = 1
        [Enum(UnityEngine.Rendering.BlendMode)]_DstBlend("Dst Blend Mode",Float) = 0
        [Toggle]_ZWrite("ZWrite", Float) = 1
	}

	SubShader
	{
		LOD 500
		Tags { "RenderPipeline"="UniversalPipeline" "RenderType"="Opaque" "Queue"="Geometry" }
		Cull Back

		Pass
		{
            Name "Forward"
		    Tags { "LightMode"="UniversalForward" }
			Blend [_SrcBlend][_DstBlend]
			ZWrite [_ZWrite]

			HLSLPROGRAM
            #pragma multi_compile_fog
            #pragma multi_compile_instancing
			#pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
			#if !defined(SHADOWS_SHADOWMASK)
				#define RECIEVE_REALTIME_SHADOWS 1
			#endif
            #define _NORMALMAP 1
            #define EVALUATE_SH_VERTEX
            #pragma shader_feature_local_vertex _ _UV1
            #pragma shader_feature_local_fragment _ _SKYBOX
			#pragma vertex vert
			#pragma fragment frag
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
			#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/Color.hlsl"
			#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/UnityInstancing.hlsl"

            struct appdata_t 
            {
                float4 vertex    : POSITION;
                float2 texcoord  : TEXCOORD0;
                float2 texcoord1 : TEXCOORD1;
				float3 normalOS  : NORMAL;
				float4 tangentOS : TANGENT;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            struct v2f 
            {
                float4 positionCS  : SV_POSITION;
                float4 uv          : TEXCOORD0;
				half4 vertexSH     : TEXCOORD1;
				float4 tSpace0     : TEXCOORD2;
				float4 tSpace1     : TEXCOORD3;
				float4 tSpace2     : TEXCOORD4;
                #if defined(REQUIRES_VERTEX_SHADOW_COORD_INTERPOLATOR)
                    float4 shadowCoord              : TEXCOORD6;
                #endif
            };

			CBUFFER_START(UnityPerMaterial)
				float4 _BaseMap_ST;
				float4 _MaskTex_ST;
				half4 _Color;
				half _BumpScale;
				float4 _ReflectDir;
				half4 _CubeMap_HDR;
				float _CubeIntensity;
				half4 _CubeColor;
				half4 _EmissionColor;
			CBUFFER_END
			TEXTURE2D(_BaseMap);        SAMPLER(sampler_BaseMap);
			TEXTURE2D(_NormalMap);      SAMPLER(sampler_NormalMap);
			TEXTURE2D(_MaskTex);        SAMPLER(sampler_MaskTex);
			TEXTURECUBE(_CubeMap);      SAMPLER(sampler_CubeMap);

			v2f vert (appdata_t v)
			{
				v2f o;
				UNITY_SETUP_INSTANCE_ID(v);
				UNITY_TRANSFER_INSTANCE_ID(v, o);
				UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
				float3 positionWS = TransformObjectToWorld( v.vertex.xyz );
				o.positionCS = TransformObjectToHClip(v.vertex.xyz);
				o.uv.xy = TRANSFORM_TEX(v.texcoord, _MaskTex);
				#ifdef _UV1
					o.uv.zw= TRANSFORM_TEX(v.texcoord1,_BaseMap);
				#else
					o.uv.zw= TRANSFORM_TEX(o.uv.xy,_BaseMap);
				#endif
				float3 normalWS = TransformObjectToWorldDir(v.normalOS);
				o.vertexSH.rgb = SampleSHVertex(normalWS);
				o.vertexSH.a = ComputeFogFactor(o.positionCS.z);
				#if defined(REQUIRES_VERTEX_SHADOW_COORD_INTERPOLATOR)
					o.shadowCoord=TransformWorldToShadowCoord(positionWS);
				#endif
				VertexNormalInputs normalInput = GetVertexNormalInputs( v.normalOS, v.tangentOS );
				o.tSpace0 = float4( normalInput.normalWS, positionWS.x);
				o.tSpace1 = float4( normalInput.tangentWS, positionWS.y);
				o.tSpace2 = float4( normalInput.bitangentWS, positionWS.z);
				return o;
			}

			half4 frag (v2f i) : SV_Target
            {	
                UNITY_SETUP_INSTANCE_ID(IN);
				half3 normalTangent = UnpackNormalScale(SAMPLE_TEXTURE2D(_NormalMap, sampler_NormalMap,i.uv.zw),_BumpScale);
			    half3 normalWS= normalize(TransformTangentToWorld(normalTangent, float3x3( i.tSpace1.xyz, i.tSpace2.xyz, normalize( i.tSpace0.xyz ) )));
				float3 positionWS = float3(i.tSpace0.w,i.tSpace1.w,i.tSpace2.w);
                half3 viewDirWS = normalize(GetWorldSpaceViewDir(positionWS));
                half4 baseTex = SAMPLE_TEXTURE2D(_BaseMap, sampler_BaseMap, i.uv.zw)*_Color;
                half4 maskTex = SAMPLE_TEXTURE2D(_MaskTex, sampler_MaskTex, i.uv.xy);
                half3 albedo=baseTex.rgb;
                half alpha=baseTex.a;
                half metallic=maskTex.r;
				half ao=maskTex.g;
				half emission=maskTex.b;
                half smoothness=maskTex.a;
                half3 diffColor=albedo*(1-metallic);
                half3 specColor=albedo*metallic;
   
                half3 bakedGI=SampleSHPixel(i.vertexSH.xyz,normalWS);
                half3 indirectDiffuse=bakedGI;
                half3 color = indirectDiffuse*diffColor*ao;

                half perceptualRoughness=PerceptualSmoothnessToPerceptualRoughness(smoothness);
                half roughness=max(PerceptualRoughnessToRoughness(perceptualRoughness),HALF_MIN_SQRT);
			    // half roughness2=max(roughness*roughness,HALF_MIN);
			    // half grazingTerm=saturate(smoothness+metallic);
                half grazingTerm=saturate(metallic);                                                                     
			    half NoV=saturate(dot(normalWS,viewDirWS));
			    half fresnelTerm=Pow4(1.0-NoV);
                // float surfaceReduction=1.0/(roughness2+1.0);
                half3 reflectVector = reflect( -(viewDirWS+_ReflectDir.xyz),normalWS );
                half mip = PerceptualRoughnessToMipmapLevel(perceptualRoughness);
                #ifdef _SKYBOX
                    half4 encodedIrradiance = (SAMPLE_TEXTURECUBE_LOD(unity_SpecCube0, samplerunity_SpecCube0,reflectVector, mip))* _CubeColor *_CubeIntensity; 
	                half3 indirectSpecular = DecodeHDREnvironment(encodedIrradiance, unity_SpecCube0_HDR);
                #else
                    half4 encodedIrradiance = (SAMPLE_TEXTURECUBE_LOD(_CubeMap, sampler_CubeMap,reflectVector, mip))* _CubeColor *_CubeIntensity; 
	                half3 indirectSpecular = DecodeHDREnvironment(encodedIrradiance, _CubeMap_HDR);
                #endif
                color+=indirectSpecular*lerp(specColor,grazingTerm,fresnelTerm)*ao;

                float4 shadowCoord;
			    #if defined(REQUIRES_VERTEX_SHADOW_COORD_INTERPOLATOR)
				    shadowCoord=i.shadowCoord;
			    #elif defined(MAIN_LIGHT_CALCULATE_SHADOWS)
				    shadowCoord=TransformWorldToShadowCoord(positionWS);
			    #else
				    shadowCoord=0;
				#endif
                Light mainLight=GetMainLight(shadowCoord); 
                // return half4(mainLight.shadowAttenuation.xxx,1);
                half NdotL=saturate(dot(normalWS,mainLight.direction));
                color+=albedo*NdotL*mainLight.shadowAttenuation; 
				color+=emission*_EmissionColor.rgb;
				color = MixFog(color, i.vertexSH.a);
                return half4(color,alpha);
            }
			ENDHLSL
		}

        Pass
        {
			Name "ShadowCaster"
			Tags { "LightMode"="ShadowCaster" }
			ZWrite On
			ZTest LEqual
			HLSLPROGRAM
			#pragma multi_compile_instancing
			#pragma prefer_hlslcc gles
			#pragma vertex vert
			#pragma fragment frag
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
			
			struct VertexInput
			{
				float4 vertex : POSITION;
				float3 normal : NORMAL;
				UNITY_VERTEX_INPUT_INSTANCE_ID
			};

			struct VertexOutput
			{
				float4 clipPos : SV_POSITION;
				UNITY_VERTEX_INPUT_INSTANCE_ID
				UNITY_VERTEX_OUTPUT_STEREO
			};
			
			VertexOutput vert ( VertexInput v )
			{
				VertexOutput o;
				UNITY_SETUP_INSTANCE_ID(v);
				UNITY_TRANSFER_INSTANCE_ID(v, o);
				UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO( o );
				float3 positionWS = TransformObjectToWorld( v.vertex.xyz );
				float3 normalWS = TransformObjectToWorldDir(v.normal);
				float4 clipPos = TransformWorldToHClip( ApplyShadowBias( positionWS, normalWS, _MainLightPosition.xyz ) );
				#if UNITY_REVERSED_Z
					clipPos.z = min(clipPos.z, clipPos.w * UNITY_NEAR_CLIP_VALUE);
				#else
					clipPos.z = max(clipPos.z, clipPos.w * UNITY_NEAR_CLIP_VALUE);
				#endif
				o.clipPos = clipPos;
				return o;
			}

			half4 frag(VertexOutput IN  ) : SV_TARGET
			{
				UNITY_SETUP_INSTANCE_ID( IN );
				UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX( IN );
				return 0;
			}
			ENDHLSL
        }
    }  

	SubShader
	{
		LOD 300
		Tags { "RenderPipeline"="UniversalPipeline" "RenderType"="Opaque" "Queue"="Geometry" }
		Cull Back

		Pass
		{
            Name "Forward"
		    Tags { "LightMode"="UniversalForward" }
			Blend [_SrcBlend][_DstBlend]
			ZWrite [_ZWrite]

			HLSLPROGRAM
            #pragma multi_compile_fog
            #pragma multi_compile_instancing
			// #pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
			// #if !defined(SHADOWS_SHADOWMASK)
			// 	#define RECIEVE_REALTIME_SHADOWS 1
			// #endif
            // #define _NORMALMAP 1
            #define EVALUATE_SH_VERTEX
            #pragma shader_feature_local_vertex _ _UV1
            #pragma shader_feature_local_fragment _ _SKYBOX
			#pragma vertex vert
			#pragma fragment frag
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
			#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/Color.hlsl"
			#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/UnityInstancing.hlsl"

            struct appdata_t 
            {
                float4 vertex    : POSITION;
                float2 texcoord  : TEXCOORD0;
                float2 texcoord1 : TEXCOORD1;
				float3 normalOS  : NORMAL;
				float4 tangentOS : TANGENT;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            struct v2f 
            {
                float4 positionCS  : SV_POSITION;
                float4 uv          : TEXCOORD0;
				half4 vertexSH     : TEXCOORD1;
				float3 tSpace0     : TEXCOORD2;
				float3 positionWS  : TEXCOORD3;
            };

			CBUFFER_START(UnityPerMaterial)
				float4 _BaseMap_ST;
				float4 _MaskTex_ST;
				half4 _Color;
				half _BumpScale;
				float4 _ReflectDir;
				half4 _CubeMap_HDR;
				float _CubeIntensity;
				half4 _CubeColor;
				half4 _EmissionColor;
			CBUFFER_END
			TEXTURE2D(_BaseMap);        SAMPLER(sampler_BaseMap);
			TEXTURE2D(_NormalMap);      SAMPLER(sampler_NormalMap);
			TEXTURE2D(_MaskTex);        SAMPLER(sampler_MaskTex);
			TEXTURECUBE(_CubeMap);      SAMPLER(sampler_CubeMap);

			v2f vert (appdata_t v)
			{
				v2f o;
				UNITY_SETUP_INSTANCE_ID(v);
				UNITY_TRANSFER_INSTANCE_ID(v, o);
				UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
				float3 positionWS = TransformObjectToWorld( v.vertex.xyz );
				o.positionCS = TransformObjectToHClip(v.vertex.xyz);
				o.uv.xy = TRANSFORM_TEX(v.texcoord, _MaskTex);
				#ifdef _UV1
					o.uv.zw= TRANSFORM_TEX(v.texcoord1,_BaseMap);
				#else
					o.uv.zw= TRANSFORM_TEX(o.uv.xy,_BaseMap);
				#endif
				float3 normalWS = TransformObjectToWorldDir(v.normalOS);
				o.vertexSH.rgb = SampleSHVertex(normalWS);
				o.vertexSH.a = ComputeFogFactor(o.positionCS.z);
				VertexNormalInputs normalInput = GetVertexNormalInputs( v.normalOS, v.tangentOS );
				o.tSpace0 = normalInput.normalWS;
				o.positionWS=positionWS;
				return o;
			}

			half4 frag (v2f i) : SV_Target
            {	
                UNITY_SETUP_INSTANCE_ID(IN);
			    half3 normalWS = normalize(i.tSpace0.xyz);
				float3 positionWS = i.positionWS;
                half3 viewDirWS = normalize(GetWorldSpaceViewDir(positionWS));
                half4 baseTex = SAMPLE_TEXTURE2D(_BaseMap, sampler_BaseMap, i.uv.zw)*_Color;
                half4 maskTex = SAMPLE_TEXTURE2D(_MaskTex, sampler_MaskTex, i.uv.xy);
                half3 albedo=baseTex.rgb;
                half alpha=baseTex.a;
                half metallic=maskTex.r;
				half ao=maskTex.g;
				half emission=maskTex.b;
                half smoothness=maskTex.a;
                half3 diffColor=albedo*(1-metallic);
                half3 specColor=albedo*metallic;
   
                half3 bakedGI=SampleSHPixel(i.vertexSH.xyz,normalWS);
                half3 indirectDiffuse=bakedGI;
                half3 color = indirectDiffuse*diffColor*ao;

                half perceptualRoughness=PerceptualSmoothnessToPerceptualRoughness(smoothness);
                half roughness=max(PerceptualRoughnessToRoughness(perceptualRoughness),HALF_MIN_SQRT);
                half grazingTerm=saturate(metallic);                                                                     
			    half NoV=saturate(dot(normalWS,viewDirWS));
			    half fresnelTerm=Pow4(1.0-NoV);
                half3 reflectVector = reflect( -(viewDirWS+_ReflectDir.xyz),normalWS );
                half mip = PerceptualRoughnessToMipmapLevel(perceptualRoughness);
                #ifdef _SKYBOX
                    half4 encodedIrradiance = (SAMPLE_TEXTURECUBE_LOD(unity_SpecCube0, samplerunity_SpecCube0,reflectVector, mip))* _CubeColor *_CubeIntensity; 
	                half3 indirectSpecular = DecodeHDREnvironment(encodedIrradiance, unity_SpecCube0_HDR);
                #else
                    half4 encodedIrradiance = (SAMPLE_TEXTURECUBE_LOD(_CubeMap, sampler_CubeMap,reflectVector, mip))* _CubeColor *_CubeIntensity; 
	                half3 indirectSpecular = DecodeHDREnvironment(encodedIrradiance, _CubeMap_HDR);
                #endif
                color+=indirectSpecular*lerp(specColor,grazingTerm,fresnelTerm)*ao;

                Light mainLight=GetMainLight(0); 
                half NdotL=saturate(dot(normalWS,mainLight.direction));
                color+=albedo*NdotL; 
				color+=emission*_EmissionColor.rgb;
				color = MixFog(color, i.vertexSH.a);
                return half4(color,alpha);
            }
			ENDHLSL
		}

        Pass
        {
			Name "ShadowCaster"
			Tags { "LightMode"="ShadowCaster" }
			ZWrite On
			ZTest LEqual
			HLSLPROGRAM
			#pragma multi_compile_instancing
			#pragma prefer_hlslcc gles
			#pragma vertex vert
			#pragma fragment frag
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
			
			struct VertexInput
			{
				float4 vertex : POSITION;
				float3 normal : NORMAL;
				UNITY_VERTEX_INPUT_INSTANCE_ID
			};

			struct VertexOutput
			{
				float4 clipPos : SV_POSITION;
				UNITY_VERTEX_INPUT_INSTANCE_ID
				UNITY_VERTEX_OUTPUT_STEREO
			};
			
			VertexOutput vert ( VertexInput v )
			{
				VertexOutput o;
				UNITY_SETUP_INSTANCE_ID(v);
				UNITY_TRANSFER_INSTANCE_ID(v, o);
				UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO( o );
				float3 positionWS = TransformObjectToWorld( v.vertex.xyz );
				float3 normalWS = TransformObjectToWorldDir(v.normal);
				float4 clipPos = TransformWorldToHClip( ApplyShadowBias( positionWS, normalWS, _MainLightPosition.xyz ) );
				#if UNITY_REVERSED_Z
					clipPos.z = min(clipPos.z, clipPos.w * UNITY_NEAR_CLIP_VALUE);
				#else
					clipPos.z = max(clipPos.z, clipPos.w * UNITY_NEAR_CLIP_VALUE);
				#endif
				o.clipPos = clipPos;
				return o;
			}

			half4 frag(VertexOutput IN  ) : SV_TARGET
			{
				UNITY_SETUP_INSTANCE_ID( IN );
				UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX( IN );
				return 0;
			}
			ENDHLSL
        }
    }  

}
