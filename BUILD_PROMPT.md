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
