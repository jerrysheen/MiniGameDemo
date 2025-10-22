Shader "Elex/Effect/Add"
{
    Properties
    {
        _Color("Titnt",Color) = (1,1,1,1)
        _MainTex("Texture", 2D) = "white" {}
        [Toggle(RECTCLIP)]_UseRectClip("UseRectClip",int) = 0
        _ClipRect("ClipRect", Vector)=(-9999,-9999,9999,9999)
    }
    SubShader
    {
        Tags
        {
            "Queue" = "TRANSPARENT"
        }
        LOD 100
        blend SrcAlpha One
        zwrite off
        Pass
        {
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma multi_compile_fog
            #pragma shader_feature _ RECTCLIP
            #include "UnityCG.cginc"
            #include "Assets/Shaders/Include/UIClip.cginc"

            struct appdata
            {
                half4 vertex : POSITION;
                half2 uv : TEXCOORD0;
                half4 color:COLOR;
            };

            struct v2f
            {
                half2 uv : TEXCOORD0;
                UNITY_FOG_COORDS(1)
                half4 vertex : SV_POSITION;
                half4 color:COLOR;
                #ifdef RECTCLIP
                    float4 mypos:TEXCOORD2;
                #endif
            };

            sampler2D _MainTex;

            half4 _Color;
            half4 _MainTex_ST;
            float4 _ClipRect;

            v2f vert(appdata v)
            {
                v2f o;
                o.vertex = UnityObjectToClipPos(v.vertex);
                o.uv = TRANSFORM_TEX(v.uv, _MainTex);
                UNITY_TRANSFER_FOG(o, o.vertex);
                o.color = v.color * _Color;
                #ifdef RECTCLIP
                    o.mypos = v.vertex;
                #endif
                return o;
            }

            half4 frag(v2f i) : SV_Target
            {
                half4 col = tex2D(_MainTex, i.uv) * i.color;
                #ifdef RECTCLIP
                  RectClip(_ClipRect, i.mypos, col.a);
                #endif
                UNITY_APPLY_FOG(i.fogCoord, col);
                return col;
            }
            ENDCG
        }
    }
}