#ifndef OPTIMIZED_LIT_INCLUDED
#define OPTIMIZED_LIT_INCLUDED             
            
float FKGGXTerm(float NdotH,float roughness)
{
	float a2=roughness*roughness;
	float d=(NdotH*a2-NdotH)*NdotH+1;
	d=max(d,0.002);
	return a2/(d*d); 
}

#define C0 half4(-1,-0.0275,-0.572,0.022)
#define C1 half4(1,0.0425,1.04,-0.04)

half FKEnvBRDFApproxNonmetal(half perceptualRoughness,half vdotn)
{
	half2 r=perceptualRoughness*C0.xy+C1.xy;
	return min(r.x*r.x,exp2(-9.28*vdotn))*r.x+r.y;	
}

half3 FKEnvBRDFApprox(half perceptualRoughness,half vdotn,half3 specColor)
{
	half4 r=perceptualRoughness*C0+C1;
	half a004=min(r.x*r.x,exp2(-9.28*vdotn))*r.x+r.y;
	half2 AB=half2(-1.04,1.04)*a004+r.zw;
	return specColor*AB.x+AB.y;
}
			
#endif














































