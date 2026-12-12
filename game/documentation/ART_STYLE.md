# Art Style Guide — ĆAKI & DEFKO: THE BROKEN DIMENSIONS

Original IP. Premium stylized cartoon: rounded shapes, exaggerated proportions,
chunky bevels, clean silhouettes, vibrant but controlled palettes.

## Technical conventions (all generated 3D assets)

- Units: 1 Blender unit = 1 metre. Built in Blender (bpy 5.3) and exported as glTF binary (.glb), +Y up (exporter default).
- Origin: ground-aligned at the bottom centre of the object (unless noted, e.g. hanging objects).
- Forward: model "front" faces Blender -Y (becomes glTF/Godot +Z).
- Apply all transforms and modifiers before export. Bevel generously (cartoon softness), shade smooth with
  weighted normals / smooth-by-angle so hard edges stay crisp.
- No image textures required; colour comes from material base colour. Materials are Principled BSDF,
  named `M_<descriptive>` (e.g. `M_WoodWarm`). Suffix `_emit` = emissive (set emission colour = base colour),
  `_glass` = translucent, `_metal` = metallic 0.6.
- Godot converts every imported material to toon diffuse + toon specular with rim light, so keep base colours
  saturated but not neon (except `_emit`).
- Triangle budgets: small props 100–1500, medium 1500–5000, large/hero 5000–15000, enemies 1500–6000, bosses 6000–20000.
- Godot collision is authored in-engine, so do not export collision meshes.

## Palettes

| World | Colours |
|---|---|
| Festival Town (hub) | terracotta roof #E2725B, cream wall #F3E3C3, teal #2FA4A9, sunny yellow #F6C945, grass #7BC950, cobble #B9A58F |
| 1 Overgrown Workshop | leaf #5DBB4C / #3E8E41, warm wood #B7793F / #8A5A2B, copper #C87533, petal pink #F27BA9, yellow #FFD35C, water #5EC8E5 |
| 2 Candy Cloud Kingdom | pink #FFB3C8, mint #A8E6CF, lavender #C9B6F2, chocolate #6B3E26, biscuit #E8B96A, cream #FFF4E0, cloud #FFFFFF |
| 3 Upside-Down City | indigo #2E2A5A, neon magenta #FF4FD8, cyan #3EF2FF, lime #C6FF4A, lilac concrete #8C86A8, gold #FFC94A |
| 4 Underwater Carnival | turquoise #2EC4B6, deep blue #1B6CA8, coral #FF7F6B, sand #F2D6A2, carnival red #E63946, bulb yellow #FFE066 |
| 5 Clockless Factory | purple #3B2350 / #5A3A78, energy orange #FF8C1A, brass #C9A227, steel #6E6A7C, soot #2A2230, warning #F2C94C |
| Finale — Heart of Imagination | pearl white #F4F0FF, violet #8E6CFF, rainbow emissive accents |

## Characters (temporary original proxies — no owner assets were supplied)

- **Ćaki**: small (≈1.15 m), agile, big expressive head, orange hoodie, teal shorts, aviator goggles on forehead,
  spiky auburn hair tuft, white sneakers with orange soles.
- **Defko**: big (≈1.55 m), round and strong, friendly wide smile, green overalls over yellow shirt,
  red cap worn backwards, large hands, a satchel for "unusual objects".
