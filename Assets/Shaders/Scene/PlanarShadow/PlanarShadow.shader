Shader "Elex/Scene/PlanarShadow"
{
    Properties
    {
    	_ShadowDecayRate("Decay Factor (衰减因子)", Range(0.0, 1.0)) = 0.35
    	_ShadowPlane("Shadow Plane (阴影平面)", Range(0, 10)) = 0.01
	    _ShadowFadeParams("Fade Params (衰减参数，x,y 为 y*(1-dis)^x)", Vector) = (2.5, 0.5, 0.0, 0.0)
    	_LightDirection("Light Direction (平面阴影光源方向)", Vector) = (0, -1, 0) 
    	[HDR] _ShadowColor("Shadow Color (阴影颜色)", Color) = (0,0,0,0)
    }
    SubShader
    {
        Tags
    	{
    		"RenderType"="Opaque"
    		"RenderPipeline" = "UniversalPipeline"
		}
        LOD 100
        
        Pass
		{	
			Name "PlanerShadow"
			Tags { "LightMode" = "UniversalForward" }
			
			Blend SrcAlpha  OneMinusSrcAlpha
			ZWrite Off
			Cull Back
			
			Stencil
			{
				Ref 0			
				Comp Equal			
				WriteMask 255		
				ReadMask 255
				Pass Invert
				Fail Keep
				ZFail Keep
			}
			
			HLSLPROGRAM

			//--------------------------------------
            // GPU Instancing
            #pragma multi_compile_instancing
            // #pragma multi_compile _ DOTS_INSTANCING_ON
			//--------------------------------------
			
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
			
			#pragma vertex vert
			#pragma fragment frag
			//#pragma enable_d3d11_debug_symbols

			CBUFFER_START(UnityPerMaterial)
				float4 _ShadowFadeParams;
				float4 _ShadowColor;
				float4 _LightDirection;
				float _ShadowDecayRate;
				float _ShadowPlane;
			CBUFFER_END
						
			struct appdata
			{
			    float4 vertex : POSITION;

				UNITY_VERTEX_INPUT_INSTANCE_ID
			};

			struct v2f
			{
			    float4 vertex : SV_POSITION;
			    float3 worldPos : TEXCOORD0;

				UNITY_VERTEX_INPUT_INSTANCE_ID
				UNITY_VERTEX_OUTPUT_STEREO
			};

			v2f vert(appdata v)
			{
			    v2f o;

				UNITY_SETUP_INSTANCE_ID(v);
			    UNITY_TRANSFER_INSTANCE_ID(v, o);
			    UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);

			    float3 worldpos = mul(GetObjectToWorldMatrix(), v.vertex).xyz;
				
				float3 _LightDir = normalize(_LightDirection.xyz);
				//float3 _LightDir = normalize(float3(-1, -1, 0));
			    float t = max(worldpos.y - _ShadowPlane, 0.0) / dot(float3(0, -1, 0), _LightDir.xyz); // dot(float3(0, -1, 0), _LightDir.xyz)是固定值，可以作为参数传入。
			    worldpos = worldpos + _LightDir * t;
			    o.vertex = mul(unity_MatrixVP, float4(worldpos, 1.0));
			    o.worldPos = worldpos;

			    return o;
			}
						
			float4 frag(v2f i) : SV_Target
			{
				UNITY_SETUP_INSTANCE_ID(i);
				UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);

				float3 centerPos = UNITY_MATRIX_M._m03_m13_m23;
				
			    float4 color;
			    color.xyz = _ShadowColor.xyz;
				float2 deltaVector = i.worldPos.xz - centerPos.xz;
			    float dis = deltaVector.x * deltaVector.x + deltaVector.y * deltaVector.y;
				
				dis = max(dis * _ShadowDecayRate, 0.01);
				dis = 1 / dis;
			    color.w = saturate(pow(dis, _ShadowFadeParams.x) * _ShadowFadeParams.y) * _ShadowColor.w;
				
			    return color;
			}
			

			ENDHLSL
		}
    }
}
