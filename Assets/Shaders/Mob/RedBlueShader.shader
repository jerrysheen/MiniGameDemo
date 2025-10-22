Shader "Elex/Mob/RedBlueShader"
{
    Properties
    {
        //_MainTex ("Texture", 2D) = "white" {}
        _RedColor ("阵营1颜色", Color) = (1,0,0,0.5)
        _OutLineRedColor ("阵营1描边颜色", Color) = (1,0,0,0.5)
        _BlueColor ("阵营2颜色", Color) = (0,0,1,0.5)
        _OutLineBlueColor ("阵营2描边颜色", Color) = (1,0,0,0.5)
        _XScale("横向拉伸比例", Float) = 1
        _YScale("纵向拉伸比例", Float) = 1
        _Alpha ("透明度", Range(0,2)) = 1
        _Split ("阵营1占比", Range(0,1)) = 0.5
        _Delta ("倾斜比例", Range(-1,1)) = 0
        _Step("步长", Range(0,1)) = 0.3
        
    }
    SubShader
    {
        Tags { "RenderType"="Transparent" "Queue"="Transparent" }
        LOD 100
        Cull off
        ZWrite off
        //ztest off
        blend SrcAlpha OneMinusSrcAlpha

        Pass
        {
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag

            #include "UnityCG.cginc"

            struct appdata
            {
                float4 vertex : POSITION;
                float2 uv : TEXCOORD0;
            };

            struct v2f
            {
                float2 uv : TEXCOORD0;
                float4 vertex : SV_POSITION;
            };

            //sampler2D _MainTex;
            //float4 _MainTex_ST;
            float4 _RedColor;
            float4 _BlueColor;
            float4 _OutLineRedColor;
            float4 _OutLineBlueColor;
            float _XScale;
            float _YScale;
            float _Alpha;
            float _Split;
            float _Delta;
            float _Step;

            v2f vert (appdata v)
            {
                v2f o;
                o.vertex = UnityObjectToClipPos(v.vertex);
                o.uv = v.uv;//TRANSFORM_TEX(v.uv, _MainTex);
                return o;
            }

            fixed4 frag (v2f i) : SV_Target
            {
                fixed4 col;
                float xStep = 1 / _XScale * _Step;
                float yStep = 1 / _YScale * _Step;
                float splitPoint = 1 - i.uv.y - _Split + (i.uv.x - 0.5) * _Delta;
                if (splitPoint < 0)
                {
                    if(i.uv.x - xStep < 0 || i.uv.x + xStep > 1 || i.uv.y - yStep < 0 || i.uv.y + yStep > 1 || splitPoint + yStep > 0)
                    {
                        col = _OutLineRedColor;
                    }
                    else
                    {
                        col = _RedColor;
                    }
                }
                else
                {
                    if(i.uv.x - xStep < 0 || i.uv.x + xStep > 1  || i.uv.y - yStep < 0 || i.uv.y + yStep > 1 || splitPoint - yStep < 0)
                    {
                        col = _OutLineBlueColor;
                    }
                    else
                    {
                        col = _BlueColor;
                    }
                }
                col.a =  col.a * _Alpha;
                return col;
            }
            ENDCG
        }
    }
    FallBack "Diffuse"
}
