# House 293 · Browser lighting revision

## Acceptance

A player at the dining room entrance can aim a distinct pool of light at a piece of furniture on a tall phone, see the surrounding room by weak reflected light and moonlight, and recognise the surface detail and depth of the Linux game. Test the published build in motion and at the reference angle. Use the repaired build at 48c6dc3 as the baseline for this revision. The beam and color instructions here supersede the original web release settings below.

## Reference and observations

- Baseline runtime 29e1ca7bda88 uses Godot 4.7.2 ed1daf0bf, Compatibility, single-threaded WebAssembly and the 24-bit shadow correction. Use the same engine. The test browser is Chromium 147 with ANGLE and WebGL 2.
- Reference poses include the Linux captures of the timber stairs, television and drawer, writing desk, washbasin, entrance, street and roof. Compare these against the web story replay. The Linux TV cabinet has warm midtones and visible wood grain. The browser version shows pale paint with dark outlines and a large region of constant illumination. The web TV capture has mean R/G/B of 81/77/71 compared with 73/66/56 on Linux at the same pose.
- Keep the 1.60 m eye, 61 degree vertical walk lens, original 35.59 mm street framing, and 24 degree focus lens. The portrait camera crops the horizontal field. At 713 × 1393 the visible horizontal angle is 33.6 degrees. At 390 × 844 it is 30.5 degrees. A spot with a 42 degree half angle has a projected diameter 2.99 and 3.31 times those widths respectively.
- The reference phone pose is x −2.37 m, z −1.214 m, yaw 1.45 and pitch −0.238 radians. Continue from a checkpoint with the entrance open and a steady camera. Compare the flashlight with an off frame. In the old build the mean lift in the central 0.12 screen widths is 48/255 and in the 0.55–0.70 width annulus it is 66/255. The surroundings are lit as strongly as the aim point.
- The bake stores square-root irradiance in vertex RGB, visibility in alpha, a separate tint and full-resolution JPEG colors, normals and occlusion/roughness maps. The 26 outdoor radiance images are authored in display space. Retain these data and the existing 47 lossless bundles.
- Godot's [Compatibility light pass](https://github.com/godotengine/godot/blob/4.7.2-stable/drivers/gles3/shaders/scene.glsl) linearizes material ALBEDO and EMISSION before lighting and adds the shadowed spot in display space. Its [conversion functions](https://github.com/godotengine/godot/blob/4.7.2-stable/drivers/gles3/shaders/tonemap_inc.glsl) approximate the sRGB curve near black. Examine the lower range on real WebGL frames. The current web shaders apply extra powers of 0.66 to albedo and 0.776 in the lens, and sharpen the scene after those material changes.

## Implementation

- Use one shadowed SpotLight3D and one consistent world-space beam on the plaster, props, wood, ground and foliage. Retain the 16 m throw and real occlusion by doors and furniture. Keep 24-bit depth for both main and mirror views. Use filtered shadow sampling and check near edges.
- Derive spread from the shorter visible dimension at the ordinary walking lens, with a softly feathered spill near the short edge. Aim for a visibly brighter central region roughly one third of that dimension. Narrow the spread in portrait and restore it on rotation. Keep the beam fixed in the world when using optical zoom.
- Model the falloff of a reflector with a smooth hotspot, a low broad shoulder and diminishing spill. Give the hand a modest offset and aim it at a point a few metres from the face. Check the spot at reading distance and across a room. Base light and shadow response on the actual flashlight transform, including motion. Keep inspection lighting independent.
- Compute weathering and tint on linear albedo. Separate data maps from color maps. Give real surfaces appropriate roughness, highlights, grain, cavity shading and a restrained amount of reflected light near the beam. Preserve the marks on the TV and the moving items' rest-frame material coordinates.
- Tune the lens for dark scenes. Preserve night color, distinguish unlit corners, retain detail near white and avoid dark outlines around objects. Account for the Compatibility framebuffer in the shadow range. The moonlit view should remain usable when the torch is off.
- Keep the geometry, lens, texture sizes, native canvas resolution, 4× MSAA, gameplay, storage keys and tap controls. Use the current single fullscreen pass. Avoid adding another shadow map, secondary light, scene copy or new asset download. Keep the static site within the existing Pages budget.

## Verification

1. Export with the installed Web template. Check logs, runtime revision and compressed package. Exercise actual WebGL shaders in Chromium and inspect the browser console.
2. Capture the phone pose at 713 × 1393. Measure the on/off light lift in the central and peripheral regions. Require a clear center and a substantial reduction in spill beyond 0.55 screen widths. Check a turn, nearby surfaces, distant walls, and rotation at 390 × 844 and 844 × 390. Verify the active spot texture remains 24-bit and the distant stripes stay gone.
3. Inspect the approach, hall, TV cabinet, desk, mirror, upstairs and outside at 1280 × 720. Compare material hue, detail and shadows with the source frames. Check the journal, touch controls, pause and checkpoint. Run the browser story replay through all three endings.
4. Confirm the two master hashes, push the scoped web release and verify the live URL from a new profile. Retain matched comparison captures locally. Distinguish browser viewport tests from physical-device testing.

## Open questions

- The effective beam width varies with surface depth, the emitter offset and angle. Calibrate against actual on/off images and check rotation. The source look is a visual reference. A smaller light footprint necessarily changes the illuminated pixels.
- Measure shadow bias and material response in the WebGL renderer. Use a stock engine and standard WebGL 2 features so phones receive the same scene. Physical phone thermals and screen calibration cannot be inferred from a desktop GPU.

## Lighting results

The WebGL build uses a single warm white torch (#fff9ef) with a 16 m range, energy 9.4 and an aim point 2.4 m from the eye. The outer spread is 33.6° at 713 × 1393 and about 70° in landscape. The reflector concentrates most of the light in a smaller area. Chromium allocated a 1024 × 1024 shadow texture at 24-bit depth on the test GPU.

In the hall at 713 × 1393, the average brightness added by the torch within 0.12 screen widths of the center went from 48.2 to 45.0 on a 0–255 scale. Between 0.55 and 0.70 widths it went from 65.8 to 5.3. This measures the change between lit and unlit images at one camera pose. Exposure varies with the surfaces in view.

Chromium 147 passed the touch, rotation and light checks at 713 × 1393, 390 × 844, 360 × 640, 412 × 915, 915 × 412, 640 × 360 and 844 × 390 using simulated viewports. The 1280 × 720 browser replay passed 175 checks at 83 positions, including all three endings. The original 47 scene bundles are reused.

---

# The Eighth Step · Web release

## Objective

Publish the repaired House 293 first-person game as a static site on GitHub Pages.
The acceptance check is entering gameplay on the public URL, moving and looking around the rendered house and using the flashlight, interactive objects, journal and pause menu. A player should be able to return to a saved position in the same browser.

## Observations

- The upstream build is Godot 4.7.2 ed1daf0bf on Linux x86-64 with Mobile Vulkan. The matching Web export templates include the single-threaded release with a 39,514,754 byte Wasm binary.
- The Godot [web documentation](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html) specifies WebAssembly, WebGL 2 and the Compatibility renderer. Use the single-threaded build so a static server can serve it without special cross-origin isolation headers.
- The installed template supports Engine.init(), copyToFS(), start() and persisted /userfs. Its Wasm heap limit is 2 GiB. Load scene data separately so buffers can be discarded after upload. Avoid transient copies of the entire game package.
- The [GitHub Pages limits](https://docs.github.com/en/pages/getting-started-with-github-pages/github-pages-limits) give a 1 GB published site limit and 100 GB/month soft bandwidth limit. Ordinary Git blobs must be smaller than 100 MiB. The interior stream alone is 116,280,388 bytes.
- The game data directory is approximately 487 MiB. It includes 26 pairs of 1920 × 1152 light and depth maps, a 68,852,196 byte exterior mesh stream and 193 referenced interior bitmaps. The previous desktop build measured about 1.85 GiB graphics memory. Memory and download size are significant on phones.
- Test Chromium reports WebGL 2 via ANGLE on Intel UHD 630 with 32 fragment samplers, 2048 array layers and a 16384 px texture size limit. Validate the actual shader compilers and texture array support at runtime.

## Game and delivery contract

- Stage an independent project with a minimal web export preset, page, scripts, controls, source, scene data, rebuild instructions, licenses and attribution. Keep the original offline project independent. Exclude machine-specific paths, unrelated workspace files, cookies and private saves.
- Serve the game from a repository subdirectory. Use relative paths, a responsive full-viewport canvas, a lightweight cover from gameplay and a single intentional start gesture. Show actual load progress, a retry path and a clear compatibility message.
- Retain the six doors, 26 object targets, opening letter, journal, inventory, checkpoint logic and all three endings. Maintain 0.215 m player radius, two floor levels at 0 and 2.85 m, the 35.59 mm street view and the transition to the 61° walk view. Keep the repaired roof, physical clearance, furniture and rest-space weathering.
- Use the existing moonlit scene and 9.4 energy, 42° beam with 16 m range. Check gamma and depth differences in Compatibility. Retain full texture sampling, source resolution, geometric silhouettes, shadow casting and material detail wherever supported by WebGL. Prefer culling and bounded uploads over reducing quality.
- Preserve the original PNG/JPEG assets and geometry in losslessly compressed chunks. Use a manifest to unpack the same scene in the browser and from a fresh source checkout. Version assets to avoid mixed releases.
- Keep the WebAssembly engine and sound worklets local to the page. No external game server should be necessary to play. Use browser storage for saves. Provide a way back from menus even if Escape releases the mouse. Offer touch motion, aim and actions in the browser shell.
- Keep desktop movement on WASD with mouse or arrows, flashlight on F, use on E, inspection on right click, journal on Tab or J, hints on H and pause on Esc. Test fullscreen and returning from the journal, and verify that the game captures the pointer only in active play.

## Verification

1. Check the release export and inspect WebGL logs and captures. Confirm that the house, materials, moonlight, sky, flashlight and menu text render. Measure the asset size and check each part against its manifest.
2. Exercise keyboard and touch input on a real Chromium build. Check responsive sizing in portrait and landscape. Inspect text wrapping and loading failures.
3. Verify that the game saves and resumes in one browser profile. Use the story replay where practical to confirm progression and the original three choices.
4. Check Git contents, push only the public project and configure GitHub Pages. Test the site through HTTPS. Confirm the actual hosted runtime opens and accepts input. Report the live address, repository, first-load size, and any browser-specific limitations.

## Open questions

- Shader compatibility and browser heap use require measurement. Iterate from real captures and diagnostics. A loaded cover alone does not establish a working release.
- User-gesture and pointer policies vary between desktop and mobile. Ensure touch input and keyboard controls remain available independently of pointer lock.
- The handheld layout needs portrait and landscape checks. Desktop remains the target for the full scene until actual phone memory and performance are measured.
