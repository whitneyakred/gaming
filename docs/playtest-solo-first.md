# Solo-first playtest menu

Play now opens a mode picker with a large, green **Play Solo** button and a
smaller **Multiplayer alpha 0.0.1** button below it. Solo uses the existing offline
voyage startup. Opening the picker does not browse the harbor or start networking.

Multiplayer opens the existing Browse crews / Host a voyage menu, with an explicit
alpha subtitle. Hosting, joining, passwords and save selection are unchanged.
Back/Escape returns from multiplayer to the mode picker, then to the title.
Connection failures still return to the multiplayer view with their status.
Controls retain the shared button animation, sounds, keyboard focus and theme.

The website replaces its three badge-like rectangles with plain text:
“Play solo in offline mode or together in multiplayer (alpha).” The Pause ocean
control is removed, including its JavaScript handler. OS/browser Reduced Motion,
offscreen suspension and hidden-tab suspension remain supported.

Validation: 70 menu-flow checks including the actual Play Solo button, offline
startup, multiplayer navigation and Back behavior; rendered menus inspected.
Website checked at 1280×900 and 390×844 with no horizontal overflow or JavaScript
errors; both Reduced Motion settings work without a manual pause control.
