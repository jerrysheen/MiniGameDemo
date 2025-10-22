Shader "Elex/Effect/Mask_UVAdd"
{
    Properties
    {
        [MainColor] _BaseColor ("Color", Color) = (1,1,1,1)
        _Value ("Value", Float ) = 1

        _MainTex ("Texture", 2D) = "white" {}
        _SpeedX ("SpeedX", Float ) = 0
        _SpeedY("SpeedY", Float ) = 0
        _Mask ("Mask", 2D) = "white" {}
        _MaskX("MaskX", Float ) = 0
        _MaskY("MaskY", Float ) = 0
        [Toggle(RECTCLIP)]_UseRectClip("UseRectClip",int) = 0
        _ClipRect("ClipRect", Vector)=(-9999,-9999,9999,9999)
        //	[HideInInspector]_ColorMask("Color Mask", Float) = 14
    }
    SubShader
    {
        Tags
        {
            "Queue" = "Transparent" "RenderType" = "Transparent"
        }
        Blend SrcAlpha One
        Cull Off
        ZWrite Off
        Pass
        {
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma shader_feature _ RECTCLIP
            #include "UnityCG.cginc"
            #include "Assets/Shaders/Include/UIClip.cginc"

            struct VertexInput
            {
                float4 vertex : POSITION;
                float2 texcoord0 : TEXCOORD0;
                half4 color   : COLOR;
            };

            struct VertexOutput
            {
                float4 pos : SV_POSITION;
                float4 uv : TEXCOORD0;
                UNITY_FOG_COORDS(1)
                float4 vertexColor : COLOR;
                #ifdef RECTCLIP
                    float4 mypos:TEXCOORD2;
                #endif
            };


            sampler2D _MainTex;
            sampler2D _Mask;
            half4 _MainTex_ST;
            half4 _BaseColor;
            float4 _Mask_ST;
            float _MaskX;
            float _MaskY;
            float _SpeedX;
            float _SpeedY;
            float _Value;
            float4 _ClipRect;

            VertexOutput vert(VertexInput v)
            {
                VertexOutput o = (VertexOutput)0;
                o.uv.xy = TRANSFORM_TEX(v.texcoord0, _MainTex);
                o.uv.zw = TRANSFORM_TEX(v.texcoord0, _Mask);

                o.vertexColor = v.color;
                #ifdef RECTCLIP
                    o.mypos = v.vertex;
                #endif
                o.pos = UnityObjectToClipPos(v.vertex);
                UNITY_TRANSFER_FOG(o, o.vertex);
                return o;
            }

            // Color blending fragment function
            half4 MixParticleColor(half4 baseColor, half4 particleColor, half4 colorAddSubDiff)
            {
            // #if defined(_COLOROVERLAY_ON) // Overlay blend
            //     half4 output = baseColor;
            //     output.rgb = lerp(1 - 2 * (1 - baseColor.rgb) * (1 - particleColor.rgb), 2 * baseColor.rgb * particleColor.rgb, step(baseColor.rgb, 0.5));
            //     output.a *= particleColor.a;
            //     return output;
            // #elif defined(_COLORCOLOR_ON) // Color blend
            //     half3 aHSL = RgbToHsv(baseColor.rgb);
            //     half3 bHSL = RgbToHsv(particleColor.rgb);
            //     half3 rHSL = half3(bHSL.x, bHSL.y, aHSL.z);
            //     return half4(HsvToRgb(rHSL), baseColor.a * particleColor.a);
            // #elif defined(_COLORADDSUBDIFF_ON) // Additive, Subtractive and Difference blends based on 'colorAddSubDiff'
                // half4 output = baseColor;
                // output.rgb = baseColor.rgb + particleColor.rgb * colorAddSubDiff.x;
                // output.rgb = lerp(output.rgb, abs(output.rgb), colorAddSubDiff.y);
                // output.a *= particleColor.a;
                // return output;
            // #else // Default to Multiply blend
                 return baseColor * particleColor;
            // #endif
            }
            
            float4 frag(VertexOutput i) : COLOR
            {
                float2 speed = float2(_SpeedX, _SpeedY) * _Time.y + i.uv.xy;
                float2 speed2 = float2(_MaskX, _MaskY) * _Time.y + i.uv.zw;

                float4 col = tex2D(_MainTex, speed);
                float4 mask = tex2D(_Mask, speed2);

                
                col.a *= mask.a;
                col.rgba *= _BaseColor * _Value;
                col.rgb = saturate(col * _Value);
                half4 colorAddSubDiff = half4(0, 0, 0, 0);
                half4 vertexColorMix = MixParticleColor(col, i.vertexColor, colorAddSubDiff);
                #ifdef RECTCLIP
                   RectClip(_ClipRect, i.mypos, vertexColorMix.a);
                #endif
                UNITY_APPLY_FOG(i.fogCoord, vertexColorMix);
                return vertexColorMix;
            }
            ENDCG
        }
    }

}