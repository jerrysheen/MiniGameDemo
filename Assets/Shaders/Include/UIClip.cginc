#ifndef UICLIP
    #define UICLIP

    // uniform float4 _MyClip;
    //
    // float RectClip(float3 pos, inout  float a)
    // {
    //     a*= step(_MyClip.x,pos.x);
    //     a*= step(pos.x,_MyClip.z);
    //     a*= step(pos.y,_MyClip.w);
    //     a*= step(_MyClip.y,pos.y);
    //     return a;
    // }

    float RectClip(float4 clip, float3 pos, inout  float a)
    {
        a*= step(clip.x,pos.x);
        a*= step(pos.x,clip.z);
        a*= step(pos.y,clip.w);
        a*= step(clip.y,pos.y);
        return a;
    }


#endif