# Menu soundtrack

`menu_theme.ogg` is the user-supplied `137bpm chill main theme w flute (1).wav`
converted in full to stereo Ogg Vorbis quality 5 (48 kHz, about 308 seconds,
4.84 MiB). The original WAV stays outside the repository. The track loops from
the end back to the beginning, with looping enabled in its Godot import settings.
The menu track has a 20% volume boost. Both voyage recordings remain installed.

Conversion command (FFmpeg executable location depends on the developer):

```text
ffmpeg -i "137bpm chill main theme w flute (1).wav" -map 0:a:0 -vn -map_metadata -1 -af "volume=1.2" -c:a libvorbis -q:a 5 menu_theme.ogg
```

`GameWindow` loads this file, enables looping, and routes it through the Music
bus. It plays on the title screen and its crew/settings panels, stops when solo
or multiplayer gameplay starts, and does not play in the in-game pause menu.
Browser playback starts on a user click/key gesture to satisfy autoplay policy.
Master/Music volume and mute-when-unfocused preferences continue to apply.
Replace the file or loading path when a new menu track is supplied. Gameplay
music uses a separate lifecycle so pause/UI clicks cannot start this song.

## Low-health music

`low_health.ogg` is the full user-supplied `low health.wav`, converted to stereo
Ogg Vorbis quality 5. It loops on the Music bus when the local player has
1–3 health points (one heart or less). It enters with a fast 0.12-second
crossfade and a +3 dB boost for impact. Healing above three points or dying fades
back to voyage music over one second without restarting that playlist. Returning to the menu
clears the warning. Other crew members' health does not affect local music.

## First-island music

`first_island.ogg` is the complete user-supplied `island music.wav`, converted
to stereo Ogg Vorbis quality 5. Each local player claims the first island they
step onto during that voyage. This track loops there, including return visits,
with a one-second crossfade to/from sailing music when entering/leaving land.
Other islands keep the sailing playlist. Low-health music takes priority;
healing on the first island restores its track. Returning to the menu clears
the local first-island choice. No shared networking state is changed.

## Sailing recordings

The supplied 21-34-49 and 21-38-51 recordings were extracted in full as stereo
Vorbis quality 5 into voyage_01.ogg (about 202 seconds, 3.68 MB) and voyage_02.ogg
(about 204 seconds, 3.77 MB). GameWindow plays them in order, repeating during
solo and online voyages. Returning to the title restores the menu-only track.
Music volume and focus settings apply to both playlists.
