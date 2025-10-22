Shader "Elex/Zombie/Hero_Emission"
{
	Properties
	{
		_BaseColor("Base Color", Color) = (0,0,0)
		_BaseMap("BaseMap", 2D) = "white" {}
		_Softness("柔和度", Range(-1,1)) = 0
		[HDR] _ShadowColor("Shadow Color", Color) = (0,0,0)
		
//		_Alpha("Alpha",Range(0,1))=1
//		_Normal("Normal", 2D) = "bump" {}
		[space(20)]
		[Toggle]_FresnelSwitch("FresnelSwitch", Float) = 1
		[HDR]_FresnelColor("FresnelColor", Color) = (0.1452894,0,1,0)
		_FresnelScale("FresnelScale", Range( 0 , 2)) = 1
		_FresnelPower("FresnelPower", Range( 0 , 10)) = 3
//		_FresnelBlend("FresnelBlend", Range( 0 , 1)) = 0
//		_RouValue("RouValue", Range( 0 , 2)) = 0
		[space(20)]
		
		[Toggle]_UVAnimation("开启V方向纹理动画", Float) = 0
//		_UVSpeed("动画播放速度", Float) = 0
        _UVSpeed ("BaseVec",vector)=(0,1,0,0)
		
		[HDR] _EmissionColor("Emission Color", Color) = (0,0,0)
		_EmissionMask("Emission Mask", 2D) = "white" {}
		
//		[Toggle]_CustomLitDirSwitch("自定义灯光方向开关", Float) = 1
//		_CustomLightDir("自定义灯光方向", Vector) = (0,0,0,0)
		
//		[HDR] _RimColor("Rim Color", Color) = (0,0,0)
//		_RimPower("Rim Power", Float) = 2
		
//		[Toggle(_USE_EMISSION_MAP)]_USE_EMISSION_MAP("是否启用自发光贴图",int) = 0
//		_EmissionMap("EmissionMap", 2D) = "white" {}
//		[ToggleOff] _EnvironmentReflections("Environment Reflections", Float) = 0
		[ToggleUI]_ZWrite("ZWrite", Float) = 1
		[Enum(UnityEngine.Rendering.BlendMode)]_SrcBlend("Src Blend", Float) = 1
        [Enum(UnityEngine.Rendering.BlendMode)]_DstBlend("Dst Blend", Float) = 0
		
		//used for edgeMask pass
		[HideInInspector] _MaskColor("Mask Color", Color) = (1, 1, 1, 1)
		
		[Space(20)]
//		[Toggle]_OutLine("勾边pass", FLoat) = 0
		_OutColor("勾边颜色", Color) = (0, 0, 0, 1)
		_EdgeWidth("勾边宽度",  FLoat) = 0.3
		_Stencil("模板优先级",  int) = 2
//		_MaxEdgeWidth("勾边最大宽度",  FLoat) = 50
		[Toggle(_SCREENSPACE_FIX)]_ScreenSpaceFix("屏幕空间修正（远近一样粗）", FLoat) = 0
	}

	SubShader
	{
		LOD 500
		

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
			Stencil {
                Ref [_Stencil]           // 给模板刷值
                Comp Always     // 始终渲染
                Pass Replace       // 通过Comp测试，且把当前的Ref值2写入Stencil Buffer中
            }
			HLSLPROGRAM
			#pragma multi_compile_instancing
			#pragma multi_compile _ FOG_LINEAR
			// #define _NORMALMAP 1

			#pragma prefer_hlslcc gles
			#pragma exclude_renderers d3d11_9x
			
			// #pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
			// #pragma multi_compile _ LIGHTMAP_ON
			// #pragma multi_compile _ SHADOWS_SHADOWMASK
			// #pragma multi_compile _ LIGHTMAP_SHADOW_MIXING
			// #pragma shader_feature_local_fragment _USE_EMISSION_MAP
			
			//#pragma enable_d3d11_debug_symbols

			#pragma vertex vert
			#pragma fragment frag

			// #if !defined(SHADOWS_SHADOWMASK)
                // #define RECIEVE_REALTIME_SHADOWS 1
            // #endif
			#define SHADERPASS_FORWARD
			
			#define EVALUATE_SH_VERTEX
			#pragma shader_feature_local_fragment _ENVIRONMENTREFLECTIONS_OFF
			
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
			#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/Color.hlsl"
			#include "Packages/com.unity.render-pipelines.core/ShaderLibrary/UnityInstancing.hlsl"
			#include "../Include/ZombieLighting.hlsl"
			#include "../Include/ZombieHeroInput.hlsl"

			TEXTURE2D(_EmissionMask);       SAMPLER(sampler_EmissionMask);
			
			struct VertexInput
			{
				float4 positionOS : POSITION;
				float3 normalOS : NORMAL;
				float4 tangentOS : TANGENT;
				float2 texcoord0 : TEXCOORD0;
				// float2 staticLightmapUV    : TEXCOORD1;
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
				// DECLARE_LIGHTMAP_OR_SH(staticLightmapUV, vertexSH, 6);
				UNITY_VERTEX_INPUT_INSTANCE_ID
			};

			
			half3 LightingHalfLambert(half3 lightColor, half3 lightDir, half3 normal)
            {
                half NdotL = dot(normal, lightDir);
                return lightColor * (NdotL * 0.5 + 0.5);
            }
			
			VertexOutput vert( VertexInput v  )
			{
				VertexOutput o = (VertexOutput)0;
				UNITY_SETUP_INSTANCE_ID(v);
				UNITY_TRANSFER_INSTANCE_ID(v, o);

				o.texcoord0.xy = TRANSFORM_TEX(v.texcoord0.xy,_BaseMap);
				// o.texcoord0.zw = TRANSFORM_TEX(v.texcoord0.xy,_Normal);

				float3 positionWS = TransformObjectToWorld( v.positionOS.xyz );
				float4 positionCS = TransformWorldToHClip( positionWS );

				VertexNormalInputs normalInput = GetVertexNormalInputs( v.normalOS, v.tangentOS );

				o.tSpace0 = float4( normalInput.normalWS, positionWS.x);
				o.tSpace1 = float4( normalInput.tangentWS, positionWS.y);
				o.tSpace2 = float4( normalInput.bitangentWS, positionWS.z);

				o.fogFactor = ComputeFogFactor( positionCS.z );
				
				o.positionCS = positionCS;
				
				return o;
			}

			half4 frag ( VertexOutput IN  ) : SV_Target
			{
				UNITY_SETUP_INSTANCE_ID(IN);
				
				float3 normalWS = normalize( IN.tSpace0.xyz );
				// float3 tangentWS = IN.tSpace1.xyz;
				// float3 bitangentWS = IN.tSpace2.xyz;
				float3 positionWS = float3(IN.tSpace0.w,IN.tSpace1.w,IN.tSpace2.w);
				float3 WorldViewDirection = SafeNormalize(GetWorldSpaceViewDir(positionWS));
				
				float2 texCoord = IN.texcoord0.xy;
				float2 uv2 = IN.texcoord0.xy;
				uv2.xy += _UVAnimation ? _Time.x * _UVSpeed.xy : 0.0f; 

				float4 bcolor = SAMPLE_TEXTURE2D( _BaseMap, sampler_BaseMap, texCoord);
				float emissionMask = SAMPLE_TEXTURE2D(_EmissionMask, sampler_EmissionMask, uv2).r;
				
				float NdotV = saturate(dot( normalWS, WorldViewDirection ));
				float fresnel = ( 0.0 + _FresnelScale * pow( 1.0 - NdotV, _FresnelPower ) );
				// float4 layeredBlend = ( lerp( bcolor,_FresnelColor , _FresnelBlend ) );
				
				float3 Albedo = bcolor.rgb;// ( bcolor + (( _FresnelSwitch )?( ( fresnel * layeredBlend ) ):( float4( 0,0,0,0 ) )) ).rgb;
				
				Light mainLight = GetMainLight();
				// float3 dir= lerp(mainLight.direction,_CustomLitDir.rgb, _CustomLitDirSwitch);
				half NdotL =  dot(normalWS, mainLight.direction) ;
				// half rampNdotL = GetLightingRampHero(NdotL);
				// half rampOpNdotL = GetLightingRampHero(-NdotL);
				//[-1,1] limit to [-1, 0]
				NdotL = saturate(-NdotL + _Softness) ;
				half3 color = Albedo.rgb * (1 - NdotL) + Albedo.rgb * _ShadowColor.rgb * NdotL  ;

				color.rgb += ( _FresnelSwitch )?(_FresnelColor.rgb * fresnel) : (float3(0,0,0));
				color.rgb += _EmissionColor.rgb * emissionMask;
				color.rgb = MixFog(color.rgb, IN.fogFactor);
				// color.rgb = half3(1-rampNdotL,1-rampNdotL,1-rampNdotL);
				return float4(color,1);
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

				output.positionCS = TransformObjectToHClip(input.positionOS.xyz);
				return output;
			}

			half4 ShadowPassFragment(VertexOutput input) : SV_TARGET
			{
				return 0;
			}
            
            ENDHLSL
        }

//		 Pass
//        {
//            Name "OutLine"
//            Tags
//            {
//                "LightMode" = "OutLine"
//            }
//			Stencil {
//                Ref [_Stencil]
//                Comp NotEqual // 不相等才通过，那么相等的都会被pass，所以着色区域不会做任何渲染，因为前面着色区域Ref都是2
//                Pass Keep     // Stencil Buffer默认值是0，所以其他地方就保留啦
//			}
//	        Cull Front
//            Blend SrcAlpha OneMinusSrcAlpha
//            ZWrite On
////            ZTest Less
////            Offset -1 , 0
//            
//            HLSLPROGRAM
//            // Required to compile gles 2.0 with standard srp library
//            #pragma prefer_hlslcc gles
//            #pragma exclude_renderers d3d11_9x
//
//            #pragma vertex vertOutLine
//            #pragma fragment fragOutLine
//
//            // -------------------------------------
//            // Unity defined keywords
//            #pragma multi_compile_fog
//            #pragma multi_compile_instancing
//            #pragma shader_feature _NORMALSOURCE_NORMAL _NORMALSOURCE_TANGENT
//            #pragma shader_feature_local _SCREENSPACE_FIX
//
//            //#pragma enable_d3d11_debug_symbols
//            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/SurfaceInput.hlsl"
//            
//            CBUFFER_START(UnityPerMaterial)
//                half4 _OutColor;
//                float _EdgeWidth;
//				float _ScreenSpaceFix;
//            CBUFFER_END
//
//            //global 
//            float _OutlineColor;
//            float _OutlineMaxWidth;
//
//            struct Attributes
//            {
//                float4 positionOS       : POSITION;
//                float3 normal : NORMAL;
//                float4 tangent : TANGENT;
//                UNITY_VERTEX_INPUT_INSTANCE_ID
//            };
//
//            struct Varyings
//            {
//                float fogCoord  : TEXCOORD1;
//                float4 vertex : SV_POSITION;
//
//                UNITY_VERTEX_INPUT_INSTANCE_ID
//                UNITY_VERTEX_OUTPUT_STEREO
//            };
//
//            
//            Varyings vertOutLine(Attributes input)
//            {
//                Varyings output = (Varyings)0;
//
//                UNITY_SETUP_INSTANCE_ID(input);
//                UNITY_TRANSFER_INSTANCE_ID(input, output);
//                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(output);
//                
//	            #if defined(_NORMALSOURCE_NORMAL)
//	                float3 normalOS = input.normal;
//	            #else
//	                float3 normalOS = input.tangent.xyz;
//	            #endif
//
//            	float width = min(_EdgeWidth, _OutlineMaxWidth);
//        // #ifdef _OUTLINEOBJ_OFF
//        #if 1
//            	#if _SCREENSPACE_FIX
//            		VertexPositionInputs vertexInput = GetVertexPositionInputs(input.positionOS.xyz );// + normalize (input.normal) * _OutColor.a*0.1 * (vv.z+0.5)); 
//	                output.vertex = vertexInput.positionCS;
//	                // float4 vv = mul(UNITY_MATRIX_MVP,float4(normalOS,0));
//	                float3 nov = mul(UNITY_MATRIX_IT_MV,float4(normalOS,0)).xyz;
//            		nov = mul(float4(normalize(nov),0), UNITY_MATRIX_I_P).xyz;
//            		float ctrlCSw = output.vertex.w;// clamp(output.vertex.w,0,80); 
//	                output.vertex.xy += normalize(nov.xy) * 0.01 * ctrlCSw * width; //
//            	#else
//					VertexPositionInputs vertexInput = GetVertexPositionInputs(input.positionOS.xyz + normalize(input.normal) * 0.3 * width);// + normalize (input.normal) * _OutColor.a*0.1 * (vv.z+0.5)); 
//	                output.vertex = vertexInput.positionCS;
//            	#endif
//        #else
//            	
//                //float3 vv = mul(UNITY_MATRIX_IT_MV,input.positionOS).xyz;
//                VertexPositionInputs vertexInput =  GetVertexPositionInputs(input.positionOS.xyz +  normalOS * 0.02) ;//* (vv.z+0.5));
//                output.vertex = vertexInput.positionCS;
//        #endif
//
//
//                //output.vertex.z += input.normal*2;
//                output.fogCoord = ComputeFogFactor(vertexInput.positionCS.z);
//
//                return output;
//            }
//
//            half4 fragOutLine(Varyings input) : SV_Target
//            {
//                UNITY_SETUP_INSTANCE_ID(input);
//                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(input);
//                
//                half3 color = _OutColor.rgb;
//                color = MixFog(color, input.fogCoord);
//                return half4(color, 1.0);
//            }
//            ENDHLSL
//        }

//		Pass
//        {
//            Name "OutlineGPUSkin"
//            Tags
//            {
//                "LightMode"="OutlineGPUSkin"
//            }
//            Stencil
//            {
//                Ref 0
//                Comp equal
//                Pass incrWrap
//                Fail keep
//                ZFail keep
//            }
//            Cull Front
//            Blend SrcAlpha OneMinusSrcAlpha
//            ZWrite On
//            Offset -1 , 0
//            HLSLPROGRAM
//            #pragma target 3.0
//            #pragma vertex AnimationVertOutline
//            #pragma fragment AnimationFragOutline
//            #pragma multi_compile_instancing
//            #define CUSTOM_ANIMATION_INPUT
//
//            //#pragma enable_d3d11_debug_symbols
//             #include "Assets/Shaders/Include/AnimationInstancing/AnimationInstancing.hlsl"
//            #include "Assets/Shaders/Include/Math/AnimationInput.hlsl"
//            #include "Assets/Shaders/Include/Shadow/PlannarShadow.hlsl"
//
//            AnimationOutPut AnimationVertOutline(AnimationInput input)
//            {
//                AnimationOutPut output = (AnimationOutPut)0;
//
//                UNITY_SETUP_INSTANCE_ID(input);
//                UNITY_TRANSFER_INSTANCE_ID(input, output);
//                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(output);
//
//                float4 vert = SkinDQ(input.uv1, input.uv2, input.vertex);
//                float4 normal = SkinDQRotation(input.uv1, input.uv2, input.normal);
//
//                float3 nov = mul(UNITY_MATRIX_IT_MV,normal).xyz;
//                nov = mul(float4(nov,0), UNITY_MATRIX_I_P).xyz;
//                //OUTLINE
//                vert.xy += normalize(normal.xy) * vert.w * _InstanceOutlineWeight; //
//                
//                output.vertex = TransformObjectToHClip(vert.xyz);
//                // output.normal = TransformObjectToWorldDir(normal.xyz);
//                // output.uv = input.uv;
//                // output.worldPos = TransformObjectToWorld(vert.xyz);
//                output.fogCoord = ComputeFogFactor(input.vertex.z);
//                return output;
//            }
//            
//            float4 AnimationFragOutline(AnimationOutPut i) :COLOR
//            {
//                UNITY_SETUP_INSTANCE_ID(i);
//                // float3 centerPos = UNITY_MATRIX_M._m03_m13_m23;
//				            
//                // float4 color = _InstanceShadowColor;
//                // color.xyz = _InstanceShadowColor.xyz;
//                // float2 deltaVector = i.vertex.xz - centerPos.xz;
//                // float dis = deltaVector.x * deltaVector.x + deltaVector.y * deltaVector.y;
//				            //
//                // dis = max(dis * _InstanceShadowDecayRate, 0.01);
//                // dis = 1 / dis;
//                // color.w = saturate(pow(dis, _InstanceShadowFadeParams.x) * _InstanceShadowFadeParams.y) * _InstanceShadowColor.w;
//				half3 color = _InstanceOutlineColor.rgb;
//                color = MixFog(color, i.fogCoord);
//                return half4(color, 1.0);
//            }
//
//            ENDHLSL
//        }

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
//				float3 normalOS : NORMAL;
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
//            	// #if defined(_NORMALSOURCE_NORMAL)
//                float3 normalOS = input.normalOS;
//            // #else
//                // float3 normalOS = input.tangent.xyz;
//            // #endif
//                VertexPositionInputs vertexInput = GetVertexPositionInputs(input.positionOS.xyz);
//            	float3 nov = mul(UNITY_MATRIX_IT_MV,float4(normalOS,0)).xyz;
//            	nov = mul(float4(nov,0), UNITY_MATRIX_I_P).xyz;
//            	float _EdgeWidth = 0.0;
//               
//                output.vertex = vertexInput.positionCS;
//				output.vertex.xy += normalize(nov.xy) * 0.02 * output.vertex.w * _EdgeWidth; 
//                return output;
//            }
//
//            float4 frag(Varyings input) : SV_Target
//            {
//            	UNITY_SETUP_INSTANCE_ID(v);
//                return float4(0,1,0,0);
//            }
//
//            ENDHLSL
//        }

	}
//	CustomEditor "UnityEditor.ShaderGraph.PBRMasterGUI"
	Fallback "Hidden/InternalErrorShader"
}
	
