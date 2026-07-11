import math;
import texture;
import material;
import model;
import primitive;

public struct RendererUniform
{
    // Camera parameters.
    public Camera camera;
    // Ambient color, used when no ray hits a primitive
    public float4 ambientColor;
    // Ray samples per pixel
    public uint sqrtSpp;
    // Primitives.
    public StructuredBuffer<Triangle> triangleBuf;
    public uint triangleCount;
    public SharedTexture3DBuffer<float4> volumeTexBuf;
    public StructuredBuffer<Volume> volumeBuf;
    public uint volumeCount;
    public SDFBuffer sdfBuf;
    // Acceleration structure.
    public bool useBVH;
    public BVH<Triangle> bvh;

    public bool renderDepth;
    public bool renderNormal;
}

static uint MAX_STEPS = 100;
static float EPSILON = 1e-6;

/**
 * Sample the scene at the given uv coordinate.
 * @param uv The normalized uv coordinate from (0, 0) in the bottom-left to (1, 1) in the top-right.
 * @param uniforms The renderer uniform containing camera, sampling, and scene information.
 * @return The color of the ray sample at the given uv coordinate.
 */
public float4 sample(float2 uv, RendererUniform uniforms)
{
    // We generate a camera ray for the given uv coordinate.
    // You need to implement the `generateRay` function in `Camera` struct in `src/cs248a_renderer/slang_shaders/model/camera.slang`
    Ray ray = uniforms.camera.generateRay(uv);
    RayHitResult result;

    // TODO: Student implementation starts here.
    bool hitAnything = false;
    float t = ray.tRange.x;
    // for (uint step = 0; step < MAX_STEPS; step++)
    // {
    //    float3 p = ray.origin + t * ray.direction;
    //   Tuple<float, float3> sdfResult = uniforms.sdfBuf.sample(p);
    //    float dist = sdfResult._0;
    //    if (dist < EPSILON)
    //    {
    //       result.t = t;
    //        result.normal = sdfResult._1;
    //        hitAnything = true;
    //        break;
    //    }
    //    t += dist;
    //    if (t > ray.tRange.y)
    //        break;
  //  }
  //  if (!hitAnything)
  //      return uniforms.ambientColor;
    

    // TODO: Student implementation starts here.
    if (uniforms.useBVH)
    {
        Optional<BVH<Triangle>.HitResult> bvhResult = uniforms.bvh.hit(ray);
        if (bvhResult.hasValue)
        {
            result = bvhResult.value.rayHitResult;
            hitAnything = true;
            ray.tRange.y = result.t;
        }
    }
    else
    {
        for (uint i = 0; i < uniforms.triangleCount; i++)
        {
            Optional<RayHitResult> triResult = uniforms.triangleBuf[i].hit(ray);
            if (triResult.hasValue)
            {
                result = triResult.value;
                hitAnything = true;
                ray.tRange.y = triResult.value.t;
            }
        }
    }

    for (uint i = 0; i < uniforms.volumeCount; i++)
    {
        Optional<RayHitResult> volResult = uniforms.volumeBuf[i].hit(ray, uniforms.volumeTexBuf);
        if (volResult.hasValue)
        {
            bool isCloser = !hitAnything || volResult.value.t < result.t;
            if (isCloser)
            {
                result = volResult.value;
                hitAnything = true;
                ray.tRange.y = result.t;
            }
        }
    }

    // Assignment 1 SDF sphere tracing (ray-sdf-intersection notebook)
    // bool hitAnything = false;
    // float t = ray.tRange.x;
    // for (uint step = 0; step < MAX_STEPS; step++)
    // {
    //     float3 p = ray.origin + t * ray.direction;
    //     Tuple<float, float3> sdfResult = uniforms.sdfBuf.sample(p);
    //     float dist = sdfResult._0;
    //     if (dist < EPSILON)
    //     {
    //         result.t = t;
    //         result.normal = sdfResult._1;
    //         hitAnything = true;
    //         break;
    //     }
    //     t += dist;
    //     if (t > ray.tRange.y)
    //         break;
    // }

    if (!hitAnything)
        return uniforms.ambientColor;
    // TODO: Student implementation ends here.

    if (uniforms.renderDepth)
    {
        // Map depth to [0, 1] range for visualization
        return float4(float3(result.t), 1.0);
    }

    if (uniforms.renderNormal)
    {
        // Map normal from [-1, 1] to [0, 1] range for visualization
        return float4(result.normal * 0.5 + 0.5, 1.0);
    }

    // Once you have the intersection result, use the following code to shade (calculate color) for the ray.
    // The shading function needs the camera ray and the intersection result.
    SimpleMaterial simpleMaterial;
    float3 color = simpleMaterial.shade(ray, result);
    return float4(color, 1.0);
}

/**
 * The entry point of the renderer.
 * @param tid The 2D coordinate of the current thread. Ranges from (0, 0) to (canvasSize.x - 1, canvasSize.y - 1).
 * @param uniforms The renderer uniform containing camera, sampling, and scene information.
 * @return The color of the pixel at the given thread coordinate.
 */
public float4 render(uint2 tid, RendererUniform uniforms)
{
    // TODO: Student implementation starts here.
    uint sqrtSpp = uniforms.sqrtSpp;
    if (sqrtSpp <= 1)
    {
        float2 uv = (float2(tid) + 0.5) / float2(uniforms.camera.canvasSize);
        return sample(uv, uniforms);
    }

    float4 colorSum = float4(0.0);
    float spp = float(sqrtSpp * sqrtSpp);
    for (uint j = 0; j < sqrtSpp; j++)
    {
        for (uint i = 0; i < sqrtSpp; i++)
        {
            float2 uv = (float2(tid) + (float2(float(i), float(j)) + 0.5) / float(sqrtSpp))
                / float2(uniforms.camera.canvasSize);
            colorSum += sample(uv, uniforms);
        }
    }
    return colorSum / spp;
    // TODO: Student implementation ends here.
}
