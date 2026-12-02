# Case 2: Lost Dog!
# How this file works: docs/STORY_FORMAT.md
# Follows the script tab "Case 2: Lost Dog_v01" and the Case 2 storyboard.
# Built scene by scene; missing art shows as labelled placeholders.


# --- Bridge from Case 1: calling it a night ----------------------------------
# Case 1 jumps here after its SOLVED stamp.

=== case2_start
~ log case2_start
~ set case2
~ voice voice_jason_01
Pigeon: See, guv? Told ya. Sun's goin' down.
Detective: [i]First case solved, and a pigeon for a partner. What a day.[/i]
~ voice voice_jason_02
Pigeon: Oi, I 'eard that.
Detective: You were meant to.
~ time night
# The player walks home on the map. The park, bar, plaza and pond can be visited,
# empty (night_<place>), and the street (main.gd NIGHT_OPEN); others get a "too late" line.
~ unlock office
~ set go_home
# Jason leaves the flower shop with you (hides him there from now on).
~ set left_shop
~ blink map

# Morning: the letter comes before the town (main.gd travel_to).
=== letter_first
Detective: [i]That letter first.[/i]

=== office_enter
# The ending scene plays once (it unlocks the board); after that, just the office.
~ if board_unlocked -> office_quiet
~ if case2_done -> office_case2_end
~ if go_home -> home_arrive
~ if morning -> office_day
~ if alex_left -> office_night_back
~ if street_mutter -> office_heard_dog

=== office_day

# Came home by the map instead of the street door (night, Case 2).
# Before Alex's scene: it plays anyway, so the night can't get stuck.
=== office_heard_dog
Detective: [i]Wait… was that barking outside?[/i]
~ goto street
-> street_door

# After Alex has gone: bedtime, the same as coming in by the door.
=== office_night_back
~ set go_to_bed

=== home_arrive
~ unset go_home
~ voice voice_jason_03
Pigeon: Home sweet home! You take the bed, guv. I'll kip on the desk.
Detective: There's a perfectly good chair.
~ voice voice_jason_04
Pigeon: Desk's got a better view, innit.
# The Bed hotspot in scenes/locations/office.tscn plays office_bed.
~ set go_to_bed

# --- Wandering at night: empty places, no clues (playtests wanted to explore) -----
# Arriving plays an arrival thought; the first time, Jason says there's nothing to find.
=== night_park
Detective: [i]The park, at night? That's how ghost stories start.[/i]
-> night_roam

=== night_bar
Detective: [i]Closed. Even Felix went home. Probably.[/i]
-> night_roam

=== night_pond
Detective: [i]Undercover ducks don't sleep. I do.[/i]
-> night_roam

=== night_plaza
Detective: [i]Are the pigeons… having some kind of meeting?[/i]
-> night_roam

=== night_roam
~ if night_roam_told -> nudge_none
~ set night_roam_told
~ voice voice_jason_night
Pigeon: Nobody's about at this hour, guv. Case'll keep till mornin'… but 'ave a wander if ya fancy.

# Easter egg (main.gd _pigeon_storm): bother three pigeons at the night meeting.
=== pigeon_storm
Detective: AAAAAAAAAAGH!
Detective: [i]…I'm going to need a new coat.[/i]

=== too_late_flower_shop
Detective: [i]Arya's shut up shop for the night.[/i]

# Any other place without its own line.
=== too_late
Detective: [i]It's too late for that. Home.[/i]


# --- Scene 1: Office, night. Sleeping, then the window breaks -----------------

# The photo box in the office (from Case 2): store photos (the notebook only
# holds 9). The case board on the wall (CDD 2.8: pin photos to cases) comes at
# the end of Case 2 (board_unlocked). Timing may be revisited (Arya, 2026-11-29).
=== office_photo_box
~ board box

=== office_board
~ board

=== office_bed
~ if go_to_bed_end -> bed_last_night
~ if !go_to_bed -> bed_not_now
~ if alex_left -> bed_morning
~ unset go_to_bed
~ set slept
Detective: [i]Bed. Finally.[/i]
~ sfx sfx_snore
~ sleep
# Missing sound: a rock through the window, then night ambience.
~ sfx sfx_window_break
# The cracked glass and shards in office.tscn show from the crash.
~ set window_broken
~ wake
~ impact
~ card office_window_broken | CRASH! | NEXT | pop
~ voice voice_jason_06
Pigeon: Wot was that?!
Detective: [i]My window. My one window.[/i]
-> window_note

# The bed stays, but there's no sleeping during Case 2.
=== bed_not_now
~ if morning -> bed_case
Detective: [i]Now's not a good time.[/i]

=== bed_case
Detective: [i]I have a case to solve![/i]


# --- Scene 2: the note -------------------------------------------------------

=== window_note
~ card note_rock | | NEXT | pop
Detective: [i]Who throws notes through windows at this hour?[/i]
~ voice voice_jason_07
Pigeon: Someone wiv a good arm, guv.
# The Window hotspot in office.tscn shows from here.
~ set window_note
~ set window_broken


# --- Scene 3: the window close-up, Arya flapping outside ----------------------
# Arya runs around outside (scenes/locations/office_window.tscn, art/arya_flapping_0-3).

=== office_window_click
~ if saw_arya -> window_gone
~ goto office_window
~ sfx sfx_arya_coo
Detective: [i]Is that… Arya? Is he cooing?[/i]
~ voice voice_jason_08
Pigeon: Blimey. 'E's doin' it better than me.
# Jason only suggests a photo. When the camera can take photos, the player
# can snap Arya here themselves (see the photo rules: 9 in the notebook).
~ voice voice_jason_09
Pigeon: Oi, guv. If I was you, I'd 'ave a snap o' that, innit.
Detective: [i]I oughta check this out.[/i]
# The player stays at the window, Arya still flapping, until they press
# "Leave" (the tab; step_back_knot in office_window.tscn) or Esc.

=== window_step_back
~ set saw_arya
~ goto office

=== window_gone
Detective: [i]He's gone.[/i]


# --- Scene 4: outside (next) ---------------------------------------------------

=== office_door
# Morning: Alex's letter first (as the map does, main.gd travel_to).
~ if morning -> office_door_morning
~ goto street

=== office_door_morning
~ if !letter_read -> letter_first
~ goto street

=== office_quiet


# --- Scene 4: the street at night --------------------------------------------
# scenes/locations/street.tscn. Arya runs off, Felix peeks from behind houses,
# Tom brushes his teeth in a lit window.
# Dynamic hooks: saw_felix_peek (Felix denies it at the bar), saw_tom (Tom's
# peeping-Tom line at the park), saw_arya (Arya denies it at the shop),
# asked_alex_arya and saw_dog_night (morning lines).

=== street_enter
~ if morning -> street_day
~ if street_seen -> street_again
~ set street_seen
# Arya coos (the team's recording, cut into single coos: sfx_arya_coo_1-3) until he runs off.
~ sfx sfx_arya_coo
~ wait 0.8
~ sfx sfx_arya_coo
~ wait 0.7
# He stops flapping about and runs off the right edge (leave_flag in street.tscn).
~ set arya_leaving
~ wait 1.2
~ set arya_gone
Detective: [i]Arya? …Gone.[/i]
~ voice voice_jason_10
Pigeon: Fast for a florist, ain't 'e?
Detective: [i]Nothing else out here. Might as well head back inside.[/i]
~ set street_mutter
# The office is behind the camera (the street is the view from its window): the bottom tab goes back.
~ blink step_back

=== street_again

# By day: quiet, unless the poop trail leads here.
=== street_day
~ if !trail_at_street -> street_again
~ if street_trail_seen -> street_again
~ set street_trail_seen
Detective: [i]The trail stops by the bins…[/i]

=== trail_street_animal
~ set trail_street_bolt
~ wait 1
~ voice voice_jason_11
Pigeon: Gone again, guv!
~ set trail_street_done
~ set trail_bar
~ set trail_at_bar
~ blink map

# Felix ducks each time he's clicked, then peeks from another house (3 times).
# He threw the note through the window, and won't admit it.
=== felix_peek
~ if felix_peek_2 -> felix_peek_last
~ if felix_peek_1 -> felix_peek_second
~ set saw_felix_peek
~ set felix_peek_1
~ wait 2
~ set felix_peek_1_back

=== felix_peek_second
~ set felix_peek_2
~ wait 2
~ set felix_peek_2_back

=== felix_peek_last
~ set felix_peek_3
~ voice voice_jason_12
Pigeon: Ignore 'im, guv. Just some drunk.

# Tom pulls his blinds down. (A photo opportunity once the camera works.)
=== tom_window
# saw_tom starts the blind sliding down (scripts/lit_window.gd); tom_blinds hides him once it's shut.
~ set saw_tom
~ wait 0.7
~ set tom_blinds
Detective: [i]I wonder who that was.[/i]
~ voice voice_jason_13
Pigeon: Minty fresh, whoever 'e is.


# --- Scene 5: Alex interrupts -------------------------------------------------
# The first click on the office door: a dog runs past, then Alex rushes in.

=== street_door
~ if morning -> street_go_inside_day
~ if alex_left -> street_go_inside
~ sfx sfx_dog_bark
~ set dog_running
# Let the dog cross the screen (~2 s) before any dialogue box covers the bottom.
~ wait 2.2
~ voice voice_jason_14
Pigeon: …DOG!
~ set saw_dog_night
~ set alex_night
Alex: Detective, I lost Pipi!
* Have you seen Arya? -> alex_night_arya
* What happened to your dog? -> alex_night_dog

=== alex_night_arya
~ set asked_alex_arya
Alex: No! My dog is missing!
Detective: Hmm, he was acting weird…
Alex: What do you mean?
Detective: I think he was… cooing?
Alex: Strange things are happening, and now Pipi is missing! Help me find my dog!
* What happened to your dog? -> alex_night_dog

=== alex_night_dog
Alex: I was walking near the bar; suddenly, a lot of pigeons appeared in the sky, and then he ran away!
~ voice voice_jason_15
Pigeon: Oi! Pigeons get blamed for everyfin' round 'ere!
Detective: Nobody said it was you.
~ voice voice_jason_16
Pigeon: …Right. Course not.
Detective: Okay, okay, please send your request in a letter.
Alex: A letter? Now? …Fine. First thing in the morning!
Alex: Thank you, Detective!
~ set alex_left
# The dog has run off screen by now; this stops it running again on a later visit.
~ set dog_gone
Detective: [i]A lost dog, a cooing florist and a rock through my window. Some night.[/i]

=== street_go_inside_day
~ goto office

=== street_go_inside
~ goto office
~ set go_to_bed


# --- Scene 6: back to bed, the next morning ------------------------------------

=== bed_morning
~ unset go_to_bed
Detective: [i]Back to bed.[/i]
~ voice voice_jason_17
Pigeon: Night, guv. Again.
~ sfx sfx_snore
~ sleep
~ time day
~ sfx sfx_morning
~ set morning
# By day the street is quiet: Felix stops peeking and Tom's blinds stay shut.
# shortcut: reuses the night flags that hide them.
~ set felix_peek_1
~ set felix_peek_2
~ set felix_peek_3
~ set tom_blinds
~ card none | The next morning… | NEXT
~ wake
-> morning_office


# --- Scenes 7-9: the morning letter ----------------------------------------------
# Jason has his pipe, a spilled coffee, and has pooped on Alex's letter.
# (Jason is secretly behind it all: his "accident" ruins the only photo of the dog.)

=== morning_office
~ log case2_morning
# Jason, his coffee and the pooped letter are on the floor (office.tscn Letter: art/jason_pipe_coffee),
# there before he says a word. Clicking them plays office_letter.
~ set letter_waiting
~ voice voice_jason_18
Pigeon: Mornin', guv! A letter came for ya, slid right under the door.
~ voice voice_jason_19
Pigeon: This is awkward, guv… sorry, guv.
~ voice voice_jason_20
Pigeon: I 'ad a coffee wiv me pipe an'… probably pooped on it.

=== office_letter
~ shake alex_letter
~ set letter_read
~ if asked_alex_arya -> alex_letter_ps
~ card alex_letter | Dear Detective,\nPipi is missing! We were walking by the bar when a flock of pigeons appeared, and one of them pooped on my dog! He ran off towards the park.\nHere's a photo of Pipi. As you can see, he has short legs. If you find him, please bring him to my house. I'll be waiting there.\n\n— Alex | NEXT | letter unroll hand=alex photo=dog_photo_ruined
-> alex_letter_done

# Alex apologises for brushing off the Arya question (asked_alex_arya, Scene 5).
# Daytime, so nobody admits anything weird happened.
=== alex_letter_ps
~ card alex_letter | Dear Detective,\nPipi is missing! We were walking by the bar when a flock of pigeons appeared, and one of them pooped on my dog! He ran off towards the park.\nHere's a photo of Pipi. As you can see, he has short legs. If you find him, please bring him to my house. I'll be waiting there.\n\n— Alex\nP.S. Sorry I didn't listen about Arya last night. I was so worried about Pipi. | NEXT | letter unroll hand=alex photo=dog_photo_ruined
-> alex_letter_done

=== alex_letter_done
~ case_open case_02
~ clue alex_letter
~ clue dog_photo_ruined
~ note alex | Pipi ran off towards the park after pigeons swarmed near the bar. He has short legs.
Detective: [i]Of course it's the photo.[/i]
~ voice voice_jason_21
Pigeon: Unlucky, innit.
~ if saw_dog_night -> letter_short_legs
-> letter_plan

# They saw the dog run past last night (saw_dog_night, Scene 5).
=== letter_short_legs
Detective: [i]Short legs… like the dog that ran past last night.[/i]
-> letter_plan

=== letter_plan
~ notebook case_02
~ voice voice_jason_22
Pigeon: I'll sort it out for ya, guv. I've got a plan! Come on, let's leg it!
~ set find_dog
# Quiet: on the map, but no badge or red circle (the letter says to bring the dog there).
~ unlock alex_house quiet
~ unlock street


# --- Morning: the town opens up ---------------------------------------------------
# After the letter there are no prompts or nudges towards the park: the player
# can visit Felix, confront Arya, and go to the park when they choose.
# Asking about the dog: only Case 1 characters (Arya, Felix, Regina, Marwan).
# Alex's dog is a dachshund: long body, floppy ears, short legs (art/alex_dog).

# Felix (bar): denies peeking (saw_felix_peek). He threw the note, and is no help on the dog.
# Always the full menu; options already asked are greyed out (dialogue_box.gd).
=== felix_day
~ if saw_felix_peek -> felix_day_both
-> felix_day_dog

=== felix_day_both
Felix: Back again? *hic* Pigeons are still spies, y'know.
* I saw you outside my office last night. -> felix_deny
* Seen a lost dog? -> felix_dog
* Never mind. -> talk_bye

=== felix_day_dog
Felix: Back again? *hic* Pigeons are still spies, y'know.
* Seen a lost dog? -> felix_dog
* Never mind. -> talk_bye

=== felix_deny
~ set asked_felix_peek
Felix: Me? *hic* I was here all ni— I mean, home. Asleep. Like a baby.
# Felix threw the rock note; the player never mentioned the window.
Felix: And I never threw nothin' through no window! *hic*
Detective: [i]…I never said anything about a window.[/i]
Felix: Neither did I.
~ set felix_window_slip
~ note felix | Says he was home asleep last night. He started to say "here all night".

# Unreliable on purpose (red herring).
=== felix_dog
~ set asked_felix_dog
Felix: A dog? *hic* Big fella. Wore a little hat. They all wear hats now.
~ note felix | Says the lost dog was big and wore a hat.

# Arya (flower shop): normal by day, denies being out (saw_arya).
# Case 2 starts at night in the flower shop, right after the pigeon was caught.
=== arya_night
Arya: Off home, Detective. I've had enough pigeons for one day.

=== arya_day
~ if saw_arya -> arya_day_both
-> arya_day_dog

=== arya_day_both
Arya: Morning, Detective! No pigeon trouble today, I hope.
* Were you outside my office last night? -> arya_deny
* Seen a lost dog? -> arya_dog
* Never mind. -> talk_bye

=== arya_day_dog
Arya: Morning, Detective! No pigeon trouble today, I hope.
* Seen a lost dog? -> arya_dog
* Never mind. -> talk_bye

=== arya_deny
~ set asked_arya_night
Arya: No, I've been sleeping back at the shop. What are you talking about?
~ note arya | Says he was asleep at the shop all night.

=== arya_dog
~ set asked_arya_dog
~ set dog_detail_1
Arya: Short little thing? It sniffed my tulips yesterday. Long as a bench, that one. Floppy ears.
~ note arya | Saw a short little dog by the shop yesterday: very long body, floppy ears.

# Regina (park): one detail, grudgingly.
# Always the full menu; options already asked are greyed out (dialogue_box.gd).
=== regina_day
~ meet regina
Regina: What now?
* Seen a lost dog? -> regina_dog
* Never mind. -> talk_bye

=== regina_dog
~ set asked_regina_dog
~ set dog_detail_2
Regina: …A sausage on legs. Ran past my cats. Now leave me alone.
~ note regina | On the lost dog: "a sausage on legs".

# Marwan (park): with his kangaroos, still calls them capybaras.
=== marwan_day
~ meet marwan
~ if tracked_kangaroos -> marwan_day_kangaroos
Marwan: Detective! Back to admire my capybaras?
Detective: [i]Those are kangaroos.[/i]
* Seen a lost dog? -> marwan_dog
* Never mind. -> talk_bye

=== marwan_dog
~ set asked_marwan_dog
Marwan: My capybaras saw it! They didn't like it one bit.

# Jason pooped on the kangaroos (picked in the park).
=== marwan_day_kangaroos
~ if marwan_pooped_seen -> marwan_poor
~ set marwan_pooped_seen
Marwan: Something POOPED on my capybaras, and now they've run off!
Detective: [i]Kangaroos.[/i]
Marwan: Capybaras.
-> marwan_poor

=== marwan_poor
Marwan: My poor capybaras.
* Seen a lost dog? -> marwan_dog
* Never mind. -> talk_bye

=== talk_bye


# --- The park: pick Alex's dog -------------------------------------------------------
# Samantha's park cast (park.tscn, shown from find_dog). Only animals can be picked
# (Kazama, Amy's kid on a leash, counts). The player doesn't know about the poop yet:
# the pick bolts, Jason chases it unprompted, then explains the poop GPS.
# Dynamic hooks: tracked_<id> decides the trail and the ending (Alex's dog = main
# solve, anything else = "That's not my dog, but I'll keep it").

=== park_enter
~ if !find_dog -> park_quiet
~ if dog_hunt -> park_quiet
~ set dog_hunt
~ voice voice_jason_23
Pigeon: You've gotta trust me, guv! I know just 'ow to 'elp!
Detective: [i]Hmmm… which one is it?[/i]

=== park_quiet

# Tom: Southern American. The Detective only learns his name here.
=== tom_talk
# Case 1: just out walking (his lines are about the dog and the window).
~ if !case2 -> tom_case1
~ meet tom
~ if tom_talked -> tom_again
~ set tom_talked
~ if saw_tom -> tom_peeping
Tom: Mornin'! Mighty fine day for a stroll, ain't it?
-> tom_menu

=== tom_peeping
Tom: Well, I'll be! If it ain't the peepin' Tom from last night!
Detective: My name isn't Tom.
Tom: MY name's Tom, partner!
Detective: [i]…So who's the peeping Tom here?[/i]
-> tom_menu

=== tom_again
Tom: Howdy again, partner.
-> tom_menu

=== tom_case1
Tom: Howdy, partner! Mighty fine day for a stroll.

=== tom_menu
Tom: What can I do ya for?
* Seen a dog round here? -> tom_dog
* Never mind. -> talk_bye

=== tom_dog
Tom: Can't say I have, partner. Y'all take care now.

=== pick_none

# They saw the dog run past last night (saw_dog_night).
=== pick_alex_dog_legs
Detective: [i]Hang on… I've seen those legs before.[/i]
-> pick_sure_alex_dog

=== pick_alex_dog
~ sfx sfx_dog_bark
~ bubble AlexDog | Arf!
~ if !dog_hunt -> pick_none
~ if tracked -> pick_none
~ if saw_dog_night -> pick_alex_dog_legs
-> pick_sure_alex_dog

=== pick_sure_alex_dog
~ voice voice_jason_24
Pigeon: You sure you want to grab this one, guv?
* Yes. -> pick_go_alex_dog
* Let me look again. -> pick_none

=== pick_go_alex_dog
~ set tracked
~ set tracked_alex_dog
~ log picked_alex_dog
Detective: [i]Easy now… nice and slow…[/i]
~ set bolt_alex_dog
-> pick_got_away

=== pick_dog_1
~ sfx sfx_dog_bark
~ bubble ParkDog1 | Woof?
~ if !dog_hunt -> pick_none
~ if tracked -> pick_none
-> pick_sure_dog_1

=== pick_sure_dog_1
~ voice voice_jason_24
Pigeon: You sure you want to grab this one, guv?
* Yes. -> pick_go_dog_1
* Let me look again. -> pick_none

=== pick_go_dog_1
~ set tracked
~ set tracked_dog_1
~ log picked_dog_1
Detective: [i]Easy now… nice and slow…[/i]
~ set bolt_dog_1
-> pick_got_away

=== pick_dog_2
~ sfx sfx_dog_bark
~ bubble ParkDog2 | Woof!
~ if !dog_hunt -> pick_none
~ if tracked -> pick_none
-> pick_sure_dog_2

=== pick_sure_dog_2
~ voice voice_jason_24
Pigeon: You sure you want to grab this one, guv?
* Yes. -> pick_go_dog_2
* Let me look again. -> pick_none

=== pick_go_dog_2
~ set tracked
~ set tracked_dog_2
~ log picked_dog_2
Detective: [i]Easy now… nice and slow…[/i]
~ set bolt_dog_2
-> pick_got_away

=== pick_dog_3
~ sfx sfx_dog_bark
~ bubble ParkDog3 | Arf arf!
~ if !dog_hunt -> pick_none
~ if tracked -> pick_none
-> pick_sure_dog_3

=== pick_sure_dog_3
~ voice voice_jason_24
Pigeon: You sure you want to grab this one, guv?
* Yes. -> pick_go_dog_3
* Let me look again. -> pick_none

=== pick_go_dog_3
~ set tracked
~ set tracked_dog_3
~ log picked_dog_3
Detective: [i]Easy now… nice and slow…[/i]
~ set bolt_dog_3
-> pick_got_away

=== pick_dog_4
~ sfx sfx_dog_bark
~ bubble ParkDog4 | Woof?
~ if !dog_hunt -> pick_none
~ if tracked -> pick_none
-> pick_sure_dog_4

=== pick_sure_dog_4
~ voice voice_jason_24
Pigeon: You sure you want to grab this one, guv?
* Yes. -> pick_go_dog_4
* Let me look again. -> pick_none

=== pick_go_dog_4
~ set tracked
~ set tracked_dog_4
~ log picked_dog_4
Detective: [i]Easy now… nice and slow…[/i]
~ set bolt_dog_4
-> pick_got_away

=== pick_dog_5
~ sfx sfx_dog_bark
~ bubble ParkDog5 | Grrr… woof.
~ if !dog_hunt -> pick_none
~ if tracked -> pick_none
-> pick_sure_dog_5

=== pick_sure_dog_5
~ voice voice_jason_24
Pigeon: You sure you want to grab this one, guv?
* Yes. -> pick_go_dog_5
* Let me look again. -> pick_none

=== pick_go_dog_5
~ set tracked
~ set tracked_dog_5
~ log picked_dog_5
Detective: [i]Easy now… nice and slow…[/i]
~ set bolt_dog_5
-> pick_got_away

=== pick_cat_1
~ sfx sfx_cat_meow
~ bubble CatPick1 | Mrrow.
~ if !dog_hunt -> pick_none
~ if tracked -> pick_none
-> pick_sure_cat_1

=== pick_sure_cat_1
~ voice voice_jason_24
Pigeon: You sure you want to grab this one, guv?
* Yes. -> pick_go_cat_1
* Let me look again. -> pick_none

=== pick_go_cat_1
~ set tracked
~ set tracked_cat_1
~ log picked_cat_1
Detective: [i]Easy now… nice and slow…[/i]
~ set bolt_cat_1
-> pick_got_away

=== pick_cat_2
~ sfx sfx_cat_mew
~ bubble CatPick2 | Mew?
~ if !dog_hunt -> pick_none
~ if tracked -> pick_none
-> pick_sure_cat_2

=== pick_sure_cat_2
~ voice voice_jason_24
Pigeon: You sure you want to grab this one, guv?
* Yes. -> pick_go_cat_2
* Let me look again. -> pick_none

=== pick_go_cat_2
~ set tracked
~ set tracked_cat_2
~ log picked_cat_2
Detective: [i]Easy now… nice and slow…[/i]
~ set bolt_cat_2
-> pick_got_away

=== pick_kazama
~ bubble KazamaPick | Wheee!
~ if !dog_hunt -> pick_none
~ if tracked -> pick_none
-> pick_sure_kazama

=== pick_sure_kazama
~ voice voice_jason_24
Pigeon: You sure you want to grab this one, guv?
* Yes. -> pick_go_kazama
* Let me look again. -> pick_none

=== pick_go_kazama
~ set tracked
~ set tracked_kazama
~ log picked_kazama
Detective: [i]Easy now… nice and slow…[/i]
~ set bolt_kazama
-> pick_got_away

=== pick_kangaroos
~ bubble KangarooPick | *thump thump*
~ if !dog_hunt -> pick_none
~ if tracked -> pick_none
-> pick_sure_kangaroos

=== pick_sure_kangaroos
~ voice voice_jason_24
Pigeon: You sure you want to grab this one, guv?
* Yes. -> pick_go_kangaroos
* Let me look again. -> pick_none

=== pick_go_kangaroos
~ set tracked
~ set tracked_kangaroos
~ log picked_kangaroos
Detective: [i]Easy now… nice and slow…[/i]
~ set bolt_kangaroos
-> pick_got_away

# The pick bolts as the Detective creeps up; then Jason goes after it.
=== pick_got_away
~ wait 1
Detective: Hey! Come back!
Detective: [i]…It got away.[/i]
-> poop_chase

=== poop_chase
~ wait 1
~ voice voice_jason_25
Pigeon: Leave it to me, guv!
~ sfx sfx_pigeon_wings
~ wait 1.5
# Missing sound: a distant splat.
~ sfx sfx_poop_splat
~ wait 1
# Our own nod to the cartoon "some time later" cards. A black title card until
# card_five_minutes_later is drawn (then: ~ card card_five_minutes_later | | NEXT).
~ card none | FIVE MINUTES LATER… | NEXT | dark pop
-> poop_gps_intro

=== poop_gps_intro
~ if tracked_alex_dog -> gps_caught_dog
~ if tracked_dog_1 -> gps_caught_dog
~ if tracked_dog_2 -> gps_caught_dog
~ if tracked_dog_3 -> gps_caught_dog
~ if tracked_dog_4 -> gps_caught_dog
~ if tracked_dog_5 -> gps_caught_dog
~ voice voice_jason_26
Pigeon: Caught up wiv it, guv! Well… caught it wiv me poo, anyway.
-> gps_magic

=== gps_caught_dog
~ voice voice_jason_27
Pigeon: Caught up wiv 'im, guv! Well… caught 'im wiv me poo, anyway.
-> gps_magic

=== gps_magic
~ voice voice_jason_28
Pigeon: There's somefin' I 'aven't told ya, guv… me poo is magical!
# Pays off "I've got a plan!" after the letter (a quiet Jason tell: he knew all along).
~ voice voice_jason_29
Pigeon: Told ya I 'ad a plan, guv.
~ voice voice_jason_30
Pigeon: Wotever I poop on, you can track it on yer map!
Detective: You did WHAT?!
Detective: That's absolutely disgusting… but wait, I can track it on the map?
Detective: [i]I can't believe I'm relying on magical poo… but let's see.[/i]
~ tool poop_gps
# The trail (map_screen.gd draws trail_<place> stops): park, then the street.
~ set trail_park
~ set trail_street
~ set trail_at_street
~ voice voice_jason_31
Pigeon: Check yer map, guv!
~ blink map
# Poop for fun from here on: Jason's HUD icon (main.gd poop mode). No tracking.
~ voice voice_jason_32
Pigeon: An' if anyone gets on yer nerves, guv… just give us the nod.
# (No corner Jason in the HUD: removed after playtests.)


# --- Following the poop trail: bar, plaza, then Alex's house -----------------------
# Fixed route (storyboard). The animal at each stop is whatever was picked
# (art_from_tracked), with Jason's poop on it.

=== bar_enter
~ if !trail_at_bar -> bar_quiet
~ if trail_bar_seen -> bar_quiet
~ set trail_bar_seen
Felix: [i]Pigeons are spies, believe me.[/i]
Bartender: Felix, what are you talking about!
~ if asked_felix_dog -> bar_felix_hat

=== bar_felix_hat
Felix: Told ya. Big. Hat.

=== bar_quiet

=== trail_bar_animal
~ set trail_bar_bolt
~ wait 1
~ voice voice_jason_33
Pigeon: Oi! It's legged it again, guv!
~ set trail_bar_done
~ set trail_plaza
~ set trail_at_plaza
~ blink map

=== plaza_trail
~ hold_photo off
~ if plaza_trail_seen -> bar_quiet
~ set plaza_trail_seen
Detective: [i]The trail stops here. Somewhere in this lot…[/i]

# Three catches: each click makes it jump to the next spot (hop), the third catches it.
=== trail_caught
~ if caught -> pick_none
~ if catch_2 -> trail_catch_3
~ if catch_1 -> trail_catch_2
~ set catch_1
~ hop TrailAnimal
~ voice voice_jason_34
Pigeon: Oi! Come 'ere!

=== trail_catch_2
~ set catch_2
~ hop TrailAnimal
~ voice voice_jason_35
Pigeon: Nearly 'ad it, guv!

=== trail_catch_3
~ set caught
~ impact
~ if tracked_alex_dog -> caught_dog
~ if tracked_dog_1 -> caught_dog
~ if tracked_dog_2 -> caught_dog
~ if tracked_dog_3 -> caught_dog
~ if tracked_dog_4 -> caught_dog
~ if tracked_dog_5 -> caught_dog
# Black title card until card_caught_it is drawn.
~ card none | CAUGHT IT! | NEXT | dark pop
-> caught_done

=== caught_dog
# Black title card until card_caught_dog is drawn.
~ card none | CAUGHT THE DOG! | NEXT | dark pop
-> caught_done

=== caught_done
~ voice voice_jason_36
Pigeon: Let's get it back to Alex, guv!
~ set trail_alex_house
~ blink map


# --- Alex's house ------------------------------------------------------------------
# Opens with the letter. Alex is the best witness about their own dog.
# Showing Alex photos (the Show photo button): see show_photo_alex at the end.

=== alex_house_enter
~ if caught -> alex_house_ending

=== alex_home_talk
~ meet alex
~ if caught -> alex_house_ending
~ if tracked -> alex_home_hurry
~ if asked_alex_dog -> alex_home_again
Alex: Have you found him?! Please tell me you've found him!
* What does he look like? -> alex_home_dog
* I'm on it. -> talk_bye

=== alex_home_dog
~ set asked_alex_dog
~ set dog_detail_3
Alex: Pipi's a dachshund! Short little legs, a long sausage body and floppy ears. You can't miss him!
~ note alex | Pipi is a dachshund. Short legs, long body, floppy ears.

=== alex_home_again
Alex: Please, Detective. He's out there somewhere.
* What does he look like? -> alex_home_dog
* I'm on it. -> talk_bye

=== alex_home_hurry
Alex: Please hurry, Detective!
* What does he look like? -> alex_home_dog
* I'm on it. -> talk_bye

# --- Ending (script Scenes 11-13) ----------------------------------------------
# Alex's dog = SOLVED and a feather hat. Kazama or the kangaroos = a wacky hat and
# "SOLVED?" (later: a new case from Amy or Marwan). Anything else = NOT SOLVED.
# Alex keeps whatever you bring. shortcut: "kept" is a notebook note; a real
# animal collection comes later.
=== alex_house_ending
~ if case2_done -> ending_go_home
Alex: Is that…?!
~ if tracked_alex_dog -> ending_right
~ if tracked_kazama -> ending_kazama
~ if tracked_kangaroos -> ending_kangaroos
-> ending_wrong

=== ending_right
~ sfx sfx_dog_bark
Alex: OMG, thank you so much! I have something for your pigeon. A new hat!
~ card hat_feather | | WEAR IT! | pop bar=0.207,0.703,0.578,0.118
~ voice voice_jason_37
Pigeon: Oi oi! Now that's proper, guv.
~ card alex_found_dog | | NEXT | pop
~ set jason_hat
~ set jason_new_hat
~ set case2_solved
~ note alex | Got Pipi back. Gave Jason a feather hat.
~ case_solve case_02
-> ending_go_home

=== ending_kazama
~ set gave_kazama
~ note alex | Kept Kazama. Kazama is not a dog.
Alex: That is not my dog… but I can keep it.
~ card alex_with_kazama | | NEXT | pop
-> ending_wacky

=== ending_kangaroos
~ set gave_kangaroos
~ note alex | Kept Marwan's kangaroos. Not a dog. Not capybaras either.
Alex: That is not my dog… but I can keep it.
~ card alex_with_kangaroos | | NEXT | pop
-> ending_wacky

=== ending_wacky
Alex: Here. My old one. For your… pigeon.
~ card hat_wacky | | WEAR IT! | pop bar=0.207,0.703,0.578,0.118
~ voice voice_jason_38
Pigeon: …I'll wear it, guv. Under protest.
~ set jason_hat_wacky
~ set jason_new_hat
~ set case2_wacky
~ case_solve case_02 | SOLVED?
-> ending_go_home

=== ending_wrong
Alex: That is not my dog… but I can keep it.
~ if tracked_dog_1 -> ending_card_dog_1
~ if tracked_dog_2 -> ending_card_dog_2
~ if tracked_dog_3 -> ending_card_dog_3
~ if tracked_dog_4 -> ending_card_dog_4
~ if tracked_dog_5 -> ending_card_dog_5
~ if tracked_cat_1 -> ending_card_cat_1
~ if tracked_cat_2 -> ending_card_cat_2
-> ending_unsolved

=== ending_card_dog_1
~ card alex_with_dog_1 | | NEXT | pop
-> ending_unsolved

=== ending_card_dog_2
~ card alex_with_dog_2 | | NEXT | pop
-> ending_unsolved

=== ending_card_dog_3
~ card alex_with_dog_3 | | NEXT | pop
-> ending_unsolved

=== ending_card_dog_4
~ card alex_with_dog_4 | | NEXT | pop
-> ending_unsolved

=== ending_card_dog_5
~ card alex_with_dog_5 | | NEXT | pop
-> ending_unsolved

=== ending_card_cat_1
~ card alex_with_cat_1 | | NEXT | pop
-> ending_unsolved

=== ending_card_cat_2
~ card alex_with_cat_2 | | NEXT | pop
-> ending_unsolved

=== ending_unsolved
~ set case2_unsolved
~ note alex | Kept the animal we brought. Not Pipi.
~ case_solve case_02 | NOT SOLVED
-> ending_go_home

=== ending_go_home
~ set case2_done
# Pipi's (or whoever's) chase is over: the poop trail comes off the map.
~ unset trail_park
~ unset trail_street
~ unset trail_bar
~ unset trail_plaza
~ unset trail_alex_house
~ voice voice_jason_39
Pigeon: Case closed, guv. Let's head 'ome.
~ blink map

# After the ending, the office is the only place to go (main.gd travel_to).
=== go_office_first
Detective: [i]Office first. This case needs closing.[/i]

=== office_case2_end
~ if case2_solved -> office_end_solved
~ if case2_wacky -> office_end_wacky
~ voice voice_jason_40
Pigeon: Can't win 'em all, guv.
-> office_end_notebook

=== office_end_solved
~ voice voice_jason_41
Pigeon: Lookin' sharp, ain't I, guv?
-> office_end_notebook

=== office_end_wacky
~ voice voice_jason_42
Pigeon: Don't. Say. A word, guv.
-> office_end_notebook

=== office_end_notebook
# Opening the case page plays its stamp (SOLVED, SOLVED? or NOT SOLVED).
~ notebook case_02
# The case board (drawn on the office wall all along) starts working now (CDD 2.8).
Detective: [i]This is starting to get complicated…[/i]
~ voice voice_jason_43
Pigeon: Oi, guv. Wot's that over there? Why not use that?
Detective: [i]The case board. Right.[/i]
~ set board_unlocked
# It opens by itself (pin photos to the case, or just look); closing it carries on.
~ board
~ voice voice_jason_44
Pigeon: An' after that… bed, innit? *yawn*
-> bed_last_night


# --- The last morning: a pile of letters, then the end -------------------------
# Sleep once more; in the morning a pile of letters waits. The one on top
# depends on how Case 2 ended (Ruby's letters art, art/letters_*.png).

=== bed_last_night
~ unset go_to_bed_end
Detective: [i]Bed. Finally. Again.[/i]
~ sfx sfx_snore
~ sleep
~ sfx sfx_morning
~ card none | The next morning… | NEXT | pop
~ wake
~ set letters_pile
~ voice voice_jason_45
Pigeon: Blimey, guv. You got post. LOTS of post.
-> letters_pile

=== letters_pile
~ card letters_full | | NEXT | pop
~ if case2_solved -> letters_pick_alex
~ if tracked_kazama -> letters_pick_amy
~ if tracked_kangaroos -> letters_pick_marwan
~ if tracked_cat_1 -> letters_pick_regina
~ if tracked_cat_2 -> letters_pick_regina
-> letters_pick_dog_owner

=== letters_pick_alex
~ card letters_alex | | NEXT | pop
# The good ending: a happy note, not "Oh brother".
Detective: [i]A thank-you note. Huh. I could get used to this.[/i]
~ voice voice_jason_46
Pigeon: Don't go gettin' soft on me, guv!
~ card none | TO BE CONTINUED… | NEXT | dark pop
~ end_game

=== letters_pick_amy
~ card letters_amy | | NEXT | pop
-> letters_end

=== letters_pick_marwan
~ card letters_marwan | | NEXT | pop
-> letters_end

=== letters_pick_regina
~ card letters_regina | | NEXT | pop
-> letters_end

=== letters_pick_dog_owner
~ card letters_dog_owner | | NEXT | pop
-> letters_end

=== letters_end
Detective: [i]Oh brother.[/i]
~ voice voice_jason_47
Pigeon: Ha! Busy day, guv!
~ card none | TO BE CONTINUED… | NEXT | dark pop
~ end_game


# --- Nudges -----------------------------------------------------------------
# Reached from `nudge` in case_01.story.

=== nudge_letter
~ if nudged_letter -> nudge_none
~ set nudged_letter
Detective: [i]That letter isn't going to clean itself.[/i]

=== nudge_street_door
~ if nudged_street_door -> nudge_none
~ set nudged_street_door
Detective: [i]Back across to the office.[/i]

=== nudge_inside
~ if nudged_inside -> nudge_none
~ set nudged_inside
Detective: [i]Home. Then bed.[/i]

=== nudge_window
~ if nudged_window -> nudge_none
~ set nudged_window
Detective: [i]That note… the window.[/i]

=== nudge_door
~ if nudged_door -> nudge_none
~ set nudged_door
Detective: [i]Outside. The street.[/i]

=== nudge_home
~ if nudged_home -> nudge_none
~ set nudged_home
Detective: [i]Home. The office. On the map.[/i]

=== nudge_bed
~ if nudged_bed -> nudge_none
~ set nudged_bed
Detective: [i]I can barely keep my eyes open. Where's that bed…[/i]


# --- Austin (the bar, by day) -------------------------------------------------
# Speaker "Bartender" shows as Austin (characters.json).

=== bartender_day
Bartender: What'll it be, Detective?
* Seen any dogs? -> bartender_dogs
* What's good here? -> bartender_good
* Is Felix always like this? -> bartender_felix
* Never mind. -> talk_bye

=== bartender_dogs
Bartender: Only in my soup. Again.
Detective: [i]…In his soup?[/i]
Bartender: Kidding. Still chicken. Probably.

=== bartender_good
Bartender: Still the door.

=== bartender_felix
Bartender: He came in at dawn. Wouldn't say from where.


# --- Showing photos ------------------------------------------------------------
# The Show photo button in a talk menu (once there's a photo). The game plays
# show_photo_<who> (photo_default if there's none), then the menu comes back.
# While it plays: showing_<what> for what the photo shows (felix, arya,
# alex_dog, dog, cat, pigeon, trail, animal...; `photo_as` on the hotspot),
# showing_place_<place> (park, street, office_window...), showing_self (a
# photo of them) and showing_too_many (the 3rd photo or more this talk).

=== photo_default
Detective: [i]They shrug.[/i]

=== show_photo_alex
~ if showing_too_many -> alex_photo_album
~ if showing_alex_dog -> alex_photo_dog
~ if showing_self -> alex_photo_self
~ if showing_arya -> alex_photo_arya
~ if showing_trail -> alex_photo_trail
~ if showing_animal -> alex_photo_wrong
-> photo_default

=== alex_photo_album
Alex: Detective, I'm not a photo album.

=== alex_photo_dog
~ if showing_place_park -> alex_photo_dog_park
~ if showing_place_street -> alex_photo_dog_street
Alex: THAT'S PIPI! Where was this?!

=== alex_photo_dog_park
Alex: THAT'S PIPI! …The park?
~ note alex | Saw my photo: Pipi was at the park.

=== alex_photo_dog_street
Alex: THAT'S PIPI! …Right outside your office?

=== alex_photo_self
Alex: Hey, that's me! …Delete that.

=== alex_photo_arya
~ if !showing_place_office_window -> photo_default
# Counts as asking about Arya: the letter gets its P.S. (alex_letter_ps).
~ set asked_alex_arya
Alex: Arya… flapping at your window? Okay… that IS weird.

=== alex_photo_trail
# Only Pipi gets "is that him?"; another tracked animal is just not him.
~ if !tracked_alex_dog -> alex_photo_wrong
Alex: Is that… him?! Where?!

=== alex_photo_wrong
Alex: No, that's not him.

=== show_photo_arya
~ if showing_too_many -> arya_photo_album
~ if showing_place_office_window -> arya_photo_window
~ if showing_self -> arya_photo_self
-> photo_default

=== arya_photo_album
Arya: Detective, I'm not a photo album.

=== arya_photo_window
~ if !showing_arya -> photo_default
~ set arya_photo_shown
Arya: Pfft. That's AI. Everything's AI these days.

=== arya_photo_self
Arya: Hey, that's me! …Delete that.

=== show_photo_felix
~ if showing_too_many -> felix_photo_album
~ if showing_place_street -> felix_photo_street
~ if showing_self -> felix_photo_self
-> photo_default

=== felix_photo_album
Felix: Detective, I'm not a photo album. *hic*

=== felix_photo_street
~ if !showing_felix -> photo_default
~ set felix_photo_shown
Felix: …That's my evil twin. *hic*
Detective: [i]Same jacket.[/i]
Felix: We share.

=== felix_photo_self
Felix: Hey, that's me! *hic* …Delete that.

=== show_photo_bartender
~ if showing_too_many -> bartender_photo_album
~ if showing_felix -> bartender_photo_felix
~ if showing_self -> bartender_photo_self
-> photo_default

=== bartender_photo_album
Bartender: Detective, I'm not a photo album.

=== bartender_photo_felix
Bartender: Ha! Caught him.

=== bartender_photo_self
Bartender: Hey, that's me! …Delete that.

=== show_photo_marwan
~ if showing_too_many -> marwan_photo_album
~ if showing_kangaroos -> marwan_photo_roos
~ if showing_self -> marwan_photo_self
-> photo_default

=== marwan_photo_album
Marwan: Detective, I'm not a photo album.

=== marwan_photo_roos
Marwan: My capybaras! Majestic, aren't they?
Detective: [i]Kangaroos.[/i]
Marwan: Capybaras.

=== marwan_photo_self
Marwan: Hey, that's me! …Delete that.

=== show_photo_regina
~ if showing_too_many -> regina_photo_album
~ if showing_cat -> regina_photo_cats
~ if showing_self -> regina_photo_self
-> photo_default

=== regina_photo_album
Regina: Detective, I'm not a photo album.

=== regina_photo_cats
Regina: Don't photograph my cats!
Regina: …Send me a copy.

=== regina_photo_self
Regina: Hey, that's me! …Delete that.

=== show_photo_tom
~ if showing_too_many -> tom_photo_album
~ if showing_place_street -> tom_photo_window
~ if showing_self -> tom_photo_self
-> photo_default

=== tom_photo_album
Tom: Detective, I'm not a photo album.

# A photo of him at his window, taken from the street at night.
=== tom_photo_window
~ if !showing_tom -> photo_default
Tom: Well, I'll be… that's me brushin' my pearly whites! You takin' pictures through folks' windows, partner?
Detective: [i]…This looks worse than I thought.[/i]

=== tom_photo_self
Tom: Hey, that's me! …Delete that.

# --- Hints during the dog hunt (playtests: players got lost) --------------------
# Reached from `nudge` (case_01.story) once find_dog is set. Each line plays once.
=== nudge_dog
~ if caught -> nudge_none
~ if tracked -> nudge_dog_trail
~ if dog_hunt -> nudge_dog_park
~ if nudged_dog_2 -> nudge_none
~ if nudged_dog_1 -> nudge_dog_2
~ set nudged_dog_1
~ voice voice_jason_hint_1
Pigeon: Don't forget to get more clues, guv! Someone in town must've seen that dog.

=== nudge_dog_2
~ set nudged_dog_2
~ voice voice_jason_hint_2
Pigeon: Check yer notebook, guv! What folks told us is all in there.

=== nudge_dog_park
~ if nudged_dog_park_2 -> nudge_none
~ if nudged_dog_park -> nudge_dog_park_2
~ set nudged_dog_park
~ voice voice_jason_hint_3
Pigeon: Check yer notebook, guv! Somebody told us what the dog looks like.

=== nudge_dog_park_2
~ set nudged_dog_park_2
~ voice voice_jason_hint_4
Pigeon: Don't forget to get more clues, guv! Ask around if you're not sure.

=== nudge_dog_trail
# Not once catching has started (you're standing at the animal).
~ if catch_1 -> nudge_none
~ if nudged_dog_trail -> nudge_none
~ set nudged_dog_trail
~ voice voice_jason_hint_5
Pigeon: Check yer map, guv! Follow the paw prints.
