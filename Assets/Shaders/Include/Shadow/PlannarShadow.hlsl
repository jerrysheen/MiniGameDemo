#include <UnityInstancing.cginc>
#ifndef PlannarShadow
#define PlannarShadow


#include "Assets/Shaders/Include/Math/AnimationDQ.hlsl"

struct VertexInput
{
    float4 vertex:POSITION;
    float4 normal:NORMAL;
    float2 uv:TEXCOORD0;
    float4 uv1:TEXCOORD3;
    float4 uv2:TEXCOORD4;
    UNITY_VERTEX_INPUT_INSTANCE_ID
};

struct VertexOutput
{
    float4 vertex:SV_POSITION;
    UNITY_VERTEX_INPUT_INSTANCE_ID
    UNITY_VERTEX_OUTPUT_STEREO
};


float3 ShadowProjectPos(float4 vertPos, float4 LightDir)
{
    float3 worldPos= TransformObjectToWorld(vertPos.xyz);
    // shadowPos.y = min(worldPos.y, _HorizontalPlane)+_UpwardShift;
    // shadowPos.xz = worldPos.xz - LightDir.xz * max(0, worldPos.y - _HorizontalPlane) / LightDir.y;
    const float3 _LightDir = LightDir.xyz;
    //float3 _LightDir = normalize(float3(-1, -1, 0));
    float t = max(worldPos.y - 0.1, 0.0) / dot(float3(0, -1, 0), _LightDir.xyz); // dot(float3(0, -1, 0), _LightDir.xyz)是固定值，可以作为参数传入。
    worldPos = worldPos + _LightDir * t;
    return  worldPos;
}

VertexOutput DefaultPlannarVert(VertexInput input)
{
    VertexOutput output = (VertexOutput)0;
    UNITY_SETUP_INSTANCE_ID(input);
    UNITY_TRANSFER_INSTANCE_ID(input, output);
    UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(output);
    
    float4 vert = SkinDQ(input.uv1, input.uv2, input.vertex);
    float3 shadowPos = ShadowProjectPos(vert, _InstanceLightDirection);
    output.vertex = TransformWorldToHClip(shadowPos);
    return output;
}

VertexOutput AnimationPlannarVert(VertexInput input)
{
    VertexOutput output = (VertexOutput)0;
    UNITY_SETUP_INSTANCE_ID(input);
    UNITY_TRANSFER_INSTANCE_ID(input, output);
    UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(output);
    
    float4 vert = SkinDQ(input.uv1, input.uv2, input.vertex);
    output.vertex = TransformWorldToHClip(ShadowProjectPos(vert, _InstanceLightDirection));
    
    return output;
}

float4 PlannarShadowFrag(VertexOutput i) :COLOR
{
    UNITY_SETUP_INSTANCE_ID(i);
    float3 centerPos = UNITY_MATRIX_M._m03_m13_m23;
				
    float4 color = _InstanceShadowColor;
    // color.xyz = _InstanceShadowColor.xyz;
    // float2 deltaVector = i.vertex.xz - centerPos.xz;
    // float dis = deltaVector.x * deltaVector.x + deltaVector.y * deltaVector.y;
				//
    // dis = max(dis * _InstanceShadowDecayRate, 0.01);
    // dis = 1 / dis;
    // color.w = saturate(pow(dis, _InstanceShadowFadeParams.x) * _InstanceShadowFadeParams.y) * _InstanceShadowColor.w;
				
    return color;
}


#endif
