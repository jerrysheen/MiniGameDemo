Shader "Elex/Mob/Mob_Unlit_Shader"
{
    Properties
    {
        [Toggle(_USE_ALBEDO_TEX)] _USE_ALBEDO_TEX ("是否使用颜色贴图", Float) = 0
        _MainTex0 ("Albedo0 (RGB)", 2D) = "white" {}
        _MainTex1 ("Albedo1 (RGB)", 2D) = "white" {}
        Color0 ("Color0", Color) = (1,1,1,1)
        Color1 ("Color1", Color) = (1,1,1,1)
        _Weight ("Weight", Range(0, 100)) = 1
        _LightsIntensity ("Lights Intensity", Range(0, 50)) = 1
        _LightTint ("Light Tint", Color) = (1,1,1,1)
        _ShadowTint ("shadowTint", Color) = (1,1,1,1)
        _GIIntensity("GI Intensity", Range(0, 1)) = 1
    }
    SubShader
    {
        LOD 0

		Tags { "RenderPipeline"="UniversalPipeline" "RenderType"="Opaque" "Queue"="Geometry" }
		Cull Back
        ZWrite On
        ZTest LEqual

        Pass
        {
            Name "Forward"
			Tags { "LightMode"="UniversalForward" }
            
            HLSLPROGRAM
            #pragma target 2.0
            #pragma vertex vert
            #pragma fragment frag
            #pragma multi_compile_instancing
            // #pragma multi_compile _ LIGHTMAP_ON
            // #pragma multi_compile _ SHADOWS_SHADOWMASK
            #pragma shader_feature_local _USE_ALBEDO_TEX

            #define LIGHTMAP_ON 1
            #define SHADOWS_SHADOWMASK 1

            // // make fog work
            // #pragma multi_compile_fog

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
			#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/UnityInstancing.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
            //#pragma enable_d3d11_debug_symbols

            struct appdata
            {
                float4 vertex : POSITION;
                float4 normal : NORMAL;
                float4 color : COLOR;
                float4 texcoord0 : TEXCOORD0;
                float4 staticLightmapUV : TEXCOORD1;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            struct v2f
            {
                float4 clipPos : SV_POSITION;
                float4 texcoord0 : TEXCOORD0;
                float4 texcoord1 : TEXCOORD1;
                DECLARE_LIGHTMAP_OR_SH(staticLightmapUV, vertexSH, 2);
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

            CBUFFER_START(UnityPerMaterial)
            float4 _ShadowTint;
            float4 _LightTint;
            float4 Color0;
            float4 Color1;
            float4 _MainTex0_ST;
            float4 _MainTex1_ST;
            float _LightsIntensity;
            float _ShadowIntensity;
            float _Weight;
            float _GIIntensity;
			CBUFFER_END

            TEXTURE2D(_MainTex0);       SAMPLER(sampler_MainTex0);
            TEXTURE2D(_MainTex1);       SAMPLER(sampler_MainTex1);

            v2f vert (appdata v)
            {
                v2f o;
			    UNITY_SETUP_INSTANCE_ID(v);
                UNITY_TRANSFER_INSTANCE_ID(v, o);
                o.clipPos = TransformObjectToHClip(v.vertex.xyz);
			    o.texcoord0.w = v.color.r;
			    o.texcoord0.xy = TRANSFORM_TEX(v.texcoord0.xy, _MainTex0);
                o.texcoord1.xy = TRANSFORM_TEX(v.texcoord0.xy, _MainTex1);
			    OUTPUT_LIGHTMAP_UV(v.staticLightmapUV, unity_LightmapST, o.staticLightmapUV);
                return o;
            }

            half4 frag (v2f i) : SV_Target
            {
                UNITY_SETUP_INSTANCE_ID(i);
                #if defined(_USE_ALBEDO_TEX)
                half4 col = lerp(SAMPLE_TEXTURE2D(_MainTex0, sampler_MainTex0, i.texcoord0.xy),
                    SAMPLE_TEXTURE2D(_MainTex1, sampler_MainTex1, i.texcoord1.xy), saturate(i.texcoord0.a * _Weight));
                #else
                half4 col = lerp(Color0, Color1, saturate(i.texcoord0.a * _Weight));
                #endif
                

                const half3 bakedGI = SAMPLE_GI(i.staticLightmapUV, half3(0, 0, 0), float3(0, 0, 1)) * _GIIntensity;
                const float shadowMask = SAMPLE_SHADOWMASK(i.staticLightmapUV);
                float3 lightColor = _LightTint.rgb * _LightsIntensity;

                col.rgb = col.rgb * (lerp(_ShadowTint.rgb , lightColor, shadowMask) + bakedGI);
                
                col.a = 1;
                return col;
            }
            ENDHLSL
        }
        
        UsePass "Universal Render Pipeline/Simple Lit/Meta"
    }
}
