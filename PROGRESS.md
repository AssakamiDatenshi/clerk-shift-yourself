# Log

## Stage 1 - skeleton
- Godot 4.7.2 project, folder structure, documents, empty autoloads, git.

## Stage 2 - menu and name input
- Menu "New game / Statistics / Quit" ("Continue" appears when there is a save).
- Name input stored in the run state. 1280x720 window, Nearest filter.
- `data/texts.json`, `data/balance.gd`, headless check `tests/test_runner.tscn`.

## Stage 3 - loading screen
- A nerd at a computer under a rain of papers, progress bar, any key skips.

## Stage 4 - hero and office
- Five floors in `data/floors/*.txt` (30x21, 32 px tiles), the camera follows the hero.
- Four-direction walking, collisions, seated and walking employees, named key characters.
- Grey basement and brighter upper floors come from a shader, set in `data/positions.json`.

## Stages 5 and 6 - tasks and scales
- Assignments with deadlines, archive sorting and other mini-games, talking to colleagues.
- Reputation with a promotion bar, money, working day timer, suspicion, end-of-day summary.
- The two stages share one commit because the HUD and the tasks were built together.

## Language change
- On request the whole project was switched from Russian to English.

## Stages 7 and 8 - night street, suspicion, elimination
- The day ends on a neon street: bar, watches, cards, tailor, salon, car dealer, alley, home.
  One action per place per evening; locked places say which position opens them.
- Elimination in the alley, announced the next morning; nothing violent is shown.
- Suspicion grows with relations, reputation and earlier cases, and fades every morning.

## Stage 9 - roulette of fate
- At maximum suspicion the hero writes a letter and the wheel spins: nothing, demotion or dismissal.
- Sector sizes come from the whole run (`ROULETTE_*` in balance). The result is saved at once.
- Dismissal ends the run, statistics stay, "start over" begins again in the basement.

## Stage 10 - promotion
- With enough reputation the next morning shows the welcome screen with the new mechanics,
  then the hero moves to the next floor with its own palette, people and tasks.

## Stage 11 - the other floors
- Open space (reports), glass meeting rooms (meetings, signatures), top floors (decisions), roof.
- Lunch from the clerk level: canteen, time window, penalty for missing it, watch bonus.
- The assistant from the manager level: runs around near you and delivers papers you hand over.

## Stage 12 - finale
- As the boss, finish 4 tasks and sit in the red chair: black shades, red leather, wooden desk,
  the assistant walks in with a red axe, cut to red and black. The run is recorded in statistics.

## Stage 13 - saves and statistics
- Autosave every morning (also on promotion and roulette), failure deletes the run, statistics
  persist between runs. `tests/playthrough.tscn` plays the whole game from the menu to the finale
  and compares each morning save with the run.

## Stage 14 - sound
- Synthesized placeholders: keys, paper and phones in the office (quieter on higher floors);
  voices, laughter, cars and an eighties bass line in the evening. M mutes.
