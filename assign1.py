import pathlib

import numpy as np
from matplotlib import pyplot as plt
import slangpy as spy

from cs248a_renderer import setup_device, RendererModules

# Device and module setup

# The path to the playground shaders source code for this notebook
assignment1_shader_path = (
    pathlib.Path(__file__).parent / "notebooks" / "assignment1-part1" / "shaders"
)
# Setup SlangPy device
device = setup_device([assignment1_shader_path])

# load slang module
renderer_modules = RendererModules(device)
assignment1_module = spy.Module.load_from_file(
    device=device,
    path="assignment1.slang",
    link=[
        renderer_modules.math_module,
        renderer_modules.model_module,
        renderer_modules.primitive_module,
    ],
)

# Create an image buffer to store the output of your program.
OUTPUT_IMG_SIZE = (512, 512)
# output_image is a buffer of OUTPUT_IMG_SIZE[0] x OUTPUT_IMG_SIZE[1] pixels in RGBA format. It is stored in GPU memory.
# Your program is going write to this image buffer.
output_image = device.create_texture(
    type=spy.TextureType.texture_2d,
    format=spy.Format.rgba32_float,
    usage=spy.TextureUsage.unordered_access,
    width=OUTPUT_IMG_SIZE[0],
    height=OUTPUT_IMG_SIZE[1],
)
# `fillRed` is a function defined inside the `assignment1.slang` module
# This function is called compute shader. It runs on the GPU and will be executed OUTPUT_IMG_SIZE[0] x OUTPUT_IMG_SIZE[1] times.
# You can think of this as many threads running the function in parallel and every thread gets a unique value of tid.
# tid is a uint2 vector that represents the 2D coordinate of the pixel this thread is responsible for writing to.
# Read function `fillRed` in `notebooks/assignment1-part1/shaders/assignment1.slang`
assignment1_module.fillRed(
    tid=spy.grid(shape=OUTPUT_IMG_SIZE),
    _result=output_image,
)
plt.imshow(np.flipud(output_image.to_numpy()))
plt.axis("off")
plt.show()
