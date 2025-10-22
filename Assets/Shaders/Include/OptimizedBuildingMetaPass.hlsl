#ifndef OPTIMIZED_BUILDING_METAPASS_INCLUDED
#define OPTIMIZED_BUILDING_METAPASS_INCLUDED  

#define MetaInput UnityMetaInput

struct Attributes
{
    float4 positionOS : POSITION;
    float3 normalOS : NORMAL;
    half4 color : COLOR;
    float2 texcoord : TEXCOORD0;
    float2 texcoord1 : TEXCOORD1;
    float2 texcoord2 : TEXCOORD2;
    UNITY_VERTEX_INPUT_INSTANCE_ID
};

struct Varyings
{
    float4 positionCS : SV_POSITION;
    float4 uv : TEXCOORD0;
    #ifdef EDITOR_VISUALIZATION
        float2 VizUV        : TEXCOORD1;
        float4 LightCoord   : TEXCOORD2;
    #endif
    #ifdef _EMISSION_VERTEX
	    half3 vertexColor             : TEXCOORD3;
    #endif
};

Varyings UniversalVertexMeta(Attributes input)
{
    Varyings output = (Varyings) 0;
    output.positionCS = UnityMetaVertexPosition(input.positionOS.xyz, input.texcoord1, input.texcoord2);
    output.uv.xy = TRANSFORM_TEX(input.texcoord, _BaseMap);
    #ifdef _EMISSION_VERTEX
		output.vertexColor.rgb=input.color.rgb;
	#elif _EMISSION_UV0
		output.uv.zw=output.uv.xy;
	#elif _EMISSION_UV1
		output.uv.zw=TRANSFORM_TEX(input.texcoord1,_BaseMap);
	#elif _EMISSION_UV2
		output.uv.zw=TRANSFORM_TEX(input.texcoord2,_BaseMap);
	#endif
    #ifdef EDITOR_VISUALIZATION
        UnityEditorVizData(input.positionOS.xyz, input.texcoord, input.texcoord1, input.texcoord2, output.VizUV, output.LightCoord);
    #endif
    return output;
}

half4 FKUniversalFragmentMeta(Varyings fragIn, half3 albedo, half3 emissionColor)
{
	MetaInput metaInput;
    metaInput.Albedo = albedo;
    metaInput.Emission = emissionColor;
    #ifdef EDITOR_VISUALIZATION
        metaInput.VizUV = fragIn.VizUV;
        metaInput.LightCoord = fragIn.LightCoord;
    #endif
    return UnityMetaFragment(metaInput);
}

half4 UniversalFragmentMetaLit(Varyings input) : SV_Target
{
    float2 uv = input.uv.xy;
    half4 masks = SAMPLE_TEXTURE2D(_MaskTex, sampler_MaskTex, uv);
    half alpha = masks.a * _BaseColor.a;
    #ifdef _ALPHATEST_ON
		clip(alpha-_Cutoff);
	#endif
    half4 baseColor = SAMPLE_TEXTURE2D(_BaseMap, sampler_BaseMap, uv);
    half3 albedo = baseColor.rgb * _BaseColor.rgb;
    #ifdef _METAL
        #if defined(_TRANSPARENT) || defined(_ALPHATEST_ON)
	        half metallic=_Metallic;
        #else
	        half metallic=masks.a;
            #ifdef _ADJUSTMENT
                metallic*=_MetallicScale;
            #endif
        #endif
    #endif
    half smoothness = masks.b;
    #ifdef _ADJUSTMENT
        smoothness*=_SmoothnessScale;
    #endif
    half perceptualRoughness = 1 - smoothness;
    perceptualRoughness = clamp(perceptualRoughness, 0.12, 1);
    half roughness = perceptualRoughness * perceptualRoughness;
	#ifdef _METAL
        half3 diffColor = albedo;
		diffColor*=1-metallic;
		half3 specColor=lerp(kDieletricSpec.rgb,albedo,metallic);
        albedo = diffColor + specColor * roughness * 0.5;
	#endif
    half3 emissionColor = 0;
    #ifndef _EMISSION_NONE
        #ifdef _EMISSION_VERTEX
	        emissionColor=input.vertexColor.rgb*_EmissionColor.rgb;
        #else
            emissionColor = SAMPLE_TEXTURE2D(_EmissionMap, sampler_EmissionMap, input.uv.zw).rgb * _EmissionColor.rgb;
        #endif 
    #endif
    return FKUniversalFragmentMeta(input, albedo, emissionColor);
}

#endif














































