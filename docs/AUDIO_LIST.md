# Audio list

Every sound lives in `audio/` and is played by name, like art. To replace a
sound, save a new file with exactly the same name (`.ogg`, `.mp3` or `.wav`).
A missing file is skipped, so the game still runs.

- Music and background loops play per location. Set them on the location
  scene in Godot (`music`, `ambience`, `muffle_music` in the Inspector).
- Only one sound effect plays at a time; a new one cuts the old one off.
- Voices: only the pigeon (Jason) is voiced, by Arya. In a `.story` file,
  `~ voice <name>` goes on the line before the line it reads; moving on to the
  next line stops it. Files are `voice_pigeon_*` in `audio/`.
- Gibberish voices: everyone else "talks" while their line types, one whole
  syllable after another from a voice bank (`voice_bank_*`), at their own
  pitch. Set them per character in `resources/characters.json`, e.g.
  `"voice": {"bank": "female_low", "pitch": 1.15}`; add `"drunk": true` for
  slow and wobbly. `"voice": "tick"` = just the soft tick (the Detective, and
  Jason, who's voice acted). No voice set: one is picked from the name.
  Lines ending in "!" are higher and louder. Syllable times are in
  `resources/voice_banks.json` (made from the team's raw recordings).
- Numbered takes: a sound id with no file of its own plays one of
  `<id>_1`, `<id>_2`... at random (each plaza pigeon's accent).
- Volumes and sound on/off are in Options: the gear top left on every screen,
  or Settings on the title screen. Overall volume is halved
  (`MASTER_VOLUME` in `scripts/audio.gd`).

## Music (loops)
**Turned off for now.** The files are still here. To turn one back on, set
`music` on a location scene (and `Audio.play_music("music_title")` in
`scripts/title_screen.gd` for the title).

| Name | Where | Source |
|---|---|---|
| `music_title` | Title screen and letters | "Cozy Puzzle Title", OpenGameArt, CC0 |
| `music_town` | Flower shop, park, pond, plaza | "Cozy Puzzle In-Game 2", OpenGameArt, CC0 |
| `music_bar` | Bar (muffled, as if through a wall) | "Drunken Saloon", OpenGameArt, CC0 |

## Background loops
Each location scene sets `ambience` (day) and, for the places you can visit at night, `ambience_night`.

| Name | Where | Source |
|---|---|---|
| `amb_park` | Park | Freesound community, "bird park ambience" (#74610), via Pixabay (free licence; Arya picked it) |
| `amb_pond` | Pond | BigSoundBank #0691 "Pond in a field", CC0, first 60 s, louder |
| `amb_plaza` | Plaza (crowd) | "Ambiente Plaza 01" by robertomikihiro, Pixabay (#460479), Pixabay Content License |
| `amb_bar` | Bar (crowd chatter) | "Busy bar and restaurant ambience with crowd and background chatter" by jadeallencook, Pixabay (#339222), Pixabay Content License |
| `amb_park_night` | Park at night: crickets with an owl now and then | Freesound community (night-cricket-ambience-22484) + mightuser (sound-of-hooting-owls-in-nighttime-hd-263177), Pixabay |
| `amb_night_crickets` | Bar and pond at night | Freesound community (night-cricket-ambience-22484), Pixabay |
| `amb_plaza_night` | Plaza at night: the pigeon meeting | Freesound community (pigeons-and-squabs-71023), Pixabay |

## Sound effects
| Name | When | Source |
|---|---|---|
| `voice_jason_night` | Jason's once-only line when you first wander somewhere at night (night_roam) | Arya's recording |
| `voice_jason_hint_1` to `_5` | Jason's dog-hunt hints (nudge_dog in case_02.story) | Arya's recordings |
| `voice_jason_01` to `_49` | Jason's Case 2 lines (numbered as in the recording script; 48 = case board 'Lovely snap', 49 = flower shop 'Coo, guv'). 30 is boosted +33% | Arya's recordings |
| `sfx_arya_coo` (_1 to _3) | Arya cooing outside the window and on the street | Team recording (cooing arya.mp3), cut into single coos, not pitched |
| `sfx_kangaroo` (_1 clicks, _2 thumps) | Marwan's kangaroos | Made in Python (synthesised), no licence needed |
| `sfx_paper_unroll` | Map opens (cut to 1.67 s) | BigSoundBank #1251 "Newspaper manipulations", CC0, trimmed |
| `sfx_envelope_open` | Envelope clicked | BigSoundBank #1225 "Torn and creased page", CC0, trimmed |
| `sfx_page_turn` | Notebook opens | BigSoundBank #0362 "Great page that turns", CC0 |
| `sfx_pigeon_coo` | Not used now (each plaza pigeon has its own accent) | BigSoundBank #0841 "Pigeons fighting", CC0, 1.5 s cut |
| `sfx_pigeon_wings` | Arriving at the plaza, catching the pigeon | BigSoundBank #0840 "Flight of a pigeon", CC0 |
| `sfx_duck_quack` | Arriving at the pond, clicking a duck | BigSoundBank #0276 "Ducks", CC0, trimmed |
| `sfx_stamp` | SOLVED stamp in the notebook | BigSoundBank #1410 "Closed book", CC0, trimmed to the thud |
| `sfx_dog_bark` | Alex's dogs (each dog at its own pitch) | BigSoundBank #2954 "Barking dog #2", CC0, trimmed |
| `sfx_cat_meow` | Regina's big cat | BigSoundBank #1889 "Meow Cat #1", CC0, trimmed |
| `sfx_cat_mew` | Regina's small cat | BigSoundBank #0494 "Little meow of a cat #1", CC0 |
| `sfx_text_tick` | Soft tick while dialogue types (not on voiced lines) | Made in code for this game |
| `sfx_camera_shutter` | Taking a photo with the camera | "canon 40D camera shutter" by blukotek (Freesound), Pixabay (#85733), Pixabay Content License |
| `sfx_window_break` | Case 2: the rock through the office window | "Window Smashing Sound" by Alex_Jauk, Pixabay (#197623), Pixabay Content License |
| `sfx_poop_splat` | Case 2: Jason's distant splat after the chase | "Cartoon Wet Splat" by Universfield, Pixabay (#352447), Pixabay Content License |
| `sfx_light_switch` | Bar: clicking a lamp on or off | "Light Switch" by freesound_community, Pixabay (#81967), Pixabay Content License |
| `sfx_snore` | Case 2: the "Zzz…" sleeping card in the office | "Funny Snore" by Universfield, Pixabay (#250959), Pixabay Content License |
| `sfx_morning` | Case 2: morning comes (after the second "Zzz…") | "Rooster Crowing" by DRAGON-STUDIO, Pixabay (#364473), Pixabay Content License |


## Voices (the team's own recordings, Drive "Raw audio")
| Name | What | Source |
|---|---|---|
| `voice_bank_male_deep`, `_male_high`, `_male_medium`, `_male_medium_2`, `_female_low` | Gibberish voice banks (silences cut out) | MaleVoiceDeep/High/Medium/Medium2, FemaleVoiceLow.m4a |
| `pigeon_accent_<name>_<n>` | Plaza pigeons' accents, one accent per pigeon: orlando, rafa, diego, amy, da, simon, mihir, ed_chicken, kit_pigeon, emma_parrot. meg_goose is Daisy's goose (Gerald) | The named clips in Raw audio |
| `pigeon_accent_extra_*`, `_marcus_chicken_1`, `_jessie_chicken_1`, `_pigeon_sounds_1` | Spare accents, not used yet | 1.mp3, 2.mp3, Marcus/Ed/Jessie chicken, PigeonSounds |

CC0 means no credit is required, but it's listed here so the team knows where
each sound came from. Links: https://opengameart.org and https://bigsoundbank.com
