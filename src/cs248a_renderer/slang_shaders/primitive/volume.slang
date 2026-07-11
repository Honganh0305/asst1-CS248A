implementing "../primitive.slang";
import math;
import texture;

// The size of each marching step.
static float STEP_SIZE = 0.005;
// The density threshold to consider a hit.
static float DENSITY_THRESHOLD = 0.25;
// The delta used for finite difference normal estimation.
static float FINITE_DIFF_DELTA = 0.001;

public struct Volume
{
    public BoundingBox bound;
    public SharedTexture3D tex;
    public float4x4 modelMatrix;
    public float4x4 invModelMatrix;

    /**
     * Test ray-volume bounding box intersection.
     * @param ray The ray to test against the volume.
     * @param volumeTexBuf The texture buffer contains all the volumetrically represented models in the scene .
     * @return An Optional containing RayHitResult if the ray hits the volume, otherwise an empty Optional.
     */
    public Optional<RayHitResult> hit(Ray ray, SharedTexture3DBuffer<float4> volumeTexBuf)
    {
        // TODO: Student implementation starts here.
        float3 localOrigin = mul(this.invModelMatrix, float4(ray.origin, 1.0)).xyz;
        float3 localDir = mul(this.invModelMatrix, float4(ray.direction, 0.0)).xyz;

        float3 invDir = 1.0 / localDir;
        float3 t0 = (this.bound.pMin - localOrigin) * invDir;
        float3 t1 = (this.bound.pMax - localOrigin) * invDir;

        float3 tSmall = min(t0, t1);
        float3 tBig = max(t0, t1);

        float tMin = max(max(tSmall.x, tSmall.y), tSmall.z);
        float tMax = min(min(tBig.x, tBig.y), tBig.z);

        if (tMin > tMax || tMax < ray.tRange.x)
            return Optional<RayHitResult>();

        float t = max(tMin, ray.tRange.x);
        float tEnd = min(tMax, ray.tRange.y);

        while (t < tEnd)
        {
            float3 pLocal = localOrigin + t * localDir;
            float3 uvw = this.getUVW(pLocal);

            float density = volumeTexBuf.trilinearSample(this.tex, uvw).w;
            if (density > DENSITY_THRESHOLD)
            {
                float dx = volumeTexBuf.trilinearSample(this.tex, this.getUVW(pLocal + float3(FINITE_DIFF_DELTA, 0, 0))).w
                    - volumeTexBuf.trilinearSample(this.tex, this.getUVW(pLocal - float3(FINITE_DIFF_DELTA, 0, 0))).w;
                float dy = volumeTexBuf.trilinearSample(this.tex, this.getUVW(pLocal + float3(0, FINITE_DIFF_DELTA, 0))).w
                    - volumeTexBuf.trilinearSample(this.tex, this.getUVW(pLocal - float3(0, FINITE_DIFF_DELTA, 0))).w;
                float dz = volumeTexBuf.trilinearSample(this.tex, this.getUVW(pLocal + float3(0, 0, FINITE_DIFF_DELTA))).w
                    - volumeTexBuf.trilinearSample(this.tex, this.getUVW(pLocal - float3(0, 0, FINITE_DIFF_DELTA))).w;

                float3 localNormal = -normalize(float3(dx, dy, dz));
                float3 worldNormal = normalize(mul(localNormal, (float3x3)this.invModelMatrix));

                RayHitResult result;
                result.t = t;
                result.normal = worldNormal;
                return Optional<RayHitResult>(result);
            }
            t += STEP_SIZE;
        }
        // TODO: Student implementation ends here.

        return Optional<RayHitResult>();
    }

    /**
     * Get the uvw coordinates of a point in local space.
     * @param p The point in local space.
     * @return The uvw coordinates in [0, 1].
     */
    public float3 getUVW(float3 p)
    {
        // Compute uvw coordinates in [0, 1].
        float3 minBound = this.bound.pMin;
        float3 maxBound = this.bound.pMax;
        return (p - minBound) / (maxBound - minBound);
    }
};
