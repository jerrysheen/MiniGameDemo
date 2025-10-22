// Made with Amplify Shader Editor
// Available at the Unity Asset Store - http://u3d.as/y3X 
Shader "Elex/Scene/Water_Shader"
{
	Properties
	{
        [HDR]_ShallowColor("Shallow Color", Color) = (0.05126947, 0.1912017, 0.4341537, 0.4823529)
        [HDR]_DeepColor("Deep Color", Color) = (0, 0.04231142, 0.1682695, 0.9215686)
        [HDR]_FoamColor("Foam Color", Color) = (0.7454045, 0.7454045, 0.7454045, 1)
        _Depth("Depth", Range(0, 15)) = 9.91
        _FoamScale("Foam Scale", Float) = 215.91
        _FoamAmount("Foam Amount", Range(0, 30)) = 15
        _FoamCutoff("Foam Cutoff", Range(0, 5)) = 4.8
        _FoamSpeed("Foam Speed", Range(0, 2)) = 1
        _RefractionStrength("Refraction Strength", Range(0, 0.03)) = 0.0047
        _RefractionScale("Refraction Scale", Float) = 87.3
        _RefractionSpeed("Refraction Speed", Range(0, 2)) = 0.7
	}

	SubShader
	{
		LOD 0

		Tags { "RenderPipeline"="UniversalPipeline" "RenderType"="Transparent" "Queue"="Transparent" }
		Cull Back

		Pass
		{
			
			Name "Forward"
			Tags { "LightMode"="UniversalForward" }
			
			Blend SrcAlpha OneMinusSrcAlpha, One OneMinusSrcAlpha
			ZWrite Off
			ZTest LEqual

			HLSLPROGRAM
			#pragma target 2.0
			#pragma multi_compile_fog
			#define ASE_FOG 1

			#pragma prefer_hlslcc gles
			#pragma exclude_renderers d3d11_9x

			#pragma vertex vert
			#pragma fragment frag


			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
			#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/Hashes.hlsl"
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/DeclareOpaqueTexture.hlsl"
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/DeclareDepthTexture.hlsl"
			
			struct VertexInput
			{
				float4 vertex : POSITION;
				float2 uv : TEXCOORD0;
			};

			struct VertexOutput
			{
				float4 clipPos : SV_POSITION;
				float2 uv : TEXCOORD0;
				float3 worldPos : TEXCOORD1;
				float4 screenPos : TEXCOORD2;
			};

			CBUFFER_START(UnityPerMaterial)
				float4 _ShallowColor;
				float4 _DeepColor;
				float4 _FoamColor;
				float _Depth;
				float _FoamScale;
				float _FoamAmount;
				float _FoamCutoff;
				float _FoamSpeed;
				float _RefractionStrength;
				float _RefractionScale;
				float _RefractionSpeed;
			CBUFFER_END

			TEXTURE2D(_GradientNoise);   SAMPLER(sampler_GradientNoise);
			TEXTURE2D(_Remap);   SAMPLER(sampler_Remap);
			
			VertexOutput vert ( VertexInput v )
			{
				VertexOutput o = (VertexOutput)0;

				const float3 positionWS = TransformObjectToWorld( v.vertex.xyz );
				o.clipPos = TransformWorldToHClip( positionWS );
				o.worldPos = positionWS;
				o.screenPos = ComputeScreenPos( o.clipPos );
				o.uv = v.uv;
				return o;
			}

			float2 Unity_GradientNoise_LegacyMod_Dir_float(float2 p)
			{
				float x; Hash_LegacyMod_2_1_float(p, x);
				return normalize(float2(x - floor(x + 0.5), abs(x) - 0.5));
			}

			float Unity_GradientNoise_LegacyMod_float (float2 UV, float3 Scale)
			{
				float2 p = UV * Scale.xy;
				float2 ip = floor(p);
				float2 fp = frac(p);
				float d00 = dot(Unity_GradientNoise_LegacyMod_Dir_float(ip), fp);
				float d01 = dot(Unity_GradientNoise_LegacyMod_Dir_float(ip + float2(0, 1)), fp - float2(0, 1));
				float d10 = dot(Unity_GradientNoise_LegacyMod_Dir_float(ip + float2(1, 0)), fp - float2(1, 0));
				float d11 = dot(Unity_GradientNoise_LegacyMod_Dir_float(ip + float2(1, 1)), fp - float2(1, 1));
				fp = fp * fp * fp * (fp * (fp * 6 - 15) + 10);
				return lerp(lerp(d00, d01, fp.y), lerp(d10, d11, fp.y), fp.x) + 0.5;
			}

			float Unity_Remap_float(float In, float2 InMinMax, float2 OutMinMax)
			{
			    return OutMinMax.x + (In - InMinMax.x) * (OutMinMax.y - OutMinMax.x) / (InMinMax.y - InMinMax.x);
			}

			half4 frag ( VertexOutput IN  ) : SV_Target
			{
				half4 oColor;
				const float2 uv = IN.uv * _RefractionScale + _Time.y * _RefractionSpeed;
				float noise = Unity_GradientNoise_LegacyMod_float(uv, float3(1, 1, 1));
				float remapNoise = Unity_Remap_float(noise, float2(0, 1), float2(-1, 1));
				float refract = _RefractionStrength * remapNoise;
				float2 screenUV = IN.screenPos.xy / IN.screenPos.w;
				float2 refractionUV = screenUV + float2(refract, refract);
				float3 sceneColor = SampleSceneColor(refractionUV);
				
				float sceneDepth = SampleSceneDepth(screenUV);
				sceneDepth = LinearEyeDepth(sceneDepth, _ZBufferParams);
				float deltaDepth = sceneDepth - IN.screenPos.w;

				// water color
				float4 waterColor = lerp(_ShallowColor, _DeepColor, saturate((deltaDepth) / _Depth));

				// foam color
				const float2 uvFoam = IN.uv * _FoamScale + _Time.y * _FoamSpeed;
				float foamNoise = Unity_GradientNoise_LegacyMod_float(uvFoam, float3(1, 1, 1));
				float foamAlpha = step(saturate(deltaDepth / _FoamAmount) * _FoamCutoff, foamNoise) * _FoamColor.a;
				float4 finalColor = lerp(waterColor, _FoamColor, foamAlpha);

				oColor.rgb = lerp(sceneColor, finalColor.rgb, finalColor.a);
				oColor.a = 1;
				return oColor;
			}

			ENDHLSL
		}
	}
	Fallback "Hidden/InternalErrorShader"
	
}
