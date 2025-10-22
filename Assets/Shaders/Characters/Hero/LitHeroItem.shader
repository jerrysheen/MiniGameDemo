Shader "Elex/Hero/LitHeroItem"
{
    Properties
    {
        [COMMON][MaterialToggle(UNIQUESHADOW)] _Toggle("Enable Unique Shadow", Float) = 0
        // 用来区分当前选择的是哪个shader，比方说皮肤，还是头发，主要用在shadergui上
        [HideInInspector]_MATERIAL_TYPE("_MATERIAL_TYPE", Float) = 1.0
        [COMMON][Enum(Double Sided,0,Back,1,Front,2)] _Cull ("Render Mode", Float) = 1
        [COMMON][Enum(UnityEngine.Rendering.BlendMode)]_SrcBlend("Src Blend",Float) = 0
        [COMMON][Enum(UnityEngine.Rendering.BlendMode)]_DstBlend("Dst Blend",Float) = 0
        [COMMON][Enum(On,1,Off,0)]_Zwrite("_Zwrite", Float) = 0
        [COMMON][Toggle(_ALPHATEST_ON)] _AlphaTestON("_AlphaTestON", Float) = 0.0

        [COMMON]_Tint("Base Color", Color) = (1, 1, 1, 1)
        [COMMON][MainTexture] _BaseMap("Albedo", 2D) = "white" {}

        [COMMON]_Cutoff("Alpha Cutoff", Range(0.0, 1.0)) = 0.0

        [COMMON]_Smoothness("Smoothness", Range(0.0, 1.0)) = 0.5
        [COMMON] _Metallic("Metallic", Range(0.0, 1.0)) = 0.0
        [COMMON] _OcclusionStrength("AO Strength", Range(0.0, 1.0)) = 1.0
        [COMMON]_MetallicGlossMap("Metallic", 2D) = "white" {}
        [COMMON]_BumpScale("Bump Scale", Float) = 1.0
        [COMMON]_BumpMap("Normal Map", 2D) = "bump" {}
        
        [COMMON]_FresnelColor("FresnelColor", Color) = (0,0,0,0)
		[COMMON]_FresnelScale("FresnelScale", Range( 0 , 2)) = 0
		[COMMON]_FresnelPower("FresnelPower", Range( 0 , 4)) = 0
		[COMMON]_FresnelBlend("FresnelBlend", Range( 0 , 1)) = 0
		[COMMON]_EmissionValue("EmissionValue", Range( 0 , 5)) = 0
        
        
        [COMMON]_EyeCubeMap ("Reflection Cube", CUBE) = "" {}
        [COMMON]_BaseVec ("BaseVec",vector)=(0,1,0,0)
        //[Eye]_Rotate("Rotate", Range(0.0, 6.4)) =  0.0
        [COMMON]_EyeCubeAtten("Cube Atten", Range(0.0, 1.0)) =  0.0
        [COMMON]_EyeCubeLODOffSet("CubeMap Blur Rate", Range(0.0, 5)) =  0.0
        
        [COMMON][ToggleOff] _SpecularHighlights("Specular Highlights", Float) = 1.0
        [COMMON][ToggleOff] _EnvironmentReflections("Environment Reflections", Float) = 1.0
        [COMMON]_LocalShadowAtten("LocalShadowAtten",float)=1



                // won't show in inspector
        [HideInInspector][ToggleUI] _CastShadow("Cast Shadows", Float) = 1.0
        [ToggleUI] _ReceiveShadows("Receive Shadows", Float) = 1.0
        [HideInInspector]_WorkflowMode("WorkflowMode", Float) = 1.0
        [HideInInspector] _Color("Base Color", Color) = (1, 1, 1, 1)
        [HideInInspector] [MainColor] _BaseColor("Color", Color) = (1,1,1,1)
        [HideInInspector] _Surface("__surface", Float) = 0.0
        [Toggle(Anisotropy)]_anisotropy("Anisotropy",float)=0
        [COMMON][hdr] _EmissionColor("Emssive Color", Color) = (0, 0, 0, 0) 

    }

    SubShader
    {
        // Universal Pipeline tag is required. If Universal render pipeline is not set in the graphics settings
        // this Subshader will fail. One can add a subshader below or fallback to Standard built-in to make this
        // material work with both Universal Render Pipeline and Builtin Unity Pipeline
        Tags
        {
            "RenderType" = "Opaque"
        	"Queue"="Geometry+3"
            "RenderPipeline" = "UniversalPipeline"
            "UniversalMaterialType" = "Lit"
            "IgnoreProjector" = "True"
        }
        LOD 500

        // ------------------------------------------------------------------
        //  Forward pass. Shades all light in a single pass. GI + emission + Fog
        Pass
        {
            // Lightmode matches the ShaderPassName set in UniversalRenderPipeline.cs. SRPDefaultUnlit and passes with
            // no LightMode tag are also rendered by Universal Render Pipeline
            Name "ForwardLit"
            Tags
            {
                "LightMode" = "UniversalForward"
            }
            

            // -------------------------------------
            // Render State Commands
            Blend[_SrcBlend][_DstBlend]
            ZWrite[_Zwrite]
            //Cull[_Cull]
            //AlphaToMask[_AlphaToMask]
            Cull [_Cull]
            //Zwrite on
            //Blend SrcAlpha OneMinusSrcAlpha

            HLSLPROGRAM
            #pragma target 2.0

            // -------------------------------------
            // Shader Stages
            #pragma vertex LitPassVertex
            #pragma fragment LitPassFragmentStandardPBR

            // -------------------------------------
            // Material Keywords
            #pragma shader_feature_local _RECEIVE_SHADOWS_OFF
            #pragma shader_feature_local_fragment _SURFACE_TYPE_TRANSPARENT
            #pragma shader_feature_local_fragment _ALPHATEST_ON
            //#pragma shader_feature_local_fragment _ _ALPHAPREMULTIPLY_ON _ALPHAMODULATE_ON
            //#pragma shader_feature_local_fragment _EMISSION
            #pragma shader_feature_local_fragment _METALLICSPECGLOSSMAP
            #pragma shader_feature_local_fragment _SMOOTHNESS_TEXTURE_ALBEDO_CHANNEL_A
            #pragma shader_feature_local_fragment _SPECULARHIGHLIGHTS_OFF
            #pragma shader_feature_local_fragment _ENVIRONMENTREFLECTIONS_OFF
            //#define _ENVIRONMENTREFLECTIONS_OFF
            //#pragma shader_feature_local_fragment _SPECULAR_SETUP

            // -------------------------------------
            // Universal Pipeline keywords
            #pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
            #pragma multi_compile _ _ADDITIONAL_LIGHTS
            #pragma multi_compile _ EVALUATE_SH_MIXED
            #pragma multi_compile _ LIGHTMAP_SHADOW_MIXING
            // #pragma multi_compile_fragment _ _REFLECTION_PROBE_BLENDING
            // #pragma multi_compile_fragment _ _REFLECTION_PROBE_BOX_PROJECTION
            #include_with_pragmas "Packages/com.unity.render-pipelines.universal/ShaderLibrary/RenderingLayers.hlsl"


            // -------------------------------------
            // Unity defined keywords
            #pragma multi_compile _ FOG_LINEAR

            // -------------------------------------
            // self Shadow
            #pragma multi_compile _ SUPPORT_SHADOWMAP
            #pragma multi_compile _ UNIQUESHADOW
            #if defined UNIQUESHADOW
                #define _RECEIVE_SHADOWS_OFF
            #endif

            //#if !defined(SHADOWS_SHADOWMASK)
                #define RECIEVE_REALTIME_SHADOWS 1
            //#endif

            //--------------------------------------
            // GPU Instancing
            #pragma multi_compile_instancing
            #pragma instancing_options renderinglayer
            #include_with_pragmas "Packages/com.unity.render-pipelines.universal/ShaderLibrary/DOTS.hlsl"
            //#pragma shader_feature_local _ _DEBUG_TONE_TONE  _DEBUG_TONE_NEW
            #define _NORMALMAP;
            #define _EMISSION;
            //#define _OCCLUSIONMAP;
            #include "Include/LitHero_Input.hlsl"
            #include "Include/LitHero_Forward.hlsl"
            ENDHLSL
        }
        
        UsePass "Universal Render Pipeline/UniqueShadowCaster/UniqueShadowCaster"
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

            // -------------------------------------
            // Shader Stages
            #pragma vertex ShadowPassVertex
            #pragma fragment ShadowPassFragment

            // -------------------------------------
            // Material Keywords
            #pragma shader_feature_local_fragment _ALPHATEST_ON

            //--------------------------------------
            // GPU Instancing
            #pragma multi_compile_instancing
            #include_with_pragmas "Packages/com.unity.render-pipelines.universal/ShaderLibrary/DOTS.hlsl"
            

            // -------------------------------------
            // Includes
            #include "Include/LitHero_Input.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/Shaders/ShadowCasterPass.hlsl"
            ENDHLSL
        }

        Pass
        {
            Name "DepthOnly"
            Tags
            {
                "LightMode" = "DepthOnly"
            }

            // -------------------------------------
            // Render State Commands
            ZWrite On
            ColorMask R
            Cull[_Cull]

            HLSLPROGRAM
            #pragma target 2.0

            // -------------------------------------
            // Shader Stages
            #pragma vertex DepthOnlyVertex
            #pragma fragment DepthOnlyFragment

            // -------------------------------------
            // Material Keywords
            #pragma shader_feature_local_fragment _ALPHATEST_ON
            
            //--------------------------------------
            // GPU Instancing
            #pragma multi_compile_instancing
            #include_with_pragmas "Packages/com.unity.render-pipelines.universal/ShaderLibrary/DOTS.hlsl"

            // -------------------------------------
            // Includes
            #include "Include/LitHero_Input.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/Shaders/DepthOnlyPass.hlsl"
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
            #pragma fragment UniversalFragmentMetaLit

            // -------------------------------------
            // Material Keywords
            #pragma shader_feature_local_fragment _SPECULAR_SETUP
            #pragma shader_feature_local_fragment _EMISSION
            #pragma shader_feature_local_fragment _METALLICSPECGLOSSMAP
            #pragma shader_feature_local_fragment _ALPHATEST_ON
            #pragma shader_feature_local_fragment _ _SMOOTHNESS_TEXTURE_ALBEDO_CHANNEL_A
            #pragma shader_feature_local _ _DETAIL_MULX2 _DETAIL_SCALED
            #pragma shader_feature_local_fragment _SPECGLOSSMAP
            #pragma shader_feature EDITOR_VISUALIZATION

            // -------------------------------------
            // Includes
            #include "Include/LitHero_Input.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/Shaders/LitMetaPass.hlsl"

            ENDHLSL
        }
		Pass
		{
			
			Name "EdgeMask"
			Tags { "LightMode"="EdgeMask" }
			
            Blend[_SrcBlend][_DstBlend]
            ZWrite[_Zwrite]
            //Cull[_Cull]
            //AlphaToMask[_AlphaToMask]
            Cull [_Cull]
			ColorMask RGBA
			
			HLSLPROGRAM
			#pragma multi_compile_instancing
			
			#pragma vertex vert
			#pragma fragment frag

			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
			#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/Color.hlsl"
			#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/UnityInstancing.hlsl"
			#include "Include/LitHero_Input.hlsl"
			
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
			
			VertexOutput vert( VertexInput v  )
			{
				VertexOutput o = (VertexOutput)0;
				UNITY_SETUP_INSTANCE_ID(v);
				UNITY_TRANSFER_INSTANCE_ID(v, o);
				
				float3 positionWS = TransformObjectToWorld( v.positionOS.xyz );
				float4 positionCS = TransformWorldToHClip( positionWS );
				
				o.positionCS = positionCS;
				
				return o;
			}
			
			half4 frag ( VertexOutput IN  ) : SV_Target
			{
				UNITY_SETUP_INSTANCE_ID(IN);
				
				return float4(1,0,0,0);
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
			
            Blend[_SrcBlend][_DstBlend]
            ZWrite[_Zwrite]
            //Cull[_Cull]
            //AlphaToMask[_AlphaToMask]
            Cull [_Cull]
			ColorMask RGBA
			

			HLSLPROGRAM
			#pragma multi_compile_instancing
			#pragma multi_compile _ FOG_LINEAR
			#define _NORMALMAP 1

			#pragma prefer_hlslcc gles
			#pragma exclude_renderers d3d11_9x
			
			#pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
			#pragma multi_compile _ LIGHTMAP_SHADOW_MIXING
			
			//#pragma enable_d3d11_debug_symbols

			#pragma vertex vert
			#pragma fragment frag

			#if !defined(SHADOWS_SHADOWMASK)
                #define RECIEVE_REALTIME_SHADOWS 1 
            #endif

			#define SHADERPASS_FORWARD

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
			float4 _BaseMap_ST;
			float4 _FresnelColor;
			float4 _BumpMap_ST;
			half4 _EmissionColor;
			float _FresnelScale;
			float _FresnelPower;
			float _FresnelBlend;
			float _RouValue;
			float _UVSpeed;
			half _FresnelSwitch;
			half _UVAnimation;
			CBUFFER_END

			TEXTURE2D(_BaseMap);       SAMPLER(sampler_BaseMap);
			TEXTURE2D(_BumpMap);       SAMPLER(sampler_BumpMap);

			
			VertexOutput vert( VertexInput v  )
			{
				VertexOutput o = (VertexOutput)0;
				UNITY_SETUP_INSTANCE_ID(v);
				UNITY_TRANSFER_INSTANCE_ID(v, o);

				o.texcoord0.xy = TRANSFORM_TEX(v.texcoord0.xy,_BaseMap);
				o.texcoord0.zw = TRANSFORM_TEX(v.texcoord0.xy,_BumpMap);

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

				float4 bcolor = SAMPLE_TEXTURE2D( _BaseMap,sampler_BaseMap, texCoord);
				float NdotV = dot( normalWS, WorldViewDirection );
				float fresnel = ( 0.0 + _FresnelScale * pow( 1.0 - NdotV, _FresnelPower ) );
				
				float4 layeredBlend = ( lerp( bcolor,_FresnelColor , _FresnelBlend ) );
				
				float3 Albedo = ( bcolor + (( _FresnelSwitch )?( ( fresnel * layeredBlend ) ):( float4( 0,0,0,0 ) )) ).rgb;
				
				float2 uv_BumpMap = IN.texcoord0.zw;
				//float3 Normal = UnpackNormalScale( SAMPLE_TEXTURE2D( _BumpMap,sampler_BumpMap, uv_BumpMap ), 1.0f );
				float3 Normal = float3(0.0, 0.0, 1.0);
				float3 Emission = _EmissionColor.rgb;
				float3 Specular = 0.5;
				float Metallic = 0;
				float Smoothness = ( _RouValue * bcolor.a );
				float Occlusion = 1;
				float Alpha = 1;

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
				
				//half4 color = UniversalFragmentBlinnPhong(inputData, surfaceData);
				half4 color = UniversalFragmentBlinnPhong( inputData, Albedo.xyz, half4(0.0f, 0.0f, 0.0f, 0.0f), 0.3f, half3(0, 0, 0), bcolor.a, inputData.normalWS.xyz);
				color.a = bcolor.a;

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
            CBUFFER_START(UnityPerMaterial)
			float4 _BaseMap_ST;
			float4 _FresnelColor;
			float4 _BumpMap_ST;
			half4 _EmissionColor;
			float _FresnelScale;
			float _FresnelPower;
			float _FresnelBlend;
			float _RouValue;
			float _UVSpeed;
			half _FresnelSwitch;
			half _UVAnimation;
			CBUFFER_END

			TEXTURE2D(_BaseMap);       SAMPLER(sampler_BaseMap);

            #define _BaseMap _BaseMap

            // -------------------------------------
            // Includes
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/UniversalMetaPass.hlsl"

			half4 UniversalFragmentMetaSimple(Varyings input) : SV_Target
			{
			    float2 uv = input.uv;
			    MetaInput metaInput;
			    metaInput.Albedo = SAMPLE_TEXTURE2D(_BaseMap, sampler_BaseMap, uv).rgb;
			    metaInput.Emission = _EmissionColor.rgb;

			    return UniversalFragmentMeta(input, metaInput);
			}

            ENDHLSL
        }


		Pass
		{
			
			Name "EdgeMask"
			Tags { "LightMode"="UniversalForward" }
			
            Blend[_SrcBlend][_DstBlend]
            ZWrite[_Zwrite]
            //Cull[_Cull]
            //AlphaToMask[_AlphaToMask]
            Cull [_Cull]
			ColorMask RGBA
			
			HLSLPROGRAM
			#pragma multi_compile_instancing
			
			#pragma vertex vert
			#pragma fragment frag

			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
			#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/Color.hlsl"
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
			
			VertexOutput vert( VertexInput v  )
			{
				VertexOutput o = (VertexOutput)0;
				UNITY_SETUP_INSTANCE_ID(v);
				UNITY_TRANSFER_INSTANCE_ID(v, o);
				
				float3 positionWS = TransformObjectToWorld( v.positionOS.xyz );
				float4 positionCS = TransformWorldToHClip( positionWS );
				
				o.positionCS = positionCS;
				
				return o;
			}
			
			half4 frag ( VertexOutput IN  ) : SV_Target
			{
				UNITY_SETUP_INSTANCE_ID(IN);
				
				return float4(1,0,0,0);
			}

			ENDHLSL
		}

	}


    FallBack "Hidden/Universal Render Pipeline/FallbackError"
    CustomEditor "LitHeroGUI"
// CustomEditor "UnityEditor.Rendering.Universal.ShaderGUI.LitShader"
}
