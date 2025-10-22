#ifndef ZOMBIE_LIGHTING_INCLUDED
#define ZOMBIE_LIGHTING_INCLUDED             


float luminance(float3 color)
{
    return  0.2125 * color.r + 0.7154 * color.g + 0.0721 * color.b; 
}

half GetLightingRamp(half3 ndotl)
{
    // return ndotl;
    // if (ndotl > 0.8)
    // return 0.8;
    // else
    if (luminance(ndotl) > 0.5f)
        return 0.8;
    if (luminance(ndotl) > 0)
        return 0.6;
    return 0.4;
    
    // return ndotl;
}

half GetLightingRamp(half ndotl)
{
    // return ndotl;
    // if (ndotl > 0.8)
        // return 0.8;
    // else
    if (ndotl > 0.5)
        return 0.8;
    if (ndotl > 0)
        return 0.6;
    return 0.4;
    
    // return ndotl;
}

half GetLightingRampHero(half ndotl)
{
    // return 0.0;
    return ndotl;
    // if (ndotl > 0.6)
    //     return 0.8;
    // if (ndotl > -0.2)
    //     return 0.4;
    // return 0.2;
    
    // if (ndotl < -0.5)
    //     return -0.5;
    // if (ndotl < 0)
    //     return -0.3;
    // if (ndotl < 0.5)
    //     return 0.3;
    // return 0.5;
    // return ndotl;
}

float3x3 RotationMatrix(float xAngle, float yAngle, float zAngle)
{
    float4x4 rx = float4x4(1, 0, 0, 0,
                           0, cos(xAngle), -sin(xAngle), 0,
                           0, sin(xAngle), cos(xAngle), 0,
                           0, 0, 0, 1);

    float4x4 ry = float4x4(cos(yAngle), 0, sin(yAngle), 0,
                           0, 1, 0, 0,
                           -sin(yAngle), 0, cos(yAngle), 0,
                           0, 0, 0, 1);

    float4x4 rz = float4x4(cos(zAngle), -sin(zAngle), 0, 0,
                           sin(zAngle), cos(zAngle), 0, 0,
                           0, 0, 1, 0,
                           0, 0, 0, 1);

    return mul(mul(rz, ry), rx);
}


#endif














































