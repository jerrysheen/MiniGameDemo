// Unity built-in shader source. Copyright (c) 2016 Unity Technologies. MIT license (see license.txt)

Shader "Elex/Effect/DefaultStencil"
{
    Properties
    {
        _Ref("refvalue",int)=3
        [Enum(Disable,0,Equal,3,Always,8)]_Com("Compare",int)=0
        [Enum(Keep,0,Replace,2)]_stencilOperation("stencilOperation",int)=2
        //[Enum(Disable,0, Always, 8, LessEqual, 4)]_ZTest("ZTest",int)=4
        
        [PerRendererData] _MainTex ("Sprite Texture", 2D) = "white" {}
        _Color ("Tint", Color) = (1,1,1,1)
    }

    SubShader
    {
        Tags
        {
            "Queue"="Transparent"
            "IgnoreProjector"="True"
            "RenderType"="Transparent"
            "PreviewType"="Plane"
            "CanUseSpriteAtlas"="True"
        }

        Cull Off
        Lighting Off
        ZWrite Off
        ZTest Off

        Pass
        {
            Stencil
            {
                Ref [_Ref]
                Comp [_Com]
                Pass [_stencilOperation]
            }
            colormask 0
        }
    }
}
