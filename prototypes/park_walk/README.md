# Park walk: open-world prototypes

Two ways to make a location feel like a place you move through, both built from the park's existing layers and Samantha's people. They're on the playtest menu.

- **Walk In** (`walk_in.tscn`, 2D): click the footprints to walk to the lake shore or up the hill. Near layers grow faster than far ones, and layers you walk past fade away. "Walk back" or Esc walks out.
- **Diorama** (`diorama.tscn`, 2.5D): the park is a cardboard diorama box ("Case 1 · The Park") on the detective's desk.
  - The layers and people are cut-out paper cards: a white paper border, a paper edge, and a soft shadow on the cards behind (`paper_card.gdshader`).
  - The box has a raked floor, so every card stands on it. People get a contact shadow and a slight paper wobble, more while they talk.
  - It opens on the desk. The cards pop up back to front like a pop-up book, then the camera leans in. Click to skip.
  - Controls: W/S walk in and out, A/D step sideways, drag or Q/E to look around, Space goes back to the start, Tab goes back to the desk.
  - The footprints work here too.

Both start out looking exactly like the game's park. Click people to hear them. Alex is far away on the hill.

`park_walk_data.gd` holds each layer's depth, the people and the spots; both prototypes read it. Check the maths with `-- --self-check` on either scene.

Known limits:
- Far layers get blurry when you walk close: the hills are drawn at 2048 px and shown up to 2.7 times bigger. The real game needs bigger art for far layers.
- Stepping sideways or turning shows the box walls: that's on purpose. Movement is still clamped.
- The paper border is drawn by the shader around each card's outline, so very thin parts of a drawing (leash lines) get a chunky border.
