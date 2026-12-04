# Original-character punching animation

Punching uses the existing `assets/player/characters/viking/walk.png` idle frame. No generated replacement character sheet is loaded. The first and recovery frames use precisely the same frame index, offset, scale and foot anchor as normal idle.

During the strike, CrewSprite articulates the original sleeve and hand region around its shoulder, with a small forward shoulder turn. Adjacent original tunic pixels cover the area beneath the moving sleeve at unchanged source scale. The face, hair, legs and body stay in their original frame. Right-facing mirrors the same source side frame used by normal walking. Frame regions, pivots and angles are configured on the Viking appearance resource.

The existing replicated swing timer, held item and direction drive playback. Damage, cooldowns and the 15/20/5 resource-health balance are unchanged. There are no added scene nodes, textures, network fields or idle redraws; the extra drawing commands only run during the short punch.

Run `tests/punch_visual.gd` with a rendered Godot executable to compare start, recovery and idle images pixel-for-pixel in all four directions and confirm that the strike changes the pose. `tests/tool_facing.gd` also checks directional playback and clean return to normal walking.