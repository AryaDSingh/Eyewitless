# Poop tracker test (guided playtest, ~10-15 min)

Tests one system: when Jason poops on a townie they are tagged, and from then on they leave a poop trail on the map and entries in the map log. Untagged townies leave nothing. Open `map_log.tscn` and press F6.

- Flow: facilitator types the player number (Start stays off until then), a one-screen intro explains tagging, then 7 questions (edit `QUESTIONS` in `map_log.gd`). One try each, no feedback, auto-skip after the timeout.
- Part 1 (clock 16:00): Felix (11:00), Alex (08:00) and the Mail Carrier (07:00) are tagged already. Five questions read the trails and log; "Where was the Baker at 10:00?" is "Can't tell".
- Part 2 (clock 12:00, tags cleared): the player clicks a townie dot, confirms "Poop on X?", then presses Wait. p2a: 1 poop, find the Florist at 15:00. p2b: tag up to 2 of Marwan/Regina/Alex, then answer which of the townies they tagged went to the Bar (or "None of them"). Scored on their own tags; `best_tags` logs whether they picked the two who really went.
- Map legend (bottom left): a Trail toggle per tagged townie (all off when a question starts; clicking a log entry turns that trail on) and "Show everyone on the map" (off; untagged dots otherwise only show while choosing who to poop on).
- End: 1-5 ease rating, then the log uploads ("Saved"); if not, the web build offers "Download log" and desktop shows the file path. "Next player" restarts and keeps the F10 settings.
- F10 (Esc closes), change between players only: Show (both / trail only / log only), time detail (exact/rough/period), trail length (all / last 3 stops), trails start (off / on), poops in p2b (1-3), question timeout (60-180 s), Skip question. Changes log as `param_changed`.
- EventLog (`user://playtest_logs/`, uploaded to the team Drive): `test_start` {player, settings}, `question_shown`, `tagged` {who, time, q}, `wait_pressed` {q, to}, `log_entry_clicked`, `trail_toggled` {who, on, q}, `everyone_toggled` {on, q}, `answer` {q, answer, correct, seconds, clicks, toggles, tags}, `question_timeout`/`question_skipped`, `ease_rating`, `test_end` {score, of}.
- Self-check (works every answer out from the schedules and tag times): `godot --headless --path . res://prototypes/map_log/map_log.tscn -- --self-check`
