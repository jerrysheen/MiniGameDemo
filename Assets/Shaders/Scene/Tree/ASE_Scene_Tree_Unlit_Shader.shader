// Made with Amplify Shader Editor
// Available at the Unity Asset Store - http://u3d.as/y3X 
Shader "Elex/Scene/ASE_Scene_Tree_Unlit_Shader"
{
	Properties
	{
		[HideInInspector] _AlphaCutoff("Alpha Cutoff ", Range(0, 1)) = 0.5
		[HideInInspector] _EmissionColor("Emission Color", Color) = (1,1,1,1)
		_BaseColor("BaseColor", 2D) = "white" {}
		_HighColor("HighColor ", Color) = (1,1,1,0)
		_MidColor("MidColor", Color) = (1,0,0,0)
		_AllHigh("AllHigh", Range( 0 , 0.5)) = 0.5
		_High("High", Range( 0 , 1)) = 0.3534569
		_AlphaClip("AlphaClip", Range( 0 , 1)) = 0
		_BlendLevel("BlendLevel", Range( 0 , 1)) = 1
		_WindStranth("WindStranth", Range( 0 , 1)) = 1
		_WiggleOffset("WiggleOffset", Range( 0 , 1)) = 0
		_WindSpeed("WindSpeed", Range( 0 , 1)) = 1
	}

	SubShader
	{
		LOD 0

		
		Tags { "RenderPipeline"="UniversalPipeline" "RenderType"="Opaque" "Queue"="Geometry" }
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
			#pragma multi_compile_instancing


			#pragma prefer_hlslcc gles
			#pragma exclude_renderers d3d11_9x

			#pragma vertex vert
			#pragma fragment frag

			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
			#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/UnityInstancing.hlsl"


			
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
				#ifdef ASE_FOG
				float fogFactor : TEXCOORD2;
				#endif
				float4 ase_texcoord3 : TEXCOORD3;
				float4 ase_texcoord4 : TEXCOORD4;
				UNITY_VERTEX_INPUT_INSTANCE_ID
				UNITY_VERTEX_OUTPUT_STEREO
			};

			CBUFFER_START(UnityPerMaterial)
			float4 _MidColor;
			float4 _HighColor;
			float4 _BaseColor_ST;
			float _WindSpeed;
			float _WiggleOffset;
			float _WindStranth;
			float _BlendLevel;
			float _AllHigh;
			float _High;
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
			
			
			VertexOutput VertexFunction ( VertexInput v  )
			{
				VertexOutput o = (VertexOutput)0;
				UNITY_SETUP_INSTANCE_ID(v);
				UNITY_TRANSFER_INSTANCE_ID(v, o);
				UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);

				float3 ase_worldPos = mul(GetObjectToWorldMatrix(), v.vertex).xyz;
				float2 appendResult64 = (float2(ase_worldPos.x , ase_worldPos.z));
				float2 normalizeResult70 = normalize( float2( 1,0 ) );
				float simplePerlin2D73 = snoise( ( appendResult64 + ( ( normalizeResult70 * _WindSpeed ) * _TimeParameters.x ) ) );
				simplePerlin2D73 = simplePerlin2D73*0.5 + 0.5;
				float3 worldToObjDir86 = mul( GetWorldToObjectMatrix(), float4( ( ( ( simplePerlin2D73 - _WiggleOffset ) * _WindStranth ) * v.ase_color ).rgb, 0 ) ).xyz;
				
				o.ase_texcoord3 = v.vertex;
				o.ase_texcoord4.xy = v.ase_texcoord.xy;
				
				//setting value to unused interpolator channels and avoid initialization warnings
				o.ase_texcoord4.zw = 0;

				v.vertex.xyz += worldToObjDir86;


				float3 positionWS = TransformObjectToWorld( v.vertex.xyz );
				float4 positionCS = TransformWorldToHClip( positionWS );
				
				#ifdef ASE_FOG
				o.fogFactor = ComputeFogFactor( positionCS.z );
				#endif
				o.clipPos = positionCS;
				return o;
			}
			
			VertexOutput vert ( VertexInput v )
			{
				return VertexFunction( v );
			}

			half4 frag ( VertexOutput IN  ) : SV_Target
			{
				UNITY_SETUP_INSTANCE_ID( IN );
				UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX( IN );
				
				float temp_output_16_0 = ( saturate( ( _AllHigh * IN.ase_texcoord3.xyz.y ) ) + _High );
				float4 lerpResult11 = lerp( _MidColor , _HighColor , temp_output_16_0);
				float2 uv_BaseColor = IN.ase_texcoord4.xy * _BaseColor_ST.xy + _BaseColor_ST.zw;
				float4 tex2DNode30 = SAMPLE_TEXTURE2D(_BaseColor, sampler_BaseColor, uv_BaseColor);
				float layeredBlendVar48 = _BlendLevel;
				float4 layeredBlend48 = ( lerp( lerpResult11,( ( _BlendLevel * tex2DNode30 ) * lerpResult11 ) , layeredBlendVar48 ) );
				
				float3 Color = layeredBlend48.rgb;
				float Alpha = tex2DNode30.a;
				float AlphaClipThreshold = _AlphaClip;
				
				clip( Alpha - AlphaClipThreshold );

				#ifdef ASE_FOG
					Color = MixFog( Color, IN.fogFactor );
				#endif

				return half4( Color, Alpha );
			}

			ENDHLSL
		}
	}

	Fallback "Hidden/InternalErrorShader"
	
}
