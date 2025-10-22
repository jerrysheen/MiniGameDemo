Shader "Elex/Mob/ASE_Mob_Hero_Shader"
{
	Properties
	{
		_BaseColor("BaseColor", 2D) = "white" {}
		_Alpha("Alpha",Range(0,1))=1
		_Normal("Normal", 2D) = "bump" {}
		[Toggle]_FresnelSwitch("FresnelSwitch", Float) = 1
		[HDR]_FresnelColor("FresnelColor", Color) = (0.1452894,0,1,0)
		_FresnelScale("FresnelScale", Range( 0 , 2)) = 1
		_FresnelPower("FresnelPower", Range( 0 , 4)) = 3
		_FresnelBlend("FresnelBlend", Range( 0 , 1)) = 0
		_RouValue("RouValue", Range( 0 , 2)) = 0
		
		[Toggle]_UVAnimation("开启V方向纹理动画", Float) = 0
		_UVSpeed("动画播放速度", Float) = 0
		[HDR] _EmissionColor("Emission Color", Color) = (0,0,0)
		[HDR] _RimColor("Rim Color", Color) = (0,0,0)
		_RimPower("Rim Power", Float) = 2
		
		[Toggle(_USE_EMISSION_MAP)]_USE_EMISSION_MAP("是否启用自发光贴图",int) = 0
		_EmissionMap("EmissionMap", 2D) = "white" {}
		[ToggleOff] _EnvironmentReflections("Environment Reflections", Float) = 0
		[ToggleUI]_ZWrite("ZWrite", Float) = 1
		[Enum(UnityEngine.Rendering.BlendMode)]_SrcBlend("Src Blend", Float) = 1
        [Enum(UnityEngine.Rendering.BlendMode)]_DstBlend("Dst Blend", Float) = 0
	
		//used for edgeMask pass
//		[HideInInspector] _MaskColor("Mask Color", Color) = (1, 1, 1, 1)
	}

	SubShader
	{
		LOD 500
		

		Tags { "RenderPipeline"="UniversalPipeline" "RenderType"="Opaque" "Queue"="Geometry+4"  }
		Cull Back
		HLSLINCLUDE
		#pragma target 2.0
		ENDHLSL

		Pass
		{
			
			Name "Forward"
			Tags { "LightMode"="UniversalForward" }
			ZWrite[_ZWrite]
			Blend[_SrcBlend][_DstBlend]
			//Blend One Zero, One Zero
			ZWrite On
			ZTest LEqual
			Offset 0 , 0
			ColorMask RGBA
			

			HLSLPROGRAM
			#pragma multi_compile_instancing
			#pragma multi_compile _ FOG_LINEAR
			#define _NORMALMAP 1

			#pragma prefer_hlslcc gles
			#pragma exclude_renderers d3d11_9x
			
			#pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
			#pragma multi_compile _ LIGHTMAP_ON
			#pragma multi_compile _ SHADOWS_SHADOWMASK
			#pragma multi_compile _ LIGHTMAP_SHADOW_MIXING
			#pragma shader_feature_local_fragment _USE_EMISSION_MAP
			
			//#pragma enable_d3d11_debug_symbols

			#pragma vertex vert
			#pragma fragment frag

			#if !defined(SHADOWS_SHADOWMASK)
                #define RECIEVE_REALTIME_SHADOWS 1
            #endif
			#define SHADERPASS_FORWARD
			
			#define EVALUATE_SH_VERTEX
			#pragma shader_feature_local_fragment _ENVIRONMENTREFLECTIONS_OFF
			
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
			#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/Color.hlsl"
			#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/UnityInstancing.hlsl"
			
			struct VertexInput
			{
				float4 positionOS : POSITION;
				float3 normalOS : NORMAL;
				float4 tangentOS : TANGENT;
				float2 texcoord0 : TEXCOORD0;
				float2 staticLightmapUV    : TEXCOORD1;
				UNITY_VERTEX_INPUT_INSTANCE_ID
			};

			struct VertexOutput
			{
				float4 positionCS : SV_POSITION;
				half fogFactor : TEXCOORD1;
				float4 tSpace0 : TEXCOORD2;
				float4 tSpace1 : TEXCOORD3;
				float4 tSpace2 : TEXCOORD4;
				float4 texcoord0 : TEXCOORD5;
				DECLARE_LIGHTMAP_OR_SH(staticLightmapUV, vertexSH, 6);
				UNITY_VERTEX_INPUT_INSTANCE_ID
			};

			CBUFFER_START(UnityPerMaterial)
			float4 _BaseColor_ST;
			float4 _FresnelColor;
			float4 _Normal_ST;
			float4 _EmissionColor;
			float4 _RimColor;
			float _FresnelScale;
			float _FresnelPower;
			float _FresnelBlend;
			float _RouValue;
			float _UVSpeed;
			float _RimPower;
			half _Alpha;
			half _FresnelSwitch;
			half _UVAnimation;
			CBUFFER_END

			TEXTURE2D(_BaseColor);       SAMPLER(sampler_BaseColor);
			TEXTURE2D(_Normal);       SAMPLER(sampler_Normal);
			TEXTURE2D(_EmissionMap);       SAMPLER(sampler_EmissionMap);

			
			VertexOutput vert( VertexInput v  )
			{
				VertexOutput o = (VertexOutput)0;
				UNITY_SETUP_INSTANCE_ID(v);
				UNITY_TRANSFER_INSTANCE_ID(v, o);

				o.texcoord0.xy = TRANSFORM_TEX(v.texcoord0.xy,_BaseColor);
				o.texcoord0.zw = TRANSFORM_TEX(v.texcoord0.xy,_Normal);

				float3 positionWS = TransformObjectToWorld( v.positionOS.xyz );
				float4 positionCS = TransformWorldToHClip( positionWS );

				VertexNormalInputs normalInput = GetVertexNormalInputs( v.normalOS, v.tangentOS );

				o.tSpace0 = float4( normalInput.normalWS, positionWS.x);
				o.tSpace1 = float4( normalInput.tangentWS, positionWS.y);
				o.tSpace2 = float4( normalInput.bitangentWS, positionWS.z);

				o.fogFactor = ComputeFogFactor( positionCS.z );
				
				o.positionCS = positionCS;
				
				
				OUTPUT_LIGHTMAP_UV(v.staticLightmapUV, unity_LightmapST, o.staticLightmapUV);
				OUTPUT_SH(normalInput.normalWS.xyz, o.vertexSH);
				
				return o;
			}
			
			half4 frag ( VertexOutput IN  ) : SV_Target
			{
				UNITY_SETUP_INSTANCE_ID(IN);
				float3 normalWS = normalize( IN.tSpace0.xyz );
				float3 tangentWS = IN.tSpace1.xyz;
				float3 bitangentWS = IN.tSpace2.xyz;
				float3 positionWS = float3(IN.tSpace0.w,IN.tSpace1.w,IN.tSpace2.w);
				float3 WorldViewDirection =SafeNormalize(GetWorldSpaceViewDir(positionWS));
				
				float2 texCoord = IN.texcoord0.xy;
				texCoord.y += _UVAnimation ? _Time * _UVSpeed : 0.0f; 

				float4 bcolor = SAMPLE_TEXTURE2D( _BaseColor,sampler_BaseColor, texCoord);
				
				float NdotV = dot( normalWS, WorldViewDirection );
				float fresnel = ( 0.0 + _FresnelScale * pow( 1.0 - NdotV, _FresnelPower ) );
				
				float4 layeredBlend = ( lerp( bcolor,_FresnelColor , _FresnelBlend ) );
				
				float3 Albedo = ( bcolor + (( _FresnelSwitch )?( ( fresnel * layeredBlend ) ):( float4( 0,0,0,0 ) )) ).rgb;
				
				float2 uv_Normal = IN.texcoord0.zw;
				float3 Normal = UnpackNormalScale( SAMPLE_TEXTURE2D( _Normal,sampler_Normal, uv_Normal ), 1.0f );

				float3 Emission = _EmissionColor.rgb;
				#if defined(_USE_EMISSION_MAP)
					 Emission = SAMPLE_TEXTURE2D( _EmissionMap,sampler_EmissionMap, texCoord).rgb * _EmissionColor.rgb;
				#endif
				
				float3 Specular = 0.5;
				float Metallic = 0;
				float Smoothness = ( _RouValue * bcolor.a );
				float Occlusion = 1;
				float Alpha = _Alpha;

				InputData inputData;
				inputData.positionWS = positionWS;
				inputData.viewDirectionWS = WorldViewDirection;

				inputData.normalWS = TransformTangentToWorld(Normal, half3x3( tangentWS, bitangentWS, normalWS ));
				inputData.normalWS = NormalizeNormalPerPixel(inputData.normalWS);

				inputData.fogCoord = IN.fogFactor;
				inputData.bakedGI = SAMPLE_GI(IN.staticLightmapUV, IN.vertexSH, inputData.normalWS);
				inputData.shadowMask = SAMPLE_SHADOWMASK(IN.staticLightmapUV);
				
				#if defined(MAIN_LIGHT_CALCULATE_SHADOWS)
			        inputData.shadowCoord = TransformWorldToShadowCoord(inputData.positionWS);
			    #else
			        inputData.shadowCoord = float4(0, 0, 0, 0);
			    #endif

				half4 color = UniversalFragmentPBR(
					inputData, 
					Albedo, 
					Metallic, 
					Specular, 
					Smoothness, 
					Occlusion, 
					Emission, 
					Alpha);

				color.rgb += _RimColor * (pow(1.0 - NdotV, _RimPower));
				color.rgb = MixFog(color.rgb, IN.fogFactor);
				
				return color;
			}

			ENDHLSL
		}

		Pass
        {
            Name "ShadowCaster"
            Tags
            {
                "LightMode" = "ShadowCaster"
            }

            // -------------------------------------
            // Render State Commands
            ZWrite On
            ZTest LEqual
            ColorMask 0
            Cull[_Cull]

            HLSLPROGRAM
            #pragma target 2.0
            #pragma multi_compile_instancing
            
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
			#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/UnityInstancing.hlsl"

            struct VertexInput
			{
				float4 positionOS : POSITION;
				UNITY_VERTEX_INPUT_INSTANCE_ID
			};

			struct VertexOutput
			{
				float4 positionCS : SV_POSITION;
				UNITY_VERTEX_INPUT_INSTANCE_ID
			};



            // -------------------------------------
            // Shader Stages
            #pragma vertex ShadowPassVertex
            #pragma fragment ShadowPassFragment

			VertexOutput ShadowPassVertex(VertexInput input)
			{
				VertexOutput output;
				UNITY_SETUP_INSTANCE_ID(input);

				output.positionCS = TransformObjectToHClip(input.positionOS);
				return output;
			}

			half4 ShadowPassFragment(VertexOutput input) : SV_TARGET
			{
				return 0;
			}
            
            ENDHLSL
        }
		
		// This pass it not used during regular rendering, only for lightmap baking.
        Pass
        {
	        Name "Meta"
            Tags
            {
                "LightMode" = "Meta"
            }

            // -------------------------------------
            // Render State Commands
            Cull Off

            HLSLPROGRAM
            #pragma target 2.0

            // -------------------------------------
            // Shader Stages
            #pragma vertex UniversalVertexMeta
            #pragma fragment UniversalFragmentMetaSimple

            // -------------------------------------
            // Material Keywords
            #pragma shader_feature_local_fragment _EMISSION
            #pragma shader_feature_local_fragment _SPECGLOSSMAP
            #pragma shader_feature EDITOR_VISUALIZATION

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
   //          CBUFFER_START(UnityPerMaterial)
			// float4 _BaseColor_ST;
			// float4 _FresnelColor;
			// float4 _Normal_ST;
			// half4 _EmissionColor;
			// float _FresnelScale;
			// float _FresnelPower;
			// float _FresnelBlend;
			// float _RouValue;
			// float _UVSpeed;
			// half _FresnelSwitch;
			// half _UVAnimation;
			// CBUFFER_END

            CBUFFER_START(UnityPerMaterial)
			float4 _BaseColor_ST;
			float4 _FresnelColor;
			float4 _Normal_ST;
			float4 _EmissionColor;
			float4 _RimColor;
			float _FresnelScale;
			float _FresnelPower;
			float _FresnelBlend;
			float _RouValue;
			float _UVSpeed;
			float _RimPower;
			half _Alpha;
			half _FresnelSwitch;
			half _UVAnimation;
			CBUFFER_END

			TEXTURE2D(_BaseColor);       SAMPLER(sampler_BaseColor);

            #define _BaseMap _BaseColor

            // -------------------------------------
            // Includes
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/UniversalMetaPass.hlsl"

			half4 UniversalFragmentMetaSimple(Varyings input) : SV_Target
			{
			    float2 uv = input.uv;
			    MetaInput metaInput;
			    metaInput.Albedo = SAMPLE_TEXTURE2D(_BaseColor, sampler_BaseColor, uv).rgb;
			    metaInput.Emission = _EmissionColor.rgb;

			    return UniversalFragmentMeta(input, metaInput);
			}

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
            #pragma target 2.0gi

            #pragma vertex vert
            #pragma fragment frag

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
			// CBUFFER_START(UnityPerMaterial)
   //          float4 _MaskColor;
			// CBUFFER_END
            
            struct Attributes
            {
                float4 positionOS : POSITION;
            };

            struct Varyings
            {
                float4 vertex : SV_POSITION;
            };

            Varyings vert(Attributes input)
            {
            	UNITY_SETUP_INSTANCE_ID(v);
				UNITY_TRANSFER_INSTANCE_ID(v, o);
                Varyings output = (Varyings)0;
                VertexPositionInputs vertexInput = GetVertexPositionInputs(input.positionOS.xyz);
                output.vertex = vertexInput.positionCS;

                return output;
            }

            float4 frag(Varyings input) : SV_Target
            {
            	UNITY_SETUP_INSTANCE_ID(v);
                return float4(1,1,1,1);
            }

            ENDHLSL
        }
	}

	SubShader
	{
		LOD 300
		

		Tags { "RenderPipeline"="UniversalPipeline" "RenderType"="Opaque" "Queue"="Geometry" }
		Cull Back
		HLSLINCLUDE
		#pragma target 2.0
		ENDHLSL

		Pass
		{
			
			Name "Forward"
			Tags { "LightMode"="UniversalForward" }
			ZWrite[_ZWrite]
			Blend[_SrcBlend][_DstBlend]
			//Blend One Zero, One Zero
			ZWrite On
			ZTest LEqual
			Offset 0 , 0
			ColorMask RGBA
			

			HLSLPROGRAM
			#pragma multi_compile_instancing
			#pragma multi_compile _ FOG_LINEAR
//			#define _NORMALMAP 1

			#pragma prefer_hlslcc gles
			#pragma exclude_renderers d3d11_9x
			
//			#pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
			#pragma multi_compile _ LIGHTMAP_ON
			#pragma multi_compile _ SHADOWS_SHADOWMASK
			
			//#pragma enable_d3d11_debug_symbols

			#pragma vertex vert
			#pragma fragment frag

//			#if !defined(SHADOWS_SHADOWMASK)
//                #define RECIEVE_REALTIME_SHADOWS 1 
//            #endif
			#define _SPECULAR_COLOR
			#define SHADERPASS_FORWARD
			#define EVALUATE_SH_VERTEX
			
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
			#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/Color.hlsl"
			#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/UnityInstancing.hlsl"
			
			struct VertexInput
			{
				float4 positionOS : POSITION;
				float3 normalOS : NORMAL;
				float4 tangentOS : TANGENT;
				float2 texcoord0 : TEXCOORD0;
				float2 staticLightmapUV    : TEXCOORD1;
				UNITY_VERTEX_INPUT_INSTANCE_ID
			};

			struct VertexOutput
			{
				float4 positionCS : SV_POSITION;
				half fogFactor : TEXCOORD1;
				float3 tSpace0 : TEXCOORD2;
				float3 positionWS : TEXCOORD3;
				float4 texcoord0 : TEXCOORD5;
				DECLARE_LIGHTMAP_OR_SH(staticLightmapUV, vertexSH, 6);
				UNITY_VERTEX_INPUT_INSTANCE_ID
			};

			CBUFFER_START(UnityPerMaterial)
			float4 _BaseColor_ST;
			float4 _FresnelColor;
			float4 _Normal_ST;
			float4 _EmissionColor;
			float4 _RimColor;
			float _FresnelScale;
			float _FresnelPower;
			float _FresnelBlend;
			float _RouValue;
			float _UVSpeed;
			half _Alpha;
			half _FresnelSwitch;
			half _UVAnimation;
			CBUFFER_END

			TEXTURE2D(_BaseColor);       SAMPLER(sampler_BaseColor);
			TEXTURE2D(_Normal);       SAMPLER(sampler_Normal);

			
			VertexOutput vert( VertexInput v  )
			{
				VertexOutput o = (VertexOutput)0;
				UNITY_SETUP_INSTANCE_ID(v);
				UNITY_TRANSFER_INSTANCE_ID(v, o);

				o.texcoord0.xy = TRANSFORM_TEX(v.texcoord0.xy,_BaseColor);
				o.texcoord0.zw = TRANSFORM_TEX(v.texcoord0.xy,_Normal);

				float3 positionWS = TransformObjectToWorld( v.positionOS.xyz );
				float4 positionCS = TransformWorldToHClip( positionWS );

				VertexNormalInputs normalInput = GetVertexNormalInputs( v.normalOS, v.tangentOS );

				o.tSpace0 = normalInput.normalWS;
				o.positionWS=positionWS;
				o.fogFactor = ComputeFogFactor( positionCS.z );
				
				o.positionCS = positionCS;

				OUTPUT_LIGHTMAP_UV(v.staticLightmapUV, unity_LightmapST, o.staticLightmapUV);
				OUTPUT_SH(normalInput.normalWS.xyz, o.vertexSH);
				
				return o;
			}
			
			half4 frag ( VertexOutput IN  ) : SV_Target
			{
				UNITY_SETUP_INSTANCE_ID(IN);
				float3 normalWS = normalize( IN.tSpace0.xyz );
				float3 positionWS = IN.positionWS;
				float3 WorldViewDirection =SafeNormalize(GetWorldSpaceViewDir(positionWS));
				
				float2 texCoord = IN.texcoord0.xy;
				texCoord.y += _UVAnimation ? _Time * _UVSpeed : 0.0f; 

				float4 bcolor = SAMPLE_TEXTURE2D( _BaseColor,sampler_BaseColor, texCoord);
				
				float NdotV = dot( normalWS, WorldViewDirection );
				float fresnel = ( 0.0 + _FresnelScale * pow( 1.0 - NdotV, _FresnelPower ) );
				
				float4 layeredBlend = ( lerp( bcolor,_FresnelColor , _FresnelBlend ) );
				
				float3 Albedo = ( bcolor + (( _FresnelSwitch )?( ( fresnel * layeredBlend ) ):( float4( 0,0,0,0 ) )) ).rgb;
				
				float2 uv_Normal = IN.texcoord0.zw;

				InputData inputData;
				inputData.positionWS = positionWS;
				inputData.viewDirectionWS = WorldViewDirection;

				inputData.normalWS = normalWS;

				inputData.fogCoord = IN.fogFactor;
				inputData.bakedGI = SAMPLE_GI(IN.staticLightmapUV, IN.vertexSH, inputData.normalWS);
				inputData.shadowMask = SAMPLE_SHADOWMASK(IN.staticLightmapUV);
				
				#if defined(MAIN_LIGHT_CALCULATE_SHADOWS)
			        inputData.shadowCoord = TransformWorldToShadowCoord(inputData.positionWS);
			    #else
			        inputData.shadowCoord = float4(0, 0, 0, 0);
			    #endif
				
				//half4 color = UniversalFragmentBlinnPhong(inputData, surfaceData);
				half4 color = UniversalFragmentBlinnPhong( inputData, Albedo.xyz, half4(0.0f, 0.0f, 0.0f, 0.0f), 0.3f, half3(0, 0, 0), _Alpha, inputData.normalWS.xyz);

				color.rgb += _RimColor * (pow(1.0 - NdotV, 1.5));
				color.rgb = MixFog(color.rgb, IN.fogFactor);
				
				return color;
			}

			ENDHLSL
		}

		Pass
        {
            Name "ShadowCaster"
            Tags
            {
                "LightMode" = "ShadowCaster"
            }

            // -------------------------------------
            // Render State Commands
            ZWrite On
            ZTest LEqual
            ColorMask 0
            Cull[_Cull]

            HLSLPROGRAM
            #pragma target 2.0
            #pragma multi_compile_instancing
            
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
			#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/UnityInstancing.hlsl"

            struct VertexInput
			{
				float4 positionOS : POSITION;
				UNITY_VERTEX_INPUT_INSTANCE_ID
			};

			struct VertexOutput
			{
				float4 positionCS : SV_POSITION;
				UNITY_VERTEX_INPUT_INSTANCE_ID
			};



            // -------------------------------------
            // Shader Stages
            #pragma vertex ShadowPassVertex
            #pragma fragment ShadowPassFragment

			VertexOutput ShadowPassVertex(VertexInput input)
			{
				VertexOutput output;
				UNITY_SETUP_INSTANCE_ID(input);

				output.positionCS = TransformObjectToHClip(input.positionOS);
				return output;
			}

			half4 ShadowPassFragment(VertexOutput input) : SV_TARGET
			{
				return 0;
			}
            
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
			// CBUFFER_START(UnityPerMaterial)
   //          float4 _MaskColor;
			// CBUFFER_END
            CBUFFER_START(UnityPerMaterial)
			float4 _BaseColor_ST;
			float4 _FresnelColor;
			float4 _Normal_ST;
			float4 _EmissionColor;
			float4 _RimColor;
			float _FresnelScale;
			float _FresnelPower;
			float _FresnelBlend;
			float _RouValue;
			float _UVSpeed;
			half _Alpha;
			half _FresnelSwitch;
			half _UVAnimation;
			CBUFFER_END
            struct Attributes
            {
                float4 positionOS : POSITION;
            };

            struct Varyings
            {
                float4 vertex : SV_POSITION;
            };

            Varyings vert(Attributes input)
            {
            	UNITY_SETUP_INSTANCE_ID(v);
				UNITY_TRANSFER_INSTANCE_ID(v, o);
                Varyings output = (Varyings)0;
                VertexPositionInputs vertexInput = GetVertexPositionInputs(input.positionOS.xyz);
                output.vertex = vertexInput.positionCS;

                return output;
            }

            float4 frag(Varyings input) : SV_Target
            {
            	UNITY_SETUP_INSTANCE_ID(v);
                return float4(1,1,1,1);
            }

            ENDHLSL
        }
	}
//	CustomEditor "UnityEditor.ShaderGraph.PBRMasterGUI"
	Fallback "Hidden/InternalErrorShader"
}
	
