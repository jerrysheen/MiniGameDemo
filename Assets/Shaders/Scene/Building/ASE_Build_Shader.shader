// Made with Amplify Shader Editor
// Available at the Unity Asset Store - http://u3d.as/y3X 
Shader "Elex/Scene/ASE_Build_Shader"
{
	Properties
	{
		[HideInInspector] _AlphaCutoff("Alpha Cutoff ", Range(0, 1)) = 0.5
		[HideInInspector] _EmissionColor("Emission Color", Color) = (1,1,1,1)
		_BaseColor("BaseColor", 2D) = "white" {}
		_Met("Met", 2D) = "white" {}
		_Normal("Normal", 2D) = "white" {}
		_Met_Value("Met_Value", Range( 0 , 1)) = 1
		_Rou_Value("Rou_Value", Range( 0 , 1)) = 1
		_AO_Value("AO_Value", Range( 0 , 1)) = 1
		_Emi_Value("Emi_Value", Range( 0 , 3)) = 1
		[ToggleOff] _EnvironmentReflections("Environment Reflections", Float) = 0
		
		//used for edgeMask pass
		[HideInInspector] _MaskColor("Mask Color", Color) = (1, 1, 1, 1)
	}

	SubShader
	{
		LOD 500


		Tags { "RenderPipeline"="UniversalPipeline" "RenderType"="Opaque" "Queue"="Geometry-7" }
		Cull Back

		Pass
		{
			
			Name "Forward"
			Tags { "LightMode"="UniversalForward" }
			
			Blend One Zero, One Zero
			ZWrite On
			ZTest LEqual
			Offset 0 , 0
			ColorMask RGBA
			

			HLSLPROGRAM
			#pragma target 2.0
			#define _NORMAL_DROPOFF_TS 1
			#pragma multi_compile_instancing
			#pragma multi_compile _ FOG_LINEAR
			#define ASE_FOG 1
			#define _EMISSION
			#define _NORMALMAP 1

			#pragma prefer_hlslcc gles
			#pragma exclude_renderers d3d11_9x
			#pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
			#pragma multi_compile _ LIGHTMAP_SHADOW_MIXING
			#if !defined(SHADOWS_SHADOWMASK)
				#define RECIEVE_REALTIME_SHADOWS 1
			#endif

			#pragma vertex vert
			#pragma fragment frag

			#define SHADERPASS_FORWARD
			#define EVALUATE_SH_VERTEX
			#pragma shader_feature_local_fragment _ENVIRONMENTREFLECTIONS_OFF
			
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
			#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/Color.hlsl"
			#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/UnityInstancing.hlsl"
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/ShaderGraphFunctions.hlsl"
			
			struct VertexInput
			{
				float4 vertex : POSITION;
				float3 ase_normal : NORMAL;
				float4 ase_tangent : TANGENT;
				float4 texcoord1 : TEXCOORD1;
				float4 ase_texcoord : TEXCOORD0;
				UNITY_VERTEX_INPUT_INSTANCE_ID
			};

			struct VertexOutput
			{
				float4 clipPos : SV_POSITION;
				float4 lightmapUVOrVertexSH : TEXCOORD0;
				half4 fogFactorAndVertexLight : TEXCOORD1;
				float4 tSpace0 : TEXCOORD3;
				float4 tSpace1 : TEXCOORD4;
				float4 tSpace2 : TEXCOORD5;
//				float4 ase_texcoord7 : TEXCOORD7;
				float4 uv0 : TEXCOORD6;
				float2 uv1 : TEXCOORD7;
				UNITY_VERTEX_INPUT_INSTANCE_ID
				UNITY_VERTEX_OUTPUT_STEREO
			};

			CBUFFER_START(UnityPerMaterial)
			float4 _BaseColor_ST;
			float4 _Normal_ST;
			float4 _Met_ST;
			float _Emi_Value;
			float _Met_Value;
			float _Rou_Value;
			float _AO_Value;
			CBUFFER_END

			TEXTURE2D(_BaseColor);   SAMPLER(sampler_BaseColor);
			TEXTURE2D(_Normal);   SAMPLER(sampler_Normal);
			TEXTURE2D(_Met);   SAMPLER(sampler_Met);
			
			
			VertexOutput VertexFunction( VertexInput v  )
			{
				VertexOutput o = (VertexOutput)0;
				UNITY_SETUP_INSTANCE_ID(v);
				UNITY_TRANSFER_INSTANCE_ID(v, o);
				UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);

//				o.ase_texcoord7.xy = v.ase_texcoord.xy;
				
				//setting value to unused interpolator channels and avoid initialization warnings
//				o.ase_texcoord7.zw = 0;
				v.ase_normal = v.ase_normal;

				float3 positionWS = TransformObjectToWorld( v.vertex.xyz );
				float4 positionCS = TransformWorldToHClip( positionWS );

				VertexNormalInputs normalInput = GetVertexNormalInputs( v.ase_normal, v.ase_tangent );

				o.tSpace0 = float4( normalInput.normalWS, positionWS.x);
				o.tSpace1 = float4( normalInput.tangentWS, positionWS.y);
				o.tSpace2 = float4( normalInput.bitangentWS, positionWS.z);

				OUTPUT_LIGHTMAP_UV( v.texcoord1, unity_LightmapST, o.lightmapUVOrVertexSH.xy );
				OUTPUT_SH( normalInput.normalWS.xyz, o.lightmapUVOrVertexSH.xyz );

				half3 vertexLight = VertexLighting( positionWS, normalInput.normalWS );
				#ifdef ASE_FOG
					half fogFactor = ComputeFogFactor( positionCS.z );
				#else
					half fogFactor = 0;
				#endif
				o.fogFactorAndVertexLight = half4(fogFactor, vertexLight);
				

				o.clipPos = positionCS;
				
				float2 uv_BaseColor = v.ase_texcoord.xy * _BaseColor_ST.xy + _BaseColor_ST.zw;
				o.uv0.xy=uv_BaseColor;
				float2 uv_Normal = v.ase_texcoord.xy * _Normal_ST.xy + _Normal_ST.zw;
				o.uv0.zw=uv_Normal;
				float2 uv_Met = v.ase_texcoord.xy * _Met_ST.xy + _Met_ST.zw;
				o.uv1.xy=uv_Met;
				return o;
			}
			
			VertexOutput vert ( VertexInput v )
			{
				return VertexFunction( v );
			}

			half4 frag ( VertexOutput IN  ) : SV_Target
			{
				UNITY_SETUP_INSTANCE_ID(IN);
				UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(IN);
				

				float3 WorldNormal = normalize( IN.tSpace0.xyz );
				float3 WorldTangent = IN.tSpace1.xyz;
				float3 WorldBiTangent = IN.tSpace2.xyz;
				float3 WorldPosition = float3(IN.tSpace0.w,IN.tSpace1.w,IN.tSpace2.w);
				float3 WorldViewDirection = _WorldSpaceCameraPos.xyz  - WorldPosition;
				

				float4 ShadowCoords = TransformWorldToShadowCoord( WorldPosition );
	
				WorldViewDirection = SafeNormalize( WorldViewDirection );

				
				float4 tex2DNode13 = SAMPLE_TEXTURE2D(_BaseColor, sampler_BaseColor, IN.uv0.xy);

				float4 tex2DNode16 = SAMPLE_TEXTURE2D(_Met, sampler_Met, IN.uv1.xy);
				
				float3 Albedo = tex2DNode13.rgb;
				float3 Normal = UnpackNormalScale( SAMPLE_TEXTURE2D(_Normal, sampler_Normal, IN.uv0.zw), 1.0f );
				float3 Emission = ( ( _Emi_Value * tex2DNode16.b ) * tex2DNode13 ).rgb;
				float3 Specular = 0.5;
				float Metallic = ( _Met_Value * tex2DNode16.r );
				float Smoothness = ( _Rou_Value * tex2DNode16.a );
				float Occlusion = ( _AO_Value * tex2DNode16.g );
				
				InputData inputData;
				inputData.positionWS = WorldPosition;
				inputData.viewDirectionWS = WorldViewDirection;
				inputData.shadowCoord = ShadowCoords;
				
				inputData.normalWS = TransformTangentToWorld(Normal, half3x3( WorldTangent, WorldBiTangent, WorldNormal ));
				inputData.normalWS = NormalizeNormalPerPixel(inputData.normalWS);

				#ifdef ASE_FOG
					inputData.fogCoord = IN.fogFactorAndVertexLight.x;
				#endif

				inputData.vertexLighting = IN.fogFactorAndVertexLight.yzw;
				inputData.bakedGI = SAMPLE_GI( IN.lightmapUVOrVertexSH.xy, IN.lightmapUVOrVertexSH.xyz, inputData.normalWS );
				
				half4 color = UniversalFragmentPBR(
					inputData, 
					Albedo, 
					Metallic, 
					Specular, 
					Smoothness, 
					Occlusion, 
					Emission, 
					1.0);
				

				#ifdef ASE_FOG
						color.rgb = MixFog(color.rgb, IN.fogFactorAndVertexLight.x);
				#endif
				
				return color;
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
			#pragma exclude_renderers d3d11_9x

			#pragma vertex vert
			#pragma fragment frag
			
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
			
			struct VertexInput
			{
				float4 vertex : POSITION;
				float3 ase_normal : NORMAL;
				
				UNITY_VERTEX_INPUT_INSTANCE_ID
			};

			struct VertexOutput
			{
				float4 clipPos : SV_POSITION;
				
				UNITY_VERTEX_INPUT_INSTANCE_ID
				UNITY_VERTEX_OUTPUT_STEREO
			};
			
			VertexOutput VertexFunction( VertexInput v )
			{
				VertexOutput o;
				UNITY_SETUP_INSTANCE_ID(v);
				UNITY_TRANSFER_INSTANCE_ID(v, o);
				UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO( o );
				
				float3 positionWS = TransformObjectToWorld( v.vertex.xyz );
				float3 normalWS = TransformObjectToWorldDir(v.ase_normal);

				float4 clipPos = TransformWorldToHClip( ApplyShadowBias( positionWS, normalWS, _MainLightPosition ) );

				#if UNITY_REVERSED_Z
					clipPos.z = min(clipPos.z, clipPos.w * UNITY_NEAR_CLIP_VALUE);
				#else
					clipPos.z = max(clipPos.z, clipPos.w * UNITY_NEAR_CLIP_VALUE);
				#endif
				o.clipPos = clipPos;
				return o;
			}

			VertexOutput vert ( VertexInput v )
			{
				return VertexFunction( v );
			}


			half4 frag(VertexOutput IN  ) : SV_TARGET
			{
				UNITY_SETUP_INSTANCE_ID( IN );
				UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX( IN );
				return 0;
			}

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
//			CBUFFER_START(UnityPerMaterial)
//            float4 _MaskColor;
//			CBUFFER_END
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
//            	UNITY_SETUP_INSTANCE_ID(v);
//				UNITY_TRANSFER_INSTANCE_ID(v, o);
//                Varyings output = (Varyings)0;
//                VertexPositionInputs vertexInput = GetVertexPositionInputs(input.positionOS.xyz);
//                output.vertex = vertexInput.positionCS;
//
//                return output;
//            }
//
//            float4 frag(Varyings input) : SV_Target
//            {
//            	UNITY_SETUP_INSTANCE_ID(v);
//                return _MaskColor;
//            }
//
//            ENDHLSL
//        }
	}
	
	
	
	SubShader
	{
		LOD 300


		Tags { "RenderPipeline"="UniversalPipeline" "RenderType"="Opaque" "Queue"="Geometry-3" }
		Cull Back

		Pass
		{
			
			Name "Forward"
			Tags { "LightMode"="UniversalForward" }
			
			Blend One Zero, One Zero
			ZWrite On
			ZTest LEqual
			Offset 0 , 0
			ColorMask RGBA
			

			HLSLPROGRAM
			#pragma target 2.0
			#define _NORMAL_DROPOFF_TS 1
			#pragma multi_compile_instancing
			#pragma multi_compile _ FOG_LINEAR
			#define ASE_FOG 1
			#define _EMISSION
//			#define _NORMALMAP 1

			#pragma prefer_hlslcc gles
			#pragma exclude_renderers d3d11_9x
//			#pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
//			#if !defined(SHADOWS_SHADOWMASK)
//				#define RECIEVE_REALTIME_SHADOWS 1
//			#endif

			#pragma vertex vert
			#pragma fragment frag

			#define SHADERPASS_FORWARD
			#define EVALUATE_SH_VERTEX
			
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
			#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/Color.hlsl"
			#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/UnityInstancing.hlsl"
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/ShaderGraphFunctions.hlsl"
			
			struct VertexInput
			{
				float4 vertex : POSITION;
				float3 ase_normal : NORMAL;
				float4 ase_tangent : TANGENT;
				float4 texcoord1 : TEXCOORD1;
				float4 ase_texcoord : TEXCOORD0;
				UNITY_VERTEX_INPUT_INSTANCE_ID
			};

			struct VertexOutput
			{
				float4 clipPos : SV_POSITION;
				float4 lightmapUVOrVertexSH : TEXCOORD0;
				half4 fogFactorAndVertexLight : TEXCOORD1;
				float3 tSpace0 : TEXCOORD3;
				float3 positionWS : TEXCOORD4;
//				float4 ase_texcoord7 : TEXCOORD7;
				float4 uv0 : TEXCOORD6;
				float2 uv1 : TEXCOORD7;
				UNITY_VERTEX_INPUT_INSTANCE_ID
				UNITY_VERTEX_OUTPUT_STEREO
			};

			CBUFFER_START(UnityPerMaterial)
			float4 _BaseColor_ST;
			float4 _Normal_ST;
			float4 _Met_ST;
			float _Emi_Value;
			float _Met_Value;
			float _Rou_Value;
			float _AO_Value;
			CBUFFER_END

			TEXTURE2D(_BaseColor);   SAMPLER(sampler_BaseColor);
			TEXTURE2D(_Normal);   SAMPLER(sampler_Normal);
			TEXTURE2D(_Met);   SAMPLER(sampler_Met);
			
			
			VertexOutput VertexFunction( VertexInput v  )
			{
				VertexOutput o = (VertexOutput)0;
				UNITY_SETUP_INSTANCE_ID(v);
				UNITY_TRANSFER_INSTANCE_ID(v, o);
				UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);

//				o.ase_texcoord7.xy = v.ase_texcoord.xy;
				
				//setting value to unused interpolator channels and avoid initialization warnings
//				o.ase_texcoord7.zw = 0;
				v.ase_normal = v.ase_normal;

				float3 positionWS = TransformObjectToWorld( v.vertex.xyz );
				float4 positionCS = TransformWorldToHClip( positionWS );

				VertexNormalInputs normalInput = GetVertexNormalInputs( v.ase_normal, v.ase_tangent );

				o.tSpace0 = normalInput.normalWS;

				OUTPUT_LIGHTMAP_UV( v.texcoord1, unity_LightmapST, o.lightmapUVOrVertexSH.xy );
				OUTPUT_SH( normalInput.normalWS.xyz, o.lightmapUVOrVertexSH.xyz );

				half3 vertexLight = VertexLighting( positionWS, normalInput.normalWS );
				#ifdef ASE_FOG
					half fogFactor = ComputeFogFactor( positionCS.z );
				#else
					half fogFactor = 0;
				#endif
				o.fogFactorAndVertexLight = half4(fogFactor, vertexLight);
				

				o.clipPos = positionCS;
				
				float2 uv_BaseColor = v.ase_texcoord.xy * _BaseColor_ST.xy + _BaseColor_ST.zw;
				o.uv0.xy=uv_BaseColor;
				float2 uv_Normal = v.ase_texcoord.xy * _Normal_ST.xy + _Normal_ST.zw;
				o.uv0.zw=uv_Normal;
				float2 uv_Met = v.ase_texcoord.xy * _Met_ST.xy + _Met_ST.zw;
				o.uv1.xy=uv_Met;
				return o;
			}
			
			VertexOutput vert ( VertexInput v )
			{
				return VertexFunction( v );
			}

			half4 frag ( VertexOutput IN  ) : SV_Target
			{
				UNITY_SETUP_INSTANCE_ID(IN);
				UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(IN);
				

				float3 WorldNormal = normalize( IN.tSpace0.xyz );
				float3 WorldPosition = IN.positionWS;
				float3 WorldViewDirection = _WorldSpaceCameraPos.xyz  - WorldPosition;
				

				float4 ShadowCoords = TransformWorldToShadowCoord( WorldPosition );
	
				WorldViewDirection = SafeNormalize( WorldViewDirection );

				
				float4 tex2DNode13 = SAMPLE_TEXTURE2D(_BaseColor, sampler_BaseColor, IN.uv0.xy);

				float4 tex2DNode16 = SAMPLE_TEXTURE2D(_Met, sampler_Met, IN.uv1.xy);
				
				float3 Albedo = tex2DNode13.rgb;
				float3 Normal = UnpackNormalScale( SAMPLE_TEXTURE2D(_Normal, sampler_Normal, IN.uv0.zw), 1.0f );
				float3 Emission = ( ( _Emi_Value * tex2DNode16.b ) * tex2DNode13 ).rgb;
				float3 Specular = 0.5;
				float Metallic = ( _Met_Value * tex2DNode16.r );
				float Smoothness = ( _Rou_Value * tex2DNode16.a );
				float Occlusion = ( _AO_Value * tex2DNode16.g );
				
				InputData inputData;
				inputData.positionWS = WorldPosition;
				inputData.viewDirectionWS = WorldViewDirection;
				inputData.shadowCoord = ShadowCoords;
				inputData.normalWS = WorldNormal;

				#ifdef ASE_FOG
					inputData.fogCoord = IN.fogFactorAndVertexLight.x;
				#endif

				inputData.vertexLighting = IN.fogFactorAndVertexLight.yzw;
				inputData.bakedGI = SAMPLE_GI( IN.lightmapUVOrVertexSH.xy, IN.lightmapUVOrVertexSH.xyz, inputData.normalWS );

				half4 color = UniversalFragmentBlinnPhong(inputData,Albedo,half4(Specular,0),Smoothness,Emission,1,0);

				#ifdef ASE_FOG
						color.rgb = MixFog(color.rgb, IN.fogFactorAndVertexLight.x);
				#endif
				
				return color;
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
			#pragma exclude_renderers d3d11_9x

			#pragma vertex vert
			#pragma fragment frag
			
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
			
			struct VertexInput
			{
				float4 vertex : POSITION;
				float3 ase_normal : NORMAL;
				
				UNITY_VERTEX_INPUT_INSTANCE_ID
			};

			struct VertexOutput
			{
				float4 clipPos : SV_POSITION;
				
				UNITY_VERTEX_INPUT_INSTANCE_ID
				UNITY_VERTEX_OUTPUT_STEREO
			};
			
			VertexOutput VertexFunction( VertexInput v )
			{
				VertexOutput o;
				UNITY_SETUP_INSTANCE_ID(v);
				UNITY_TRANSFER_INSTANCE_ID(v, o);
				UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO( o );
				
				float3 positionWS = TransformObjectToWorld( v.vertex.xyz );
				float3 normalWS = TransformObjectToWorldDir(v.ase_normal);

				float4 clipPos = TransformWorldToHClip( ApplyShadowBias( positionWS, normalWS, _MainLightPosition ) );

				#if UNITY_REVERSED_Z
					clipPos.z = min(clipPos.z, clipPos.w * UNITY_NEAR_CLIP_VALUE);
				#else
					clipPos.z = max(clipPos.z, clipPos.w * UNITY_NEAR_CLIP_VALUE);
				#endif
				o.clipPos = clipPos;
				return o;
			}

			VertexOutput vert ( VertexInput v )
			{
				return VertexFunction( v );
			}


			half4 frag(VertexOutput IN  ) : SV_TARGET
			{
				UNITY_SETUP_INSTANCE_ID( IN );
				UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX( IN );
				return 0;
			}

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
//			CBUFFER_START(UnityPerMaterial)
//            float4 _MaskColor;
//			CBUFFER_END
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
//            	UNITY_SETUP_INSTANCE_ID(v);
//				UNITY_TRANSFER_INSTANCE_ID(v, o);
//                Varyings output = (Varyings)0;
//                VertexPositionInputs vertexInput = GetVertexPositionInputs(input.positionOS.xyz);
//                output.vertex = vertexInput.positionCS;
//
//                return output;
//            }
//
//            float4 frag(Varyings input) : SV_Target
//            {
//            	UNITY_SETUP_INSTANCE_ID(v);
//                return _MaskColor;
//            }
//
//            ENDHLSL
//        }
	}
	Fallback "Hidden/InternalErrorShader"
	
}
