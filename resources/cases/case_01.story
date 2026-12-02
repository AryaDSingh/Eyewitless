# Case 1: The Scarf Incident (tutorial)
# How this file works: docs/STORY_FORMAT.md
# Follows "Script - Scenes 1-4: Arya's welcome" and Case 1 scenes 1-32:
# letters -> Arya -> park (Alex) -> bar (Felix) -> pond (ducks!) -> back to
# Felix -> plaza (find the pigeon) -> Arya's gift -> pigeon joins -> solved.
# The title screen (Part 1) is ui/title_screen.tscn; START plays this file.


# --- Parts 2-4: the letters --------------------------------------------------

=== start
~ log tutorial_start
# Samantha's envelope layers are in art/; to use them: ~ card envelope_back | | | pull=envelope_letter,envelope_front pop
~ card envelope | | | click pop
~ sfx sfx_envelope_open
~ card welcome_letter | [font=res://ui/fonts/MrsSaintDelafield-Regular.ttf][font_size=58]Dear Detective,[/font_size][/font]\nWelcome to [b]Muddleford[/b], where everyone knows everyone… or thinks they do.\nWitnesses here have [b]questionable memories[/b]. Ask [b]questions[/b], collect [b]evidence[/b], and keep your [b]notebook[/b] handy.\nOne last thing: [b]keep an eye on the time[/b]. Muddleford gets strange [b]after dark[/b].\nGood luck. You'll need it.\n[font=res://ui/fonts/MrsSaintDelafield-Regular.ttf][font_size=64]The people of Muddleford[/font_size][/font] | NEXT | letter unroll hand=town seal
~ card arya_letter | [font=res://ui/fonts/DancingScript-Regular.ttf][font_size=44]Dear Detective,[/font_size][/font]\nI need your help. Immediately. A pigeon pooped on my favourite scarf. MY FAVOURITE SCARF! In broad daylight, in front of everyone!\nThere's a photo of the incident. Well, half a photo: it got torn in the chaos. Find that pigeon! I refuse to let this feathered criminal get away with it.\nP.S. I've heard pigeons are surprisingly hard to tell apart. Good luck.\n\n[font=res://ui/fonts/DancingScript-Regular.ttf][font_size=56]Arya[/font_size][/font]\nthe owner of one now deeply unfortunate scarf | NEXT | letter unroll hand=arya photo=clue_torn_left
-> first_case


# --- Scenes 1-2: first case, notebook ----------------------------------------

=== first_case
Detective: [i]Really? Is this my first case? Anyway, I should keep the photo.[/i]
* ADD TO NOTEBOOK -> notebook_intro

=== notebook_intro
~ case_open case_01
~ clue arya_half_photo
~ tool notebook
~ tool map
~ notebook case_01
# The player stays in the office and finds the flower shop on the map.
~ unlock flower_shop
~ set find_arya


# --- Scenes 3-5: Arya, residents, map ----------------------------------------
# Walking into the flower shop the first time starts Arya's scene (on_enter_knot
# in scenes/locations/flower_shop.tscn). Each line the player picks is a choice,
# and what Arya answers goes in the notebook (the note is at the top of the
# next knot, after he's said it).

# Arya is angry (holding the ruined scarf) for this first talk: the AryaMad
# hotspot in flower_shop.tscn and the arya_mad portrait, until FIND ALEX.

=== flower_shop_enter
~ if met_arya -> flower_shop_again
~ set met_arya
-> arya_intro

=== flower_shop_again

=== arya_intro
~ meet arya
Arya_mad: HEY YOU!
* You are the guy in the photo! -> arya_help

=== arya_help
Arya_mad: Help me find that pigeon!
* How can I? I am new here, and your photo doesn't help at all. -> arya_alex

=== arya_alex
Arya_mad: Find Alex; they took the photo. They were with Felix when everything happened. It was my favourite scarf. What am I gonna do now? Find that pigeon!
* I don't know either of them. How can I find them? -> arya_park

=== arya_park
~ note felix | Arya says he was there when it happened.
~ note arya | Says Alex took the photo, and was with Felix when it happened.
Arya_mad: Talk with Alex; I think they are walking their dogs at the park.
* FIND ALEX -> arya_send_off

=== arya_send_off
~ note arya | Says Alex is walking their dogs at the park.
~ note alex | Arya says they took the photo, and walk their dogs at the park.
~ notebook arya
~ unlock park
~ set find_alex

=== arya_talk
~ if find_dog -> arya_day
~ if case2 -> arya_night
~ if alex_done -> arya_felix
Arya: Talk with Alex; I think they are walking their dogs at the park.

=== arya_felix
Arya: Find that pigeon!


# --- Scenes 6-9: the park, finding Alex --------------------------------------
# Regina (the cat walker, "NO!"), Marwan and Alex are hotspots in
# scenes/locations/park.tscn.

=== regina_talk
~ if find_dog -> regina_day
~ meet regina
Detective: Are you Alex?
Regina: NO!
~ if regina_noted -> regina_done
~ set regina_noted
~ note regina | Not Alex. Very sure about that.

=== regina_done

=== marwan_talk
~ if find_dog -> marwan_day
~ meet marwan
Detective: Are you Alex?
Marwan: No! I'm Marwan; these are my capybaras!
Detective: [i]Those are kangaroos.[/i] ...Never mind.
~ note marwan | Not Alex. Says his pets are capybaras (they're kangaroos).

=== alex_talk
~ if alex_done -> alex_after
~ meet alex
Detective: Are you Alex?
Alex: Hi! I'm Alex!
Alex: Who are you?
Detective: I am helping Arya find the pigeon that pooped on his scarf.
Alex: OK.
Detective: He told me you took a photo of it.
Alex: Yeah, this is the other half of the photo. Look, Felix is right there!
~ card clue_torn_right | Alex's half of the photo. | NEXT | framed grow
~ clue felix_in_photo
~ note felix | He's in Alex's half of the photo, pointing at Arya.
Alex: Anyway, I don't know anything about the pigeon. You can ask Felix; he's got a photo of the pigeon.
~ note alex | Gave you their half of the photo. Says Felix has a photo of the pigeon.
Detective: Where is he?
Alex: If it's 11 am, probably getting drunk at the bar!
~ note alex | Says Felix is probably at the bar at 11 am.
~ set alex_done
~ unlock bar

=== alex_after
Alex: If it's 11 am, probably getting drunk at the bar!


# --- Scenes 10-14: the bar, Felix --------------------------------------------

=== felix_talk
~ if find_dog -> felix_day
~ if got_pigeon_photo -> felix_after
~ if saw_ducks -> felix_ducks
~ if pond_lead -> felix_reminder
~ if felix_met -> felix_question
~ set felix_met
~ meet felix
Detective: You were in the photo where Arya's scarf got pooped on…
-> felix_question

=== felix_question
Felix: [i]Pigeons are spies…[/i] *hic* hey, how much do you weigh?
* I need to find a pigeon -> felix_pond
* … 75 kg…? -> felix_nonsense

# The wrong answer is a detour, not a fail: it leads back to the pigeon.
=== felix_nonsense
~ log felix_nonsense_branch
Felix: Hmmm, you need to eat healthy. Do you exercise? I exercise; pigeons fly.
* Anyway, back to pigeons -> felix_pond

=== felix_pond
Detective: You have a photo of it; where is it?
Felix: The photo? *hic* I don't remember; the pigeon spying in the park… Mhh, no, it was in the pond!
~ note felix | Says the pigeon was at the pond.
~ set pond_lead
~ unlock pond

=== felix_reminder
Felix: The pond! It was in the pond!


# --- Scenes 15-19: the pond, back to Felix -----------------------------------

=== pond_enter
~ if saw_ducks -> pond_again
~ sfx sfx_duck_quack
Detective: [i]THESE ARE DUCKS![/i]
Detective: [i]Damn it, Felix!![/i]
~ set saw_ducks
~ note felix | The pond only had ducks. Felix was wrong.
~ blink map

=== pond_again

=== felix_ducks
Detective: Felix, those are ducks!
Felix: Hmmm, they're probably undercover. *hic* The real ones are in the plaza. I actually have a photo of the pigeon.
* ACCEPT THE PHOTO -> felix_photo

=== felix_photo
~ card clue_pigeon_photo | Felix's photo of the pigeon. | ADD TO NOTEBOOK | framed grow
~ clue pigeon_photo
~ note felix | Says the real pigeons are in the plaza. Gave you a photo of the pigeon.
~ set got_pigeon_photo
~ unlock plaza

=== felix_after
Felix: The real ones are in the plaza!


# --- Scenes 20-25: the plaza, comparing pigeons ------------------------------
# Wrong pigeons talk ("Who? Me!", "Marwan") or just coo: bubbles on their
# spots in scenes/locations/plaza.tscn. The right one is ScarfPigeon (the bald
# pigeon in the crowd). To compare, the player opens Felix's photo in the
# notebook and holds it up; nothing here tells them to.

=== plaza_enter
~ if trail_at_plaza -> plaza_trail
~ if pigeon_caught -> plaza_done
~ set been_plaza
~ sfx sfx_pigeon_wings

=== plaza_done
~ hold_photo off

# The Arrest tag on a wrong pigeon (plaza.tscn: it says "Oi! Unhand me!" in a
# bubble first). No penalty; wrong arrests are in the event log for playtests.
# Arresting a chicken, the parrot or the goose (plaza.tscn): a joke, keep looking.
=== arrest_hen
~ log arrest_wrong
Detective: [i]…That's a chicken.[/i]

=== arrest_parrot
~ log arrest_wrong
Detective: [i]Wrong bird. Wrong continent.[/i]

=== arrest_goose
~ log arrest_wrong
Detective: [i]Nobody arrests a goose. Nobody.[/i]

=== arrest_wrong
~ log arrest_wrong
Detective: [i]Not my bird.[/i]

# The Arrest tag on ScarfPigeon (plaza.tscn). Until he says his name, his lines
# are "Pigeon_unnamed" (shown as The Pigeon).
=== pigeon_found
~ set pigeon_caught
~ hold_photo off
~ sfx sfx_pigeon_wings
~ card pigeon_omg | O.M.G.!! | NEXT | pop
~ card pigeon_closeup | | NEXT | framed grow
~ voice voice_pigeon_wot_me
Pigeon_unnamed: Wot?! Me, mate? I ain't done nuffin', guv!
* GO SEE ARYA -> arya_gift


# --- Scenes 26-32: Arya's gift, the pigeon joins, case solved ----------------

=== arya_gift
~ goto flower_shop
Arya: HA! That'll teach you to mess with my scarf, you feathered menace! Oh, Detective, you've made my day! I have a gift for you. CAMERA!
* TAKE THE CAMERA -> camera_tutorial

=== camera_tutorial
~ tool camera
~ card camera_intro | | NEXT | pop
Arya: You can explore the town and take photos of the clues with it. (And if a pigeon looks suspicious, get its good side, for the wanted poster!)
Arya: Scroll the mouse wheel (or press + and -) to zoom, and left-click to snap!
Arya: See the white corners? They close in on whatever you're pointing at. That's what your photo's of.
Arya: Go on, try taking a picture of me!
~ viewfinder
# Arya is AryaMad until Alex's case starts, so both photo flags count.
~ if photo_flower_shop_arya -> camera_tutorial_snapped
~ if photo_flower_shop_aryamad -> camera_tutorial_snapped
Arya: Camera shy? Don't worry, you'll get the hang of it.
-> camera_tutorial_after

=== camera_tutorial_snapped
Arya: Ooh, you got my good side! Nice work, Detective.
-> camera_tutorial_after

=== camera_tutorial_after
Detective: Thanks! Now what do we do with the pigeon?
Arya: Let's send the pigeon to pigeon prison.
~ card pigeon_prison | | NEXT | pop
~ card pigeon_cries | | NEXT | pop
~ voice voice_pigeon_oi_no
Pigeon_unnamed: OI! NO! Give us a chance, guv!
~ voice voice_pigeon_elp_ya
Pigeon_unnamed: I'll 'elp ya out with yer cases, I will!
~ voice voice_pigeon_trust_me
Pigeon_unnamed: An' trust me, you don't wanna be out on yer tod after dark, guv.
~ voice voice_pigeon_dodgy
Pigeon_unnamed: Town gets proper dodgy. You'll be needin' a mate like me, innit!
Arya: OK. You do 1000 hours of social service; help the Detective solve cases!
~ voice voice_pigeon_deal
Pigeon_unnamed: Fair enough, guv. You got yerself a deal!
Arya: And wear a hat to cover your bald head…
# Jason in his little party hat (Ruby's drawing).
~ card pigeon_hat_card | | WEAR IT! | pop
~ voice voice_pigeon_mick
Pigeon_unnamed: [i]Yeah, yeah, take the mick, why don't ya…[/i]
Arya: Off you go now, it's getting dark.
~ voice voice_pigeon_home
Pigeon_unnamed: We oughta get home, guv. You don't want to be out here at night.
Detective: By the way, what's your name?
~ voice voice_pigeon_jason
Pigeon: My name is Jason. Jason Lee Elliott.
~ meet pigeon
# Jason stands next to Arya here; the HUD companion (~ tool pigeon) waits for Case 2.
~ note pigeon | Doing 1000 hours of social service: helping you solve cases.
~ case_solve case_01
# Opening the solved case plays the stamp and crossing-out (scripts/notebook.gd).
~ notebook case_01
# Case 2 carries on from here (resources/cases/case_02.story).
-> case2_start


# --- Nudges: the Detective thinks out loud when the player is stuck ---------
# main.gd plays `nudge` after `nudge_after` seconds with nothing new happening.
# Each step gets a vague thought first, then a clearer one; then nothing more.

=== nudge
~ if find_dog -> nudge_dog
~ if letter_read -> nudge_none
~ if letter_waiting -> nudge_letter
~ if morning -> nudge_none
~ if alex_left -> nudge_inside
~ if street_mutter -> nudge_street_door
~ if saw_arya -> nudge_door
~ if window_note -> nudge_window
~ if go_home -> nudge_home
~ if go_to_bed -> nudge_bed
~ if pigeon_caught -> nudge_none
~ if been_plaza -> nudge_compare
~ if got_pigeon_photo -> nudge_plaza
~ if saw_ducks -> nudge_ducks
~ if pond_lead -> nudge_pond
~ if alex_done -> nudge_bar
~ if find_alex -> nudge_park
~ if find_arya -> nudge_shop

=== nudge_none

=== nudge_shop
~ if nudged_shop_2 -> nudge_none
~ if nudged_shop -> nudge_shop_2
~ set nudged_shop
Detective: [i]Arya's letter. Where would someone that obsessed with a scarf be?[/i]

=== nudge_shop_2
~ set nudged_shop_2
Detective: [i]The map. I should find the flower shop.[/i]

=== nudge_park
~ if nudged_park_2 -> nudge_none
~ if nudged_park -> nudge_park_2
~ set nudged_park
Detective: [i]Arya said something about a park…[/i]

=== nudge_park_2
~ set nudged_park_2
Detective: [i]Alex walks their dogs at the park. Where's that map…[/i]

=== nudge_bar
~ if felix_met -> nudge_none
~ if nudged_bar_2 -> nudge_none
~ if nudged_bar -> nudge_bar_2
~ set nudged_bar
Detective: [i]11 am… Alex said Felix would be somewhere by now.[/i]

=== nudge_bar_2
~ set nudged_bar_2
Detective: [i]Getting drunk at the bar, they said. Charming.[/i]

=== nudge_pond
~ if nudged_pond_2 -> nudge_none
~ if nudged_pond -> nudge_pond_2
~ set nudged_pond
Detective: [i]A pigeon. In a pond. Sure, Felix.[/i]

=== nudge_pond_2
~ set nudged_pond_2
Detective: [i]The pond. It should be on the map now.[/i]

=== nudge_ducks
~ if nudged_ducks_2 -> nudge_none
~ if nudged_ducks -> nudge_ducks_2
~ set nudged_ducks
Detective: [i]Ducks. Felix owes me an explanation.[/i]

=== nudge_ducks_2
~ set nudged_ducks_2
Detective: [i]Back to the bar. Felix has some explaining to do.[/i]

=== nudge_plaza
~ if nudged_plaza_2 -> nudge_none
~ if nudged_plaza -> nudge_plaza_2
~ set nudged_plaza
Detective: [i]"The real ones are in the plaza." Undercover ducks. Right.[/i]

=== nudge_plaza_2
~ set nudged_plaza_2
Detective: [i]The plaza. That's where the pigeons hang out.[/i]

=== nudge_compare
~ if nudged_compare_2 -> nudge_none
~ if nudged_compare -> nudge_compare_2
~ set nudged_compare
Detective: [i]So many pigeons. If only I had a picture of the guilty one…[/i]

=== nudge_compare_2
~ set nudged_compare_2
Detective: [i]Felix's photo is in my notebook. I could hold it up next to them.[/i]

