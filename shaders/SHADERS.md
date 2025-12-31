# CleaningGuy Shader Documentation

## PS1 Shader (ps1.gdshader)

The main shader for achieving the PlayStation 1 aesthetic.

### Parameters

| Parameter | Type | Default | Description |
|-----------|------|---------|-------------|
| `albedo_texture` | Sampler2D | - | Main texture, uses nearest filtering |
| `albedo_color` | Color | White | Tint color multiplied with texture |
| `vertex_snap_strength` | Float (0-1) | 0.5 | Vertex jitter intensity. Higher = more wobble |
| `color_depth` | Float (1-32) | 16 | Color banding levels. Lower = more banding |
| `affine_strength` | Float (0-1) | 1.0 | Texture warping. 1.0 = full PS1 style |

### Usage
```gdscript
var material = preload("res://shaders/ps1_material.tres").duplicate()
material.set_shader_parameter("vertex_snap_strength", 0.3)
mesh_instance.material_override = material
```

---

## Stain Shader (stain.gdshader)

Overlay shader for displaying stains on cleanable surfaces.

### Parameters

| Parameter | Type | Default | Description |
|-----------|------|---------|-------------|
| `stain_texture` | Sampler2D | - | Stain pattern texture |
| `stain_color` | Color | Brown | Color tint for the stain |
| `intensity` | Float (0-1) | 1.0 | Opacity/visibility of stain |
| `uv_offset` | Vector2 | (0,0) | UV offset for variety |
| `uv_scale` | Vector2 | (1,1) | UV scale for size control |

### Usage
Controlled by `stain.gd` - intensity decreases as player cleans.

---

## Fog Shader (fog.gdshader)

Distance and height-based fog for atmosphere.

### Parameters

| Parameter | Type | Default | Description |
|-----------|------|---------|-------------|
| `fog_color` | Color | Gray-blue | Color of the fog |
| `fog_start` | Float (0-50) | 5.0 | Distance where fog begins |
| `fog_end` | Float (1-100) | 30.0 | Distance where fog is full |
| `fog_density` | Float (0-1) | 0.5 | Maximum fog opacity |
| `height_fog_enabled` | Bool | true | Enable vertical fog |
| `height_fog_start` | Float | 0.0 | Y position where height fog begins |
| `height_fog_density` | Float (0-1) | 0.3 | Height fog intensity |

---

## CRT Post-Process (crt_post.gdshader)

Optional screen-space effect for CRT monitor look.

### Parameters

| Parameter | Type | Default | Description |
|-----------|------|---------|-------------|
| `scanline_intensity` | Float (0-1) | 0.3 | Visibility of scanlines |
| `scanline_count` | Float (100-800) | 240 | Number of scanlines |
| `vignette_intensity` | Float (0-1) | 0.2 | Edge darkening |
| `color_bleed` | Float (0-0.01) | 0.002 | Chromatic aberration |

### Usage
Apply to a ColorRect covering the screen via CanvasLayer.
