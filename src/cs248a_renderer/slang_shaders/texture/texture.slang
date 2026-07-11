implementing "../texture.slang";

public struct SharedTexture3DBuffer<T>
    where T : IFloat
{
    public StructuredBuffer<T> buffer;

    T getBufferValue(SharedTexture3D tex, uint3 voxelCoord)
    {
        uint3 texSize = tex.size;
        uint offset = tex.offset;
        uint index = voxelCoord.z * texSize.y * texSize.x +
                     voxelCoord.y * texSize.x +
                     voxelCoord.x;
        return buffer[offset + index];
    }

    T lerpValue(T a, T b, float t)
    {
        return a + (b - a) * T(t);
    }

    /**
     * Sample the texture at the given uvw coordinates using nearest neighbor interpolation.
     * @param tex The texture to sample.
     * @param uvw The uvw coordinates to sample the texture at.
     * @return The sampled value.
     */
    public T pointSample(SharedTexture3D tex, float3 uvw)
    {
        // TODO: Student implementation starts here.
        uint3 texSize = tex.size;
        float3 voxelCoordF = uvw * float3(texSize);
        uint3 voxelCoord = uint3(floor(voxelCoordF));
        voxelCoord = min(voxelCoord, texSize - uint3(1, 1, 1));
        return getBufferValue(tex, voxelCoord);
        // TODO: Student implementation ends here.
    }

    /**
     * Sample the texture at the given uvw coordinates using trilinear interpolation.
     * @param tex The texture to sample.
     * @param uvw The uvw coordinates to sample the texture at.
     * @return The sampled value.
    **/
    public T trilinearSample(SharedTexture3D tex, float3 uvw)
    {
        // TODO: Student implementation starts here.
        uint3 texSize = tex.size;
        float3 voxelCoordF = uvw * float3(texSize) - float3(0.5,0.5,0.5);
        // Base (lower) integer voxel coordinate for this sample
        float3 floorCoordF = floor(voxelCoordF);
        int3 baseCoord = int3(floorCoordF);

        // Fractional part used as the blend weight along each axis
        float3 frac = voxelCoordF - floorCoordF;

        // Helper to clamp a signed voxel coordinate into valid [0, size-1] range
        int3 maxIndex = int3(texSize) - int3(1, 1, 1);

         // Compute the 8 corner coordinates, each clamped to bounds
    uint3 c000 = uint3(clamp(baseCoord + int3(0, 0, 0), int3(0,0,0), maxIndex));
    uint3 c100 = uint3(clamp(baseCoord + int3(1, 0, 0), int3(0,0,0), maxIndex));
    uint3 c010 = uint3(clamp(baseCoord + int3(0, 1, 0), int3(0,0,0), maxIndex));
    uint3 c110 = uint3(clamp(baseCoord + int3(1, 1, 0), int3(0,0,0), maxIndex));
    uint3 c001 = uint3(clamp(baseCoord + int3(0, 0, 1), int3(0,0,0), maxIndex));
    uint3 c101 = uint3(clamp(baseCoord + int3(1, 0, 1), int3(0,0,0), maxIndex));
    uint3 c011 = uint3(clamp(baseCoord + int3(0, 1, 1), int3(0,0,0), maxIndex));
    uint3 c111 = uint3(clamp(baseCoord + int3(1, 1, 1), int3(0,0,0), maxIndex));

    // Fetch the 8 corner values
    T v000 = getBufferValue(tex, c000);
    T v100 = getBufferValue(tex, c100);
    T v010 = getBufferValue(tex, c010);
    T v110 = getBufferValue(tex, c110);
    T v001 = getBufferValue(tex, c001);
    T v101 = getBufferValue(tex, c101);
    T v011 = getBufferValue(tex, c011);
    T v111 = getBufferValue(tex, c111);

    // Interpolate along x
    T v00 = lerpValue(v000, v100, frac.x);
    T v10 = lerpValue(v010, v110, frac.x);
    T v01 = lerpValue(v001, v101, frac.x);
    T v11 = lerpValue(v011, v111, frac.x);

    // Interpolate along y
    T v0 = lerpValue(v00, v10, frac.y);
    T v1 = lerpValue(v01, v11, frac.y);

    // Interpolate along z
    return lerpValue(v0, v1, frac.z);


        // TODO: Student implementation ends here.
    }
}

public struct SharedTexture3D
{
    public uint3 size;
    public uint offset;
}

