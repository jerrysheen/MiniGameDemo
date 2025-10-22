Shader "Custom/toon_water_simple"
{
    Properties
    {
        _Water_Absorption_Scatter_Map("水体颜色图", 2D) = "white" {}
        _Water_Bump_Map("噪声图", 2D) = "white" {}
//        [MainColor]_("Base Color (RGBA)", Color)=(1,1,1,1)
//        [MainColor]_BaseColor("Base Color (RGBA)", Color)=(1,1,1,1)
//        [MainColor]_BaseColor("Base Color (RGBA)", Color)=(1,1,1,1)

        [Toggle(_CUSTOM_DEPTH)]_Custom_Depth("自定义深度图",Float)=0
        [ShowProperty(_CUSTOM_DEPTH)]_Water_Depth_Map("深度图", 2D) = "white" {}
        [ShowProperty(_CUSTOM_DEPTH)]_custom_depth_value("深度图深度", Range(0,100))=10
        _normal_strength("bump法线波形强度", Range(0,20))=0.6
        _max_visibility("最大视觉深度", Range(0,100))=6.8
        _refractive_strength("refractive strength折射强度", Range(0,10))=1

        [Space(20)]
        [Toggle(_PBR_SPECULAR)]_PBR_Specular("PBR Specular高光",Float)=0
        [ShowProperty(_PBR_SPECULAR)]_UVSpeed("法线UV动画速度(x,y)",  Vector) = (0.0, 0.0, 0.0, 0.0)
        [ShowProperty(_PBR_SPECULAR)]_specular("Specular Intensity高光强度", Range(0,1))=0.3
        [ShowProperty(_PBR_SPECULAR)]_metallic("Metallic金属度", Range(0,1))=0.5
        [ShowProperty(_PBR_SPECULAR)]_smoothness("Smoothness光泽度", Range(0,1))=0.06
        [Toggle(_REFLECTION)]_Reflection("Reflection 反射",Float)=0
        [ShowProperty(_REFLECTION)]_reflective_distort("反射扰动", Range(0,0.5))=0.1
        
        [Space(20)]
//        [Toggle(_SSS)]_Sss("SSS",Float)=0
//        [ShowProperty(_SSS)]_Scatter_Ramp("SSS Ramp图", 2D) = "white" {}
//        [ShowProperty(_SSS)]_sss_strength("SSS强度", Float)=0.6
//        [ShowProperty(_SSS)]_sss_distort("SSS扰动", Float)=0.6
//        [ShowProperty(_SSS)]_sss_power("SSS范围", Float)=0.6
//        [ShowProperty(_SSS)]_sss_scale("SSS缩放", Float)=0.6
        
        [Space(20)]
        _foam_color("泡沫颜色 (RGBA)", Color)=(1,1,1,1)
        _FoamTex("泡沫图", 2D) = "white" {}
        _FoamTex2("泡沫图2", 2D) = "white" {}
        _foam_tex_uvscale("泡沫图UV缩放",  Range(0,200))=10
        _foam_scope("泡沫深度区间",  Range(0,20))=4
        [Space(10)]
        _foam_01_interval("流动泡沫间隔",  Range(0,10))=1
        _foam_01_width("流动泡沫范围",  Range(1,20))=5
//        _foam_01_offPercent("流动泡沫离岸间隔",  Range(0,1))=0.99
//        _foam_01_interval2("流动泡沫间隔2",  Range(0,10))=1

        _foam_01_distort_noise_scale("流动泡沫噪波图缩放",  Range(0,5))=2
        _foam_01_speed("流动泡沫12流动速度UV Anim",  Range(0,1))=10
        _foam_02_speed("流动泡沫34流动速度UV Anim",  Range(0,1))=10      
        
//        [Space(10)]
//        _Wave_Tex("浪花图", 2D) = "white" {}
//        _WaveUVSpeed("浪花UV动画速度(x,y)",  Vector) = (0.0, 0.0, 0.0, 0.0)
//
//        _foam_02_width("静态泡沫范围",  Range(0.01,10))=2
//        _foam_02_distort_strength("静态泡沫强度",  Range(0,10))=1
//        _foam_02_distort_noise_scale("静态泡沫噪波图缩放",  Range(0,5))=2
//        [HideInInspector]_Foam_Distort_Noise("foam distort noise",2D) = "white"{}
         [HideInInspector]_Planar_Reflection_Texture("reflect RTT",2D) = "white"{}
//        _Water_Bump_Map("噪声图", 2D) = "white" {}
//        _Water_Bump_Map
    }
    SubShader
    {
        Tags {
            "RenderPipeline" = "UniversalPipeline" "RenderType"="Transparent" "Queue"="Transparent"
        }
        LOD 500
        Pass
        {
             Tags
            {
                "LightMode" = "UniversalForward"
            }
            
            Blend SrcAlpha OneMinusSrcAlpha
            ZWrite Off
            ZTest LEqual
        
            HLSLPROGRAM
            #pragma multi_compile _ FOG_LINEAR
            // #pragma shader_feature _SMOOTHNESS_ONEMINUS
            // #pragma enable_d3d11_debug_symbols
           
            #pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE _MAIN_LIGHT_SHADOWS_SCREEN
            // #pragma multi_compile _ _ADDITIONAL_LIGHTS_VERTEX _ADDITIONAL_LIGHTS
            // #pragma multi_compile _ _ADDITIONAL_LIGHT_SHADOWS
            //#pragma multi_compile_fragment _ _SHADOWS_SOFT
            #pragma shader_feature_local _PBR_SPECULAR
            #pragma shader_feature_local _CUSTOM_DEPTH
            
            // #pragma multi_compile_fog
            #pragma vertex vert_simple
            #pragma fragment frag_simple
            // #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
			// #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
			#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/Color.hlsl"
			#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/UnityInstancing.hlsl"
            #include "Assets/Shaders/Scene/Water/toon_water_common.hlsl"
            
            Varyings vert_simple(Attributes input)
            {
                Varyings output = (Varyings)0;

                VertexPositionInputs vertexInput = GetVertexPositionInputs(input.positionOS.xyz);
                VertexNormalInputs normalInput = GetVertexNormalInputs(input.normalOS,input.tangentOS);

                real sign = input.tangentOS.w * GetOddNegativeScale();
                half4 tangentWS = half4(normalInput.tangentWS,sign);
                
                output.uv = input.texcoord;
                output.normalWS = normalInput.normalWS;
                output.tangentWS = tangentWS;
                output.positionWS = vertexInput.positionWS;
                output.positionCS = vertexInput.positionCS;
                output.shadowCoord = GetShadowCoord(vertexInput);
                output.fogFactor = ComputeFogFactor(vertexInput.positionCS.z);
                return output;
            }
            
            float4 Calculate_Foam_simple2(float depth,float2 texcoord)
            {
                float noise_origin = SAMPLE_TEXTURE2D(_Water_Bump_Map, sampler_Water_Bump_Map,texcoord * _foam_01_distort_noise_scale - float2( _Time.y,0) * _foam_01_speed/5);
                float foam_scope = 1 - saturate(depth/_foam_scope);  //[0,1]
                half4 baseColor = SAMPLE_TEXTURE2D(_FoamTex, sampler_FoamTex, texcoord * _foam_tex_uvscale - float2(depth + sin(_Time.x),0) * _foam_01_speed);
                // half4 baseColor2 = SAMPLE_TEXTURE2D(_FoamTex, sampler_LinearRepeat,(texcoord+float2(0,0)) * _foam_tex_uvscale - float2(depth + _Time.y, 0) * _foam_01_speed * 1.2);

                // float foam_1 = _foam_01_width * sin(_foam_01_interval * depth + _Time.y * _foam_01_speed);
                float foam_1 = _foam_01_width * cos(_foam_01_interval * depth);
                float alpha = saturate(1-abs(0.5 - foam_scope)*2);
                // foam_1 = step(0.1,foam_1); 
                //foam_1 <= 1, foam_1 = 1， else 0
                foam_1 = step(1,foam_1);
                float noiseAffector = saturate(noise_origin * 2 - 0.4) ;
                foam_1 *= noiseAffector;
                alpha *= noiseAffector;
                //foam_1 < 0.1, foam_1 = 1 else 0
                foam_1 = step(0.1,foam_1); 

                // float foam_2 = 0;//
                // float noise_origin2 = SAMPLE_TEXTURE2D(_Water_Bump_Map,sampler_LinearRepeat,texcoord * _foam_02_distort_noise_scale);
                // foam_2 =  1 - saturate((sin( noise_origin2 * 2* PI) * _foam_02_distort_strength)/_foam_02_width);
                // foam_2 = step(0.1,foam_2);
                // foam_2 = 0;

                float foam = saturate(foam_1);// + foam_2);
                // foam *= foam_scope;
                // float3 color = foam * baseColor.rgb;// + baseColor2);
                // alpha = alpha * max(baseColor.r, baseColor2.r);// ( baseColor.r + baseColor2.r);
                // return float4(noiseAffector,noiseAffector,noiseAffector, 1);//alpha * baseColor.r);
                return float4(foam * baseColor.rgb, alpha * baseColor.r);
            }

                
            float4 Calculate_Foam_simple3(float depth,float2 texcoord)
            {
                float noise_origin = SAMPLE_TEXTURE2D(_Water_Bump_Map, sampler_Water_Bump_Map,texcoord * _foam_01_distort_noise_scale);
                // float foam_scope = 1 - saturate(depth/_foam_scope);  //[0,1]
                float noiseAffector = saturate(noise_origin * 2 - 1) ;
                  // noiseAffector = 1;//step(0.4,noiseAffector);
                float noiseAffector2 = saturate((1-noise_origin) * 2 - 1) ;
                float timeCoef = _foam_01_speed;
                float timeCoef3 = _foam_02_speed;
                float foamRange = _foam_01_interval;
                
                float offsetX = (depth + sin(_Time.y * timeCoef)) * foamRange;
                float offsetX2 = (depth + sin(_Time.y * timeCoef + noise_origin * 3) + 1) * foamRange;
                float offsetX3 = (depth + sin(_Time.y * timeCoef3)) * foamRange;
                float offsetX4 = (depth + sin(_Time.y * timeCoef3 + noise_origin * 3) + 1) * foamRange;
                float2 uv = texcoord * float2(0,_foam_tex_uvscale);
                // float2 uv2 = texcoord * float2(0,_foam_tex_uvscale) + float2(offsetX2 ,0);
                
                float foam = SAMPLE_TEXTURE2D(_FoamTex, sampler_FoamTex,uv + float2(offsetX,0)).r * noiseAffector;
                float foam2 = SAMPLE_TEXTURE2D(_FoamTex, sampler_FoamTex,uv + float2(offsetX2,0)).r * noiseAffector;
                float foam3 = SAMPLE_TEXTURE2D(_FoamTex2, sampler_FoamTex2,uv+ float2(offsetX3,0)).r * noiseAffector2;
                float foam4 = SAMPLE_TEXTURE2D(_FoamTex2, sampler_FoamTex2,uv+ float2(offsetX4,0)).r* noiseAffector2;
                
                foam = saturate( foam + foam2 + foam3 + foam4);
                float alpha = pow(1 - saturate(depth/_foam_scope), 0.3);  //[0,1]
                // float alpha = saturate(depth * 0.7);
                float4 c = float4(foam, foam, foam, alpha);
                // return baseColor;
                return c;
            }
            
            void frag_simple(Varyings IN,out half4 finalColor : SV_Target0)
            {
                float3 normalTS = Noise_To_Normal(IN.uv +  float2(_UVSpeed.x*_Time.x, _UVSpeed.y*_Time.x) );
                custom_surfaceData surface_data = Create_SurfaceData(float3(0.5,0.5,0.5),_specular,_metallic,_smoothness,normalTS);
                custom_inputData input_data = Create_InputData(IN,surface_data);

                 float depth = 0;//Calculate_Depth(input_data).r;
            #if _CUSTOM_DEPTH
                 depth = (1 - SAMPLE_TEXTURE2D(_Water_Depth_Map,sampler_PointClamp,IN.uv).r)*_custom_depth_value;
            #else
                 depth = Calculate_Depth(input_data).r;
            #endif
              
                // float3 refraction = Calculate_Refraction(depth,input_data);
                float4 color_ramp = SAMPLE_TEXTURE2D(_Water_Absorption_Scatter_Map, sampler_Water_Absorption_Scatter_Map, float2(depth/_max_visibility,0));
                half alpha  = pow(saturate(depth.r * 0.7),0.9);
                float3 reflection = float3(0,0,0);
                // #ifdef _REFLECTION
                // reflection = Calculate_Reflection(input_data);
                // #endif
                float3 specular = float3(0,0,0);
                float Fresnel = saturate(pow(1.0 - dot(input_data.normalWS,input_data.viewDirectionWS),5));
                #ifdef _PBR_SPECULAR
                Light mainLight = GetMainLight(TransformWorldToShadowCoord(IN.positionWS));
                specular = saturate(Simple_Specular(input_data,surface_data,mainLight)) * _specular;
                #endif
                // float3 sss = Calculate_SSS(depth,mainLight,input_data);
                float4 foam = Calculate_Foam_simple3(depth,IN.uv);
                float3 water_color = lerp(color_ramp.rgb,reflection,Fresnel) + specular ;
                float3 foam_color = foam.rgb;
                float3 final_color = water_color + foam_color * foam.a;//pow(foam.a,1));
                // final_color.rgb = specular;
                //
                // float fogFactor = ComputeFogFactor(IN.positionCS.z);
                final_color.rgb = MixFog(final_color.rgb,IN.fogFactor);
                // float alpha = lerp(color_ramp.a, 1, 1 - foam.a);
	            // final_color.rgb =  half3(depth, depth, depth);                
                finalColor = float4(final_color,alpha);
            }
            ENDHLSL
        }
    }
     SubShader
    {
        Tags {
            "RenderPipeline" = "UniversalPipeline" "RenderType"="Transparent" "Queue"="Transparent"
        }
        LOD 300
        Pass
        {
             Tags
            {
                "LightMode" = "UniversalForward"
            }
            
            Blend SrcAlpha OneMinusSrcAlpha
            ZWrite Off
            ZTest LEqual
        
            HLSLPROGRAM
            #pragma multi_compile _ FOG_LINEAR
            // #pragma shader_feature _SMOOTHNESS_ONEMINUS
            // #pragma enable_d3d11_debug_symbols
           
            #pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE _MAIN_LIGHT_SHADOWS_SCREEN
            // #pragma multi_compile _ _ADDITIONAL_LIGHTS_VERTEX _ADDITIONAL_LIGHTS
            // #pragma multi_compile _ _ADDITIONAL_LIGHT_SHADOWS
            //#pragma multi_compile_fragment _ _SHADOWS_SOFT
            // #pragma shader_feature_local _PBR_SPECULAR
            #pragma shader_feature_local _CUSTOM_DEPTH
            
            // #pragma multi_compile_fog
            #pragma vertex vert_simple
            #pragma fragment frag_simple
            // #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
			// #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
			#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/Color.hlsl"
			#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/UnityInstancing.hlsl"
            #include "Assets/Shaders/Scene/Water/toon_water_common.hlsl"
            
            Varyings vert_simple(Attributes input)
            {
                Varyings output = (Varyings)0;

                VertexPositionInputs vertexInput = GetVertexPositionInputs(input.positionOS.xyz);
                VertexNormalInputs normalInput = GetVertexNormalInputs(input.normalOS,input.tangentOS);

                real sign = input.tangentOS.w * GetOddNegativeScale();
                half4 tangentWS = half4(normalInput.tangentWS,sign);
                
                output.uv = input.texcoord;
                output.normalWS = normalInput.normalWS;
                output.tangentWS = tangentWS;
                output.positionWS = vertexInput.positionWS;
                output.positionCS = vertexInput.positionCS;
                output.shadowCoord = GetShadowCoord(vertexInput);
                output.fogFactor = ComputeFogFactor(vertexInput.positionCS.z);
                return output;
            }
            
            float4 Calculate_Foam_simple3(float depth,float2 texcoord)
            {
                float noise_origin = SAMPLE_TEXTURE2D(_Water_Bump_Map, sampler_Water_Bump_Map,texcoord * _foam_01_distort_noise_scale);
                // float foam_scope = 1 - saturate(depth/_foam_scope);  //[0,1]
                float noiseAffector = saturate(noise_origin * 2 - 1) ;
                  // noiseAffector = 1;//step(0.4,noiseAffector);
                float noiseAffector2 = saturate((1-noise_origin) * 2 - 1) ;
                float timeCoef = _foam_01_speed;
                float timeCoef3 = _foam_02_speed;
                float foamRange = _foam_01_interval;
                
                float offsetX = (depth + sin(_Time.y * timeCoef)) * foamRange;
                float offsetX2 = (depth + sin(_Time.y * timeCoef + noise_origin * 3) + 1) * foamRange;
                float offsetX3 = (depth + sin(_Time.y * timeCoef3)) * foamRange;
                float offsetX4 = (depth + sin(_Time.y * timeCoef3 + noise_origin * 3) + 1) * foamRange;
                float2 uv = texcoord * float2(0,_foam_tex_uvscale);
                // float2 uv2 = texcoord * float2(0,_foam_tex_uvscale) + float2(offsetX2 ,0);
                
                float foam = SAMPLE_TEXTURE2D(_FoamTex, sampler_FoamTex,uv + float2(offsetX,0)).r * noiseAffector;
                float foam2 = SAMPLE_TEXTURE2D(_FoamTex, sampler_FoamTex,uv + float2(offsetX2,0)).r * noiseAffector;
                float foam3 = SAMPLE_TEXTURE2D(_FoamTex2, sampler_FoamTex2,uv+ float2(offsetX3,0)).r * noiseAffector2;
                float foam4 = SAMPLE_TEXTURE2D(_FoamTex2, sampler_FoamTex2,uv+ float2(offsetX4,0)).r* noiseAffector2;
                
                foam = saturate( foam + foam2 + foam3 + foam4);
                float alpha = pow(1 - saturate(depth/_foam_scope), 0.3);  //[0,1]
                // float alpha = saturate(depth * 0.7);
                float4 c = float4(foam, foam, foam, alpha);
                // return baseColor;
                return c;
            }
            
            void frag_simple(Varyings IN,out half4 finalColor : SV_Target0)
            {
                float3 normalTS = Noise_To_Normal(IN.uv +  float2(_UVSpeed.x*_Time.x, _UVSpeed.y*_Time.x) );
                custom_surfaceData surface_data = Create_SurfaceData(float3(0.5,0.5,0.5),_specular,_metallic,_smoothness,normalTS);
                custom_inputData input_data = Create_InputData(IN,surface_data);

                float depth = 0;//Calculate_Depth(input_data).r;
            #if _CUSTOM_DEPTH
                 depth = (1 - SAMPLE_TEXTURE2D(_Water_Depth_Map,sampler_PointClamp,IN.uv).r)*_custom_depth_value;
            #else
                 depth = Calculate_Depth(input_data).r;
            #endif
                
                // float3 refraction = Calculate_Refraction(depth,input_data);
                float4 color_ramp = SAMPLE_TEXTURE2D(_Water_Absorption_Scatter_Map, sampler_Water_Absorption_Scatter_Map, float2(depth/_max_visibility,0));
                half alpha  = pow(saturate(depth.r * 0.7),0.9);
                float3 reflection = float3(0,0,0);
                // #ifdef _REFLECTION
                // reflection = Calculate_Reflection(input_data);
                // #endif
                float3 specular = float3(0,0,0);
                // float Fresnel = saturate(pow(1.0 - dot(input_data.normalWS,input_data.viewDirectionWS),5));
                // #ifdef _PBR_SPECULAR
                // Light mainLight = GetMainLight(TransformWorldToShadowCoord(IN.positionWS));
                // specular = saturate(Simple_Specular(input_data,surface_data,mainLight)) * _specular;
                // #endif
                // float3 sss = Calculate_SSS(depth,mainLight,input_data);
                float4 foam = Calculate_Foam_simple3(depth,IN.uv);
                float3 water_color = color_ramp.rgb;//lerp(color_ramp.rgb,reflection,Fresnel) + specular ;
                float3 foam_color = foam.rgb;
                float3 final_color = water_color;//+ foam_color * foam.a;//pow(foam.a,1));
                // final_color.rgb = specular;
                //
                // float fogFactor = ComputeFogFactor(IN.positionCS.z);
                final_color.rgb = MixFog(final_color.rgb,IN.fogFactor);
                // float alpha = lerp(color_ramp.a, 1, 1 - foam.a);
	            // final_color.rgb =  half3(depth, depth, depth);                
                finalColor = float4(final_color,alpha);
            }
            ENDHLSL
        }
    }
}
