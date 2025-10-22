Shader "Custom/PPOutline"
{
    Properties
    {
        [HideInInspector]_MainTex("Base (RGB)", 2D) = "white" {}
        _Rate("Rate", Float) = 0.5
    	_MinDistance("MinDistance",  Float) = 10
        _MaxDistance("MaxDistance",  Float) = 30
    	_Darkness("勾边颜色深度", Float) = 0.1
//    	_Exponent("Exponent", Float) = 0.2
//        _Strength("Strength", Float) = 0.7
    }
    SubShader
    {
        Pass
        {
            HLSLPROGRAM
            #pragma vertex vert
			#pragma fragment frag
            
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            
            TEXTURE2D(_MainTex);
             float4 _MainTex_TexelSize;
            TEXTURE2D(_CameraDepthTexture);
            float4 _CameraDepthTexture_TexelSize;

            SAMPLER(sampler_MainTex);
            SAMPLER(sampler_CameraDepthTexture);
            TEXTURE2D(_EdgeMaskTexture);
            SAMPLER(sampler_EdgeMaskTexture);

            float4 _EdgeColor;
            float4 _BackgroundColor;
            float  _EdgeOnly;
            float  _DepthThrehold;
            
            float _Rate;
			float _Darkness;
            float _MinDistance;
            float _MaxDistance;
    		// float _Exponent;

            // float _Strength;
            struct Attributes
            {
                float4 positionOS : POSITION;
                float2 uv : TEXCOORD0;
            };
            
            struct Varyings
            {
                float4 vertex : SV_POSITION;
                float2 uv[9] : TEXCOORD0;
            };
            
            Varyings vert(Attributes input)
            {
                Varyings output;
                VertexPositionInputs vertexInput = GetVertexPositionInputs(input.positionOS.xyz);
                output.vertex = vertexInput.positionCS;
                output.uv[0] = input.uv + _CameraDepthTexture_TexelSize.xy * half2(-1, -1) * _Rate;
                output.uv[1] = input.uv + _CameraDepthTexture_TexelSize.xy * half2(0, -1) * _Rate;
                output.uv[2] = input.uv + _CameraDepthTexture_TexelSize.xy * half2(1, -1) * _Rate;
                output.uv[3] = input.uv + _CameraDepthTexture_TexelSize.xy * half2(-1, 0) * _Rate;
                output.uv[4] = input.uv + _CameraDepthTexture_TexelSize.xy * half2(0, 0) * _Rate;
                output.uv[5] = input.uv + _CameraDepthTexture_TexelSize.xy * half2(1, 0) * _Rate;
                output.uv[6] = input.uv + _CameraDepthTexture_TexelSize.xy * half2(-1, 1) * _Rate;
                output.uv[7] = input.uv + _CameraDepthTexture_TexelSize.xy * half2(0, 1) * _Rate;
                output.uv[8] = input.uv + _CameraDepthTexture_TexelSize.xy * half2(1, 1) * _Rate;
                return output;
            }

            // float luminance(float4 color)
            // {
            //     return  0.2125 * color.r + 0.7154 * color.g + 0.0721 * color.b; 
            // }
            //
            // half Sobel(Varyings i)
            // {
            //     const half Gx[9] = {-1,  0,  1,
            //                         -2,  0,  2,
            //                         -1,  0,  1};
            //     const half Gy[9] = {-1, -2, -1,
            //                         0,  0,  0,
            //                         1,  2,  1};     
            //
            //     half texColor;
            //     half edgeX = 0;
            //     half edgeY = 0;
            //     for (int it = 0; it < 9; it++) {
            //         texColor = luminance(SAMPLE_TEXTURE2D(_MainTex,sampler_MainTex, i.uv[it]));
            //         edgeX += texColor * Gx[it];
            //         edgeY += texColor * Gy[it];
            //     }
            //     half edge = 1 - abs(edgeX) - abs(edgeY);
            //     return edge;
            // }
            //
            // // ===========3. 片元着色器=============
            // float4 frag(Varyings i) : SV_Target {
            //     // 求当前像素卷积结果获得edge值
            //     // 得到的edge越小，越有可能是边缘
            //     half edge = Sobel(i)
            //     //根据边缘edge值得大小进行输出结果颜色插值，最后输出边缘颜色
            //     float4 withEdgeColor = lerp(_EdgeColor, SAMPLE_TEXTURE2D(_MainTex, sampler_MainTex,i.uv[4]), edge);
            //     
            //     float4 onlyEdgeColor = lerp(_EdgeColor, float4(1,1,1,1), edge);
            //     return lerp(withEdgeColor, onlyEdgeColor, _EdgeOnly);
            // }


            float4 fragDepthSobel(Varyings i): SV_Target
            {
                float2 offsets[9] = {
					float2(-1, 1),
					float2(0, 1),
					float2(1, 1),
					float2(-1, 0),
					float2(0, 0),
					float2(1, 0),
					float2(-1, -1),
					float2(0, -1),
					float2(1, -1)
				};

				const float4 horizontalDiagCoef = float4(-1, -1, 1, 1);
				const float4 horizontalAxialCoef = float4(0, -1, 0, 1);
				const float4 verticalDiagCoeff = float4(1, 1, -1, -1);
				const float verticalAxialCoef = float4(1, 0, -1, 0);
				// boardlands implementation of sobel filter
				// diagonal / axial values
				float4 depthDiag;
				float4 depthAxial;

            	float _SampleDistance = 1;
				float2 distance = _SampleDistance * _MainTex_TexelSize.xy;
				
				depthDiag.x = Linear01Depth(SAMPLE_DEPTH_TEXTURE(_CameraDepthTexture,sampler_CameraDepthTexture, i.uv[4] + offsets[6] * distance), _ZBufferParams); // (-1, -1)
				depthDiag.y = Linear01Depth(SAMPLE_DEPTH_TEXTURE(_CameraDepthTexture,sampler_CameraDepthTexture, i.uv[4] + offsets[0] * distance), _ZBufferParams); // (-1, 1)
				depthDiag.z = Linear01Depth(SAMPLE_DEPTH_TEXTURE(_CameraDepthTexture,sampler_CameraDepthTexture, i.uv[4] + offsets[2] * distance), _ZBufferParams);// (1, 1)
				depthDiag.w = Linear01Depth(SAMPLE_DEPTH_TEXTURE(_CameraDepthTexture,sampler_CameraDepthTexture, i.uv[4] + offsets[8] * distance), _ZBufferParams); // (1, -1)

				depthAxial.x = Linear01Depth(SAMPLE_DEPTH_TEXTURE(_CameraDepthTexture,sampler_CameraDepthTexture, i.uv[4] + offsets[3] * distance), _ZBufferParams); // (-1, 0)
				depthAxial.y = Linear01Depth(SAMPLE_DEPTH_TEXTURE(_CameraDepthTexture,sampler_CameraDepthTexture, i.uv[4] + offsets[1] * distance), _ZBufferParams); // (0, 1)
				depthAxial.z = Linear01Depth(SAMPLE_DEPTH_TEXTURE(_CameraDepthTexture,sampler_CameraDepthTexture, i.uv[4] + offsets[5] * distance), _ZBufferParams); // (1, 0)
				depthAxial.w = Linear01Depth(SAMPLE_DEPTH_TEXTURE(_CameraDepthTexture,sampler_CameraDepthTexture, i.uv[4] + offsets[7] * distance), _ZBufferParams); // (0, -1)

				float centerDepth = Linear01Depth(SAMPLE_DEPTH_TEXTURE(_CameraDepthTexture,sampler_CameraDepthTexture, i.uv[4]), _ZBufferParams);

				depthDiag /= centerDepth;
				depthAxial -= centerDepth;

				float4 sobelHorizontal = horizontalDiagCoef * depthDiag + horizontalAxialCoef * depthAxial;
				float4 sobelVertical = verticalDiagCoeff * depthDiag + verticalAxialCoef * depthAxial;

				float sobelH = dot(sobelHorizontal, float4(1, 1, 1, 1));
				float sobelV = dot(sobelVertical, float4(1, 1, 1, 1));

				float sobel = sqrt(sobelH * sobelH + sobelV * sobelV);
            	float _Exponent = 1;
				sobel = 1.0 - pow(saturate(sobel), _Exponent);
				float4 color = SAMPLE_TEXTURE2D(_MainTex, sampler_MainTex, i.uv[4]);
				color = _EdgeColor * color * (1 - sobel) + sobel;
				color = color * lerp( SAMPLE_TEXTURE2D(_MainTex, sampler_MainTex, i.uv[4]), float4(1,1,1,1), 1);

				return color;
                
            }

            
            float4 frag(Varyings input) : SV_Target
            {
                const half Gx[9] = {
                    -1,  0,  1,
                    -2,  0,  2,
                    -1,  0,  1
                };
                const half Gy[9] = {
                    -1, -2, -1,
                    0,  0,  0,
                    1,  2,  1
                };
                
                float edgeY = 0;
                float edgeX = 0;    
                float luminance = 0;
                float4 baseColor = SAMPLE_TEXTURE2D(_MainTex, sampler_MainTex, input.uv[4]);
                float4 mask = 0;

            	// float rate 
                // float rateMonster = 2;
                // float rateBuilding = 2;
                // float minRate = min(rateMonster, rateBuilding);
                // float maxRate = max(rateMonster,rateBuilding);// rateMonster < rateBuilding? rateMonster : rateBuilding;
                // float2 tempUV[9]; 
                
                for (int i = 0; i < 9; i++) {
                    // float rate =  (mask.r * rateBuilding  + mask.g * rateMonster);
                    // rate = clamp(rate, 0, rateMonster);
                    // tempUV[i] = (input.uv[i] - input.uv[4]) * minRate;
                    mask += SAMPLE_TEXTURE2D(_EdgeMaskTexture, sampler_EdgeMaskTexture, input.uv[i]);
                    // mask += maskRgb.r + maskRgb.g;
                }
                if (mask.r + mask.g == 0) {
                    return baseColor;
                } 
                mask = SAMPLE_TEXTURE2D(_EdgeMaskTexture, sampler_EdgeMaskTexture, input.uv[4]);
            	half colorCoef = _Darkness;
                for (int i = 0; i < 9; i++) {
                    // float rate =  (mask.r * rateBuilding  + mask.g * rateMonster);
                    // rate = clamp(rate, 0, maxRate);
                    // tempUV[i] = (input.uv[i] - input.uv[4])* rate;
                    float depth = SAMPLE_DEPTH_TEXTURE(_CameraDepthTexture, sampler_CameraDepthTexture, input.uv[i]);
                    luminance = LinearEyeDepth(depth, _ZBufferParams) * colorCoef;
                    edgeX += luminance * Gx[i];
                    edgeY += luminance * Gy[i];
                }
                float depth = SAMPLE_DEPTH_TEXTURE(_CameraDepthTexture, sampler_CameraDepthTexture, input.uv[4]);
            	luminance = LinearEyeDepth(depth, _ZBufferParams) * colorCoef;
                float edge = (1 - abs(edgeX) - abs(edgeY));
                edge = saturate(edge);

            	// float coef = edge;// step(_DepthThrehold,edge);
            	float maskStrenth = edge;
            	   
            	//dis > 300, coef = 1
            	float depthCoef =  smoothstep(_MinDistance, _MaxDistance, luminance);
            	edge = saturate( edge + depthCoef);
            	float4 withEdgeColor = lerp(_EdgeColor, baseColor, edge);

            	// if (luminance > 10)
            	// 	coef = 0.5 ;
            	// else if (luminance > 15)
            	// 	coef = 1;
     
            	// edge *= depthCoef;
            	// coef *= smoothstep(0.0005, 0.001, depth);
            	// float edge1 = edge;
            	float4 color = withEdgeColor * (1 - edge) + edge;
            	color = color * baseColor;
            	// edge *= smoothstep(0, 0.008, depth);
                // edge = step(0.999,edge);
                 // color = float4(1,1,1,1) * edge;
                float4 onlyEdgeColor = lerp(_EdgeColor, float4(1,1,1,1), edge);
                return color;//lerp(_EdgeColor * baseColor, baseColor, maskStrenth);
            }
            
            ENDHLSL
        }
    }
    FallBack "Diffuse"
}