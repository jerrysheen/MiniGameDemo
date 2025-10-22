#ifndef OPTIMIZED_HLSL_INCLUDED
#define OPTIMIZED_HLSL_INCLUDED               

float3 FKSafeNormalize(float3 inVec)
{
	float3 dp3=max(1e-3,dot(inVec,inVec));
	return inVec*rsqrt(dp3);
}          
          
half3 FKUnpackNormal(half2 packedNormal)
{
	half3 normal;
	normal.xy=packedNormal*2-1;
	normal.z=sqrt(1-min(dot(normal.xy,normal.xy),1));
	return normal;
}

half3 FKUnpackNormalScale(half2 packedNormal, half scale)
{
    half3 normal = FKUnpackNormal(packedNormal);
    normal.xy *= scale;
    return normal;
}

#endif














































