Order bubble = a little scroll note in the same style as the inventory bar (rolled edge, dashed slots, pink
scribbles, curled corner) with a macaw feather tucked in where the inventory has its crab.
  speech_bubble_scroll_1slot / _2slot / _3slot   ready-made, one dashed slot per fruit in the order
  slot n is at x = 9 + n*20, y = 6 (17x17). Put digit_<n>_3x5 at slot+(2,2) and order_icon_* at slot+(5,5).
  speech_bubble_scroll_9slice  plain body (no feather) for a NinePatchRect: margins L8 R8 T6 B13 (bottom has the tail)
  speech_bubble_scroll_slot_17x17 + speech_bubble_feather_overlay if you build it in pieces
  speech_bubble_example(_3).png   what a filled order looks like
Tail tip is near the bottom-left (x~15): place the bubble so the tip points at the parrot's head.
