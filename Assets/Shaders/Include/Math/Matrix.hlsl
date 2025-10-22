#ifndef MATRIX_ARITHMETIC
	#define MATRIX_ARITHMETIC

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