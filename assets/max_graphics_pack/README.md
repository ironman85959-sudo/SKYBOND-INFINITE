# SKYBOND INFINITE MAX Graphics Pack

Optional scenery is activated by selecting **MAX** in the in-game Graphics menu.

## Included in source
- Additional high-detail procedural mountain ridge meshes on both river banks.
- 720 instanced forest trees.
- Animated, layered cloud puffs with a soft density/noise shader for a volumetric appearance.
- Optional HDRI panorama loading hook. The game checks for the EXR file below and uses the procedural sky as a fallback when it is absent.

## Add the HDRI EXR
The selected sky is **Rocky Ridge (Pure Sky)** from Poly Haven, a CC0 asset:
https://polyhaven.com/a/rocky_ridge_puresky

Download the **4K EXR** version and place it in this folder with this exact filename:

`rocky_ridge_puresky_2k.exr`

Then it will be loaded automatically by the MAX preset. (The filename is retained for the current loader path; the 4K file can use the same name.) The Poly Haven asset page lists the 4K EXR at approximately 73.88 MB. This binary HDRI is not committed in this source update, so the procedural sky remains the fallback until the file is added.

## Renderer note
The project uses Godot GL Compatibility for Android. Native volumetric fog is not supported by that renderer, so this pack uses layered transparent cloud geometry with animated density shading instead. It is a volumetric-style cloud treatment, not true ray-marched volumetrics.

## Validation
Source integration is committed. Android export and on-device visual/performance tests are still pending.
