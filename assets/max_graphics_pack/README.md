# SKYBOND INFINITE MAX Graphics Pack

The MAX preset adds optional high-detail scenery. Its procedural source assets are part of the project, while the large HDRI file downloads only when MAX is selected for the first time.

## Included
- Procedural high-detail mountain ridges on both river banks.
- 720 instanced forest trees.
- Animated layered cloud clusters with five-octave noise density shading and soft cloud edges.
- Procedural terrain strata shading.
- 4K EXR environment panorama, cached locally after download and used for sky background and ambient lighting.

## HDRI source and license
**Rocky Ridge (Pure Sky)** by Greg Zaal and Jarod Guest, from Poly Haven. CC0 license.
Asset page: https://polyhaven.com/a/rocky_ridge_puresky

The game requests the 4K EXR from Poly Haven when the player selects MAX for the first time. Approximate download size: 73.88 MB. The file is cached at:

`user://max_graphics/rocky_ridge_puresky_4k.exr`

If the download is unavailable, the game keeps the procedural sky and can retry when MAX is selected again.

## Renderer note
The project uses Godot 4.4 GL Compatibility for Android. Native volumetric fog is not supported by this renderer. The cloud treatment is layered transparent 3D geometry with animated density shading, not ray-marched true volumetrics.

## Device note
The 4K panorama is intended for capable devices. The existing Smooth/Medium/High/Ultra presets keep using the procedural sky and do not request the EXR.

## Validation
Source integration is committed. Android export and on-device visual/performance QA are still pending. Do not treat a generated preview as an in-game screenshot until an actual build has rendered it.
