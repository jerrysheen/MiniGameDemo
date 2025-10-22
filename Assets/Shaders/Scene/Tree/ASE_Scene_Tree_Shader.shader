// Made with Amplify Shader Editor
// Available at the Unity Asset Store - http://u3d.as/y3X 
Shader "Elex/Scene/ASE_Scene_Tree_Shader"
{
	Properties
	{
		[HideInInspector] _AlphaCutoff("Alpha Cutoff ", Range(0, 1)) = 0.5
		_BaseColor("BaseColor", 2D) = "white" {}
		_RouValue("RouValue", Range( 0 , 1)) = 0
		[hdr]_HighColor("HighColor ", Color) = (1,1,1,0)
		[hdr]_MidColor("MidColor", Color) = (1,0,0,0)
		_GradientPosition("树颜色渐变的位置", Range(0, 1)) = 0
		_GradientFalloff("树颜色渐变的衰减", Range(0, 1)) = 0
		_BlendWeight("混合颜色占的权重", Range(0, 1)) = 0
		_AlphaClip("AlphaClip", Range( 0 , 1)) = 0
		_WindStranth("WindStranth", Range( 0 , 1)) = 1
		_WiggleOffset("WiggleOffset", Range( 0 , 1)) = 0
		_WindSpeed("WindSpeed", Range( 0 , 1)) = 1
		[ToggleUI] _ReceiveShadows("Receive Shadows", Float) = 0.0
	}

	SubShader
	{
		LOD 500

		Tags { "RenderPipeline"="UniversalPipeline" "RenderType"="Opaque" "Queue"="Geometry" }
		Cull Off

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
			#pragma multi_compile_instancing
			#pragma multi_compile _ FOG_LINEAR
			#define ASE_FOG 1
			#define _ALPHATEST_ON 1

			#pragma prefer_hlslcc gles
			#pragma exclude_renderers d3d11_9x

			#pragma shader_feature_local _RECEIVE_SHADOWS_OFF

			#pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
			#pragma multi_compile _ SHADOWS_SHADOWMASK
			#pragma multi_compile _ LIGHTMAP_ON
			#pragma multi_compile _ LIGHTMAP_SHADOW_MIXING
			
			#define _ENVIRONMENTREFLECTIONS_OFF
			#if !defined(SHADOWS_SHADOWMASK)
                #define RECIEVE_REALTIME_SHADOWS 1    
            #endif

			#pragma vertex vert
			#pragma fragment frag
			//#pragma enable_d3d11_debug_symbols
			#define EVALUATE_SH_VERTEX
			
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
			#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/Color.hlsl"
			#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/UnityInstancing.hlsl"
			
			struct VertexInput
			{
				float4 vertex : POSITION;
				float3 ase_normal : NORMAL;
				float4 ase_tangent : TANGENT;
				float4 ase_texcoord : TEXCOORD0;
				float4 texcoord1 : TEXCOORD1;
				float4 ase_color : COLOR;
				UNITY_VERTEX_INPUT_INSTANCE_ID
			};

			struct VertexOutput
			{
				float4 clipPos : SV_POSITION;
				float4 lightmapUVOrVertexSH : TEXCOORD0;
				half4 fogFactorAndVertexLight : TEXCOORD1;
				float3 worldNormal : TEXCOORD2;
				float3 worldPos : TEXCOORD3;
				float4 objectPos : TEXCOORD4;
//				float4 ase_texcoord : TEXCOORD5;
				float2 uv_BaseColor : TEXCOORD5;
				UNITY_VERTEX_INPUT_INSTANCE_ID
				UNITY_VERTEX_OUTPUT_STEREO
			};

			CBUFFER_START(UnityPerMaterial)
			float4 _MidColor;
			float4 _HighColor;
			float4 _BaseColor_ST;
			float _GradientPosition;
			float _GradientFalloff;
			float _BlendWeight;
			float _WindSpeed;
			float _WiggleOffset;
			float _WindStranth;
			float _RouValue;
			float _AlphaClip;
			CBUFFER_END
			
			TEXTURE2D(_BaseColor);   SAMPLER(sampler_BaseColor);


			float3 mod2D289( float3 x ) { return x - floor( x * ( 1.0 / 289.0 ) ) * 289.0; }
			float2 mod2D289( float2 x ) { return x - floor( x * ( 1.0 / 289.0 ) ) * 289.0; }
			float3 permute( float3 x ) { return mod2D289( ( ( x * 34.0 ) + 1.0 ) * x ); }
			float snoise( float2 v )
			{
				const float4 C = float4( 0.211324865405187, 0.366025403784439, -0.577350269189626, 0.024390243902439 );
				float2 i = floor( v + dot( v, C.yy ) );
				float2 x0 = v - i + dot( i, C.xx );
				float2 i1;
				i1 = ( x0.x > x0.y ) ? float2( 1.0, 0.0 ) : float2( 0.0, 1.0 );
				float4 x12 = x0.xyxy + C.xxzz;
				x12.xy -= i1;
				i = mod2D289( i );
				float3 p = permute( permute( i.y + float3( 0.0, i1.y, 1.0 ) ) + i.x + float3( 0.0, i1.x, 1.0 ) );
				float3 m = max( 0.5 - float3( dot( x0, x0 ), dot( x12.xy, x12.xy ), dot( x12.zw, x12.zw ) ), 0.0 );
				m = m * m;
				m = m * m;
				float3 x = 2.0 * frac( p * C.www ) - 1.0;
				float3 h = abs( x ) - 0.5;
				float3 ox = floor( x + 0.5 );
				float3 a0 = x - ox;
				m *= 1.79284291400159 - 0.85373472095314 * ( a0 * a0 + h * h );
				float3 g;
				g.x = a0.x * x0.x + h.x * x0.y;
				g.yz = a0.yz * x12.xz + h.yz * x12.yw;
				return 130.0 * dot( m, g );
			}
			

			VertexOutput VertexFunction( VertexInput v  )
			{
				VertexOutput o = (VertexOutput)0;
				UNITY_SETUP_INSTANCE_ID(v);
				UNITY_TRANSFER_INSTANCE_ID(v, o);
				UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);

				float3 ase_worldPos = mul(GetObjectToWorldMatrix(), v.vertex).xyz;
				float2 appendResult64 = (float2(ase_worldPos.x , ase_worldPos.z));
				float2 normalizeResult70 = float2( 1,0 );
				float simplePerlin2D73 = snoise( ( appendResult64 + ( ( normalizeResult70 * _WindSpeed ) * _TimeParameters.x ) ) );
				simplePerlin2D73 = simplePerlin2D73 * 0.5 + 0.5;
				float3 worldToObjDir86 = mul( GetWorldToObjectMatrix(), float4( ( ( ( simplePerlin2D73 - _WiggleOffset ) * _WindStranth ) * v.ase_color ).rgb, 0 ) ).xyz;
				
				o.objectPos = v.vertex;
//				o.ase_texcoord.xy = v.ase_texcoord.xy;
				
				//setting value to unused interpolator channels and avoid initialization warnings
//				o.ase_texcoord.zw = 0;
				v.vertex.xyz += worldToObjDir86;

				float3 positionWS = TransformObjectToWorld( v.vertex.xyz );
				float4 positionCS = TransformWorldToHClip( positionWS );
				
				o.worldNormal = TransformObjectToWorldNormal(v.ase_normal);
				o.worldPos = positionWS;
				
				OUTPUT_LIGHTMAP_UV( v.texcoord1, unity_LightmapST, o.lightmapUVOrVertexSH.xy );
				OUTPUT_SH( o.worldNormal, o.lightmapUVOrVertexSH.xyz );
				
				#ifdef ASE_FOG
					half fogFactor = ComputeFogFactor( positionCS.z );
				#else
					half fogFactor = 0;
				#endif
				o.fogFactorAndVertexLight = half4(fogFactor, 0, 0, 0);
				
				o.clipPos = positionCS;
				
				float2 uv_BaseColor = v.ase_texcoord.xy * _BaseColor_ST.xy + _BaseColor_ST.zw;
				o.uv_BaseColor = uv_BaseColor;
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
				

				float3 WorldNormal = normalize( IN.worldNormal);
				float3 WorldPosition = IN.worldPos;
				float3 WorldViewDirection = _WorldSpaceCameraPos.xyz  - WorldPosition;
				float4 ShadowCoords = float4( 0, 0, 0, 0 );
				
				#if defined(MAIN_LIGHT_CALCULATE_SHADOWS)
					ShadowCoords = TransformWorldToShadowCoord( WorldPosition );
				#endif
	
				WorldViewDirection = SafeNormalize( WorldViewDirection );

				float colorLerp = saturate(((IN.objectPos.y - _GradientPosition * 3) * _GradientFalloff * 3));
				float4 gradientColor = lerp( _MidColor , _HighColor , colorLerp);
				
				float4 tex2DNode30 = SAMPLE_TEXTURE2D(_BaseColor, sampler_BaseColor, IN.uv_BaseColor);
				float3 layeredBlend48 = lerp(tex2DNode30.rgb ,tex2DNode30.rgb * gradientColor, _BlendWeight);
				
				float3 Albedo = layeredBlend48;
				float3 Emission = 0;
				float3 Specular = 0.5;
				float Metallic = 0;
				float Smoothness = _RouValue;
				float Occlusion = 1;
				float Alpha = tex2DNode30.a;
				float AlphaClipThreshold = _AlphaClip;

				#ifdef _ALPHATEST_ON
					clip(Alpha - AlphaClipThreshold);
				#endif

				InputData inputData;
				inputData.positionWS = WorldPosition;
				inputData.viewDirectionWS = WorldViewDirection;
				inputData.shadowCoord = ShadowCoords;
				inputData.normalWS = WorldNormal;
				
				#ifdef ASE_FOG
					inputData.fogCoord = IN.fogFactorAndVertexLight.x;
				#endif
				
				inputData.bakedGI = SAMPLE_GI( IN.lightmapUVOrVertexSH.xy, IN.lightmapUVOrVertexSH.xyz, inputData.normalWS );
				inputData.shadowMask = SAMPLE_SHADOWMASK(IN.lightmapUVOrVertexSH.xy);

				half4 color = UniversalFragmentBlinnPhong(inputData,  Albedo,
					 half4(0.0f, 0.0f, 0.0f, 0.0f), 0.3f, half3(0, 0, 0), 1.0f, Alpha);

				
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
			#pragma target 2.0
			#pragma multi_compile_instancing
			#define _ALPHATEST_ON 1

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
				float4 ase_color : COLOR;
				float4 ase_texcoord : TEXCOORD0;
				UNITY_VERTEX_INPUT_INSTANCE_ID
			};

			struct VertexOutput
			{
				float4 clipPos : SV_POSITION;
//				float4 ase_texcoord2 : TEXCOORD2;
				float2 uv_BaseColor : TEXCOORD1;
				UNITY_VERTEX_INPUT_INSTANCE_ID
				UNITY_VERTEX_OUTPUT_STEREO
			};

			CBUFFER_START(UnityPerMaterial)
			float4 _MidColor;
			float4 _HighColor;
			float4 _BaseColor_ST;
			float _GradientPosition;
			float _GradientFalloff;
			float _BlendWeight;
			float _WindSpeed;
			float _WiggleOffset;
			float _WindStranth;
			float _RouValue;
			float _AlphaClip;
			CBUFFER_END
			
			TEXTURE2D(_BaseColor);   SAMPLER(sampler_BaseColor);


			float3 mod2D289( float3 x ) { return x - floor( x * ( 1.0 / 289.0 ) ) * 289.0; }
			float2 mod2D289( float2 x ) { return x - floor( x * ( 1.0 / 289.0 ) ) * 289.0; }
			float3 permute( float3 x ) { return mod2D289( ( ( x * 34.0 ) + 1.0 ) * x ); }
			float snoise( float2 v )
			{
				const float4 C = float4( 0.211324865405187, 0.366025403784439, -0.577350269189626, 0.024390243902439 );
				float2 i = floor( v + dot( v, C.yy ) );
				float2 x0 = v - i + dot( i, C.xx );
				float2 i1;
				i1 = ( x0.x > x0.y ) ? float2( 1.0, 0.0 ) : float2( 0.0, 1.0 );
				float4 x12 = x0.xyxy + C.xxzz;
				x12.xy -= i1;
				i = mod2D289( i );
				float3 p = permute( permute( i.y + float3( 0.0, i1.y, 1.0 ) ) + i.x + float3( 0.0, i1.x, 1.0 ) );
				float3 m = max( 0.5 - float3( dot( x0, x0 ), dot( x12.xy, x12.xy ), dot( x12.zw, x12.zw ) ), 0.0 );
				m = m * m;
				m = m * m;
				float3 x = 2.0 * frac( p * C.www ) - 1.0;
				float3 h = abs( x ) - 0.5;
				float3 ox = floor( x + 0.5 );
				float3 a0 = x - ox;
				m *= 1.79284291400159 - 0.85373472095314 * ( a0 * a0 + h * h );
				float3 g;
				g.x = a0.x * x0.x + h.x * x0.y;
				g.yz = a0.yz * x12.xz + h.yz * x12.yw;
				return 130.0 * dot( m, g );
			}
			

			float3 _LightDirection;

			VertexOutput VertexFunction( VertexInput v )
			{
				VertexOutput o;
				UNITY_SETUP_INSTANCE_ID(v);
				UNITY_TRANSFER_INSTANCE_ID(v, o);
				UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO( o );

				float3 ase_worldPos = mul(GetObjectToWorldMatrix(), v.vertex).xyz;
				float2 appendResult64 = (float2(ase_worldPos.x , ase_worldPos.z));
				float2 normalizeResult70 = float2( 1,0 );
				float simplePerlin2D73 = snoise( ( appendResult64 + ( ( normalizeResult70 * _WindSpeed ) * _TimeParameters.x ) ) );
				simplePerlin2D73 = simplePerlin2D73*0.5 + 0.5;
				float3 worldToObjDir86 = mul( GetWorldToObjectMatrix(), float4( ( ( ( simplePerlin2D73 - _WiggleOffset ) * _WindStranth ) * v.ase_color ).rgb, 0 ) ).xyz;
				
//				o.ase_texcoord2.xy = v.ase_texcoord.xy;
				
				//setting value to unused interpolator channels and avoid initialization warnings
//				o.ase_texcoord2.zw = 0;
				v.vertex.xyz += worldToObjDir86;
				
				float3 positionWS = TransformObjectToWorld( v.vertex.xyz );
				float3 normalWS = TransformObjectToWorldDir(v.ase_normal);

				float4 clipPos = TransformWorldToHClip( ApplyShadowBias( positionWS, normalWS, _LightDirection ) );

				#if UNITY_REVERSED_Z
					clipPos.z = min(clipPos.z, clipPos.w * UNITY_NEAR_CLIP_VALUE);
				#else
					clipPos.z = max(clipPos.z, clipPos.w * UNITY_NEAR_CLIP_VALUE);
				#endif
				o.clipPos = clipPos;
				
				float2 uv_BaseColor = v.ase_texcoord.xy * _BaseColor_ST.xy + _BaseColor_ST.zw;
				o.uv_BaseColor = uv_BaseColor;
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
				
				
				float4 tex2DNode30 = SAMPLE_TEXTURE2D( _BaseColor, sampler_BaseColor, IN.uv_BaseColor);
				
				float Alpha = tex2DNode30.a;

				#ifdef _ALPHATEST_ON
					clip(Alpha - _AlphaClip);
				#endif
				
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
			float4 _MidColor;
			float4 _HighColor;
			float4 _BaseColor_ST;
			float _GradientPosition;
			float _GradientFalloff;
			float _BlendWeight;
			float _WindSpeed;
			float _WiggleOffset;
			float _WindStranth;
			float _RouValue;
			float _AlphaClip;
			CBUFFER_END
			
			TEXTURE2D(_BaseColor);   SAMPLER(sampler_BaseColor);

            #define _BaseMap _BaseColor

            // -------------------------------------
            // Includes
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/UniversalMetaPass.hlsl"

			half4 UniversalFragmentMetaSimple(Varyings input) : SV_Target
			{
			    float2 uv = input.uv;
			    MetaInput metaInput;
			    metaInput.Albedo = SAMPLE_TEXTURE2D(_BaseColor, sampler_BaseColor, uv).rgb;
			    metaInput.Emission = half3(0, 0, 0);

			    return UniversalFragmentMeta(input, metaInput);
			}

            ENDHLSL
        }
	}
	
	SubShader
	{
		LOD 300

		Tags { "RenderPipeline"="UniversalPipeline" "RenderType"="Opaque" "Queue"="Geometry" }
		Cull Off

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
			#pragma multi_compile_instancing
			#pragma multi_compile _ FOG_LINEAR
			#define ASE_FOG 1
			#define _ALPHATEST_ON 1

			#pragma prefer_hlslcc gles
			#pragma exclude_renderers d3d11_9x

//			#pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
			#pragma multi_compile _ SHADOWS_SHADOWMASK
			#pragma multi_compile _ LIGHTMAP_ON

//			#if !defined(SHADOWS_SHADOWMASK)
//                #define RECIEVE_REALTIME_SHADOWS 0    
//            #endif
			
			#pragma vertex vert
			#pragma fragment frag
			//#pragma enable_d3d11_debug_symbols
			#define EVALUATE_SH_VERTEX
			
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
			#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/Color.hlsl"
			#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/UnityInstancing.hlsl"
			
			struct VertexInput
			{
				float4 vertex : POSITION;
				float3 ase_normal : NORMAL;
				float4 ase_tangent : TANGENT;
				float4 ase_texcoord : TEXCOORD0;
				float4 texcoord1 : TEXCOORD1;
				float4 ase_color : COLOR;
				UNITY_VERTEX_INPUT_INSTANCE_ID
			};

			struct VertexOutput
			{
				float4 clipPos : SV_POSITION;
				float4 lightmapUVOrVertexSH : TEXCOORD0;
				half4 fogFactorAndVertexLight : TEXCOORD1;
				float3 worldNormal : TEXCOORD2;
				float3 worldPos : TEXCOORD3;
				float4 objectPos : TEXCOORD4;
//				float4 ase_texcoord : TEXCOORD5;
				float2 uv_BaseColor : TEXCOORD5;
				UNITY_VERTEX_INPUT_INSTANCE_ID
				UNITY_VERTEX_OUTPUT_STEREO
			};

			CBUFFER_START(UnityPerMaterial)
			float4 _MidColor;
			float4 _HighColor;
			float4 _BaseColor_ST;
			float _GradientPosition;
			float _GradientFalloff;
			float _BlendWeight;
			float _WindSpeed;
			float _WiggleOffset;
			float _WindStranth;
			float _RouValue;
			float _AlphaClip;
			CBUFFER_END
			TEXTURE2D(_BaseColor);   SAMPLER(sampler_BaseColor);


			VertexOutput VertexFunction( VertexInput v  )
			{
				VertexOutput o = (VertexOutput)0;
				UNITY_SETUP_INSTANCE_ID(v);
				UNITY_TRANSFER_INSTANCE_ID(v, o);
				UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
				
				o.objectPos = v.vertex;

				float3 positionWS = TransformObjectToWorld( v.vertex.xyz );
				float4 positionCS = TransformWorldToHClip( positionWS );
				
				o.worldNormal = TransformObjectToWorldNormal(v.ase_normal);
				o.worldPos = positionWS;
				
				OUTPUT_LIGHTMAP_UV( v.texcoord1, unity_LightmapST, o.lightmapUVOrVertexSH.xy );
				OUTPUT_SH( o.worldNormal, o.lightmapUVOrVertexSH.xyz );
				
				#ifdef ASE_FOG
					half fogFactor = ComputeFogFactor( positionCS.z );
				#else
					half fogFactor = 0;
				#endif
				o.fogFactorAndVertexLight = half4(fogFactor, 0, 0, 0);
				
				o.clipPos = positionCS;
				
				float2 uv_BaseColor = v.ase_texcoord.xy * _BaseColor_ST.xy + _BaseColor_ST.zw;
				o.uv_BaseColor = uv_BaseColor;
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

				float3 WorldNormal = normalize( IN.worldNormal);
				float3 WorldPosition = IN.worldPos;
				float3 WorldViewDirection = _WorldSpaceCameraPos.xyz  - WorldPosition;
				float4 ShadowCoords = float4( 0, 0, 0, 0 );
				
				#if defined(MAIN_LIGHT_CALCULATE_SHADOWS)
					ShadowCoords = TransformWorldToShadowCoord( WorldPosition );
				#endif
	
				WorldViewDirection = SafeNormalize( WorldViewDirection );

				float colorLerp = saturate(((IN.objectPos.y - _GradientPosition * 3) * _GradientFalloff * 3));
				float4 gradientColor = lerp( _MidColor , _HighColor , colorLerp);
				
				float4 tex2DNode30 = SAMPLE_TEXTURE2D(_BaseColor, sampler_BaseColor, IN.uv_BaseColor);
				float3 layeredBlend48 = lerp(tex2DNode30.rgb ,tex2DNode30.rgb * gradientColor, _BlendWeight);
				
				float3 Albedo = layeredBlend48;
				float3 Emission = 0;
				float3 Specular = 0;
				float Metallic = 0;
				float Smoothness = _RouValue;
				float Occlusion = 1;
				float Alpha = tex2DNode30.a;
				float AlphaClipThreshold = _AlphaClip;

				#ifdef _ALPHATEST_ON
					clip(Alpha - AlphaClipThreshold);
				#endif

				InputData inputData;
				inputData.positionWS = WorldPosition;
				inputData.viewDirectionWS = WorldViewDirection;
				inputData.shadowCoord = ShadowCoords;
				inputData.normalWS = WorldNormal;
				
				#ifdef ASE_FOG
					inputData.fogCoord = IN.fogFactorAndVertexLight.x;
				#endif
				
				inputData.bakedGI = SAMPLE_GI( IN.lightmapUVOrVertexSH.xy, IN.lightmapUVOrVertexSH.xyz, inputData.normalWS );
				inputData.shadowMask = SAMPLE_SHADOWMASK(IN.lightmapUVOrVertexSH.xy);

				half4 color = UniversalFragmentBlinnPhong(inputData, Albedo, half4(0.0f, 0.0f, 0.0f, 0.0f), 0.3f, half3(0, 0, 0), 1.0f, Alpha);

				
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
			#pragma target 2.0
			#pragma multi_compile_instancing
			#define _ALPHATEST_ON 1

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
				float4 ase_color : COLOR;
				float4 ase_texcoord : TEXCOORD0;
				UNITY_VERTEX_INPUT_INSTANCE_ID
			};

			struct VertexOutput
			{
				float4 clipPos : SV_POSITION;
//				float4 ase_texcoord2 : TEXCOORD2;
				float2 uv_BaseColor : TEXCOORD1;
				UNITY_VERTEX_INPUT_INSTANCE_ID
				UNITY_VERTEX_OUTPUT_STEREO
			};

			CBUFFER_START(UnityPerMaterial)
			float4 _MidColor;
			float4 _HighColor;
			float4 _BaseColor_ST;
			float _GradientPosition;
			float _GradientFalloff;
			float _BlendWeight;
			float _WindSpeed;
			float _WiggleOffset;
			float _WindStranth;
			float _RouValue;
			float _AlphaClip;
			CBUFFER_END
			
			TEXTURE2D(_BaseColor);   SAMPLER(sampler_BaseColor);

			

			float3 _LightDirection;

			VertexOutput VertexFunction( VertexInput v )
			{
				VertexOutput o;
				UNITY_SETUP_INSTANCE_ID(v);
				UNITY_TRANSFER_INSTANCE_ID(v, o);
				UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO( o );
				
				float3 positionWS = TransformObjectToWorld( v.vertex.xyz );
				float3 normalWS = TransformObjectToWorldDir(v.ase_normal);

				float4 clipPos = TransformWorldToHClip( ApplyShadowBias( positionWS, normalWS, _LightDirection ) );

				#if UNITY_REVERSED_Z
					clipPos.z = min(clipPos.z, clipPos.w * UNITY_NEAR_CLIP_VALUE);
				#else
					clipPos.z = max(clipPos.z, clipPos.w * UNITY_NEAR_CLIP_VALUE);
				#endif
				o.clipPos = clipPos;
				
				float2 uv_BaseColor = v.ase_texcoord.xy * _BaseColor_ST.xy + _BaseColor_ST.zw;
				o.uv_BaseColor = uv_BaseColor;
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
				
				
				float4 tex2DNode30 = SAMPLE_TEXTURE2D( _BaseColor, sampler_BaseColor, IN.uv_BaseColor);
				
				float Alpha = tex2DNode30.a;

				#ifdef _ALPHATEST_ON
					clip(Alpha - _AlphaClip);
				#endif
				
				return 0;
			}

			ENDHLSL
		}
	}
	
	Fallback "Hidden/InternalErrorShader"
	CustomEditor "UnityEditor.Rendering.Universal.ShaderGUI.TreeSimpleLitShader"
}
