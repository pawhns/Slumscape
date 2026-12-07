# Godot look test (tested on Godot 4.5.1, Forward+)

The locked Slumscape look running in Godot: the prototype street exported to glTF with its baked textures, real-time sun and sodium-light shadows, SSAO, depth fog, and the Print Run post (ink lines from depth and normals, gritty grade, misregistration, paper, grain).

```
cd ../../prototype && npm install && npm run export:glb    # writes assets/street_day.glb and street_night.glb (about 40 MB each)
cd ../reference/godot_look_test
godot --path . -- shots=street_day,lineup_day,street_night,lineup_night,close_day out=/absolute/output/folder
```

Phase 2 of the production plan ports this into the real game: `shaders/print_run_post.gdshader` becomes the post on the player camera, `shaders/skin.gdshader` goes on every skin, face, eye and brow material, and the light and environment values in `scenes/look_test.gd` become the day and night presets.
