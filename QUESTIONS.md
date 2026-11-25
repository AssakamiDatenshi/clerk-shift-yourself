# Questions and decisions

## Contradictions
1. `GAME_DESIGN.md` was not in the folder: I made it from your design text file. Your two original
   .txt files are untouched, still in Russian, and are not tracked by git.
2. The start prompt asked for Russian game texts. You later asked for the whole project in English:
   the newer request wins. `GAME_DESIGN.md` is now an English translation.

## Decisions
1. Godot is taken from `Pixel CLAY\godot` (4.7.2). That project was not changed.
2. Git had no name and email: I set them for this repository only (`artur`, your email).
   Change with `git config user.name "..."` and `git config user.email "..."`.
3. Window stretch mode `canvas_items` + Nearest filter: crisp pixels and readable text.
4. Sprites are 32x32 (your clarification). A 30x21 floor is larger than the window, so the camera
   follows the hero.
5. Floor colourfulness is a shader on top of the picture, so your PNGs also turn grey in the basement.
   Draw sprites in full colour.
6. Unlocks (`UNLOCK_LEVEL` in `data/balance.gd`): intern has only the bar; clerk gets watches,
   cards, tailor, salon and the alley; manager gets the car dealer.
7. The prompt says targets are key characters; the design says "most often" them. Targets are both
   key characters (listed first) and four ordinary employees with the worst relations.
8. I added a salon (haircut, glasses, grooming) to the street, because the design needs a place to
   change appearance.
9. Suspicion that reaches the maximum during the day is resolved the next morning.
10. An intern cannot be demoted: that sector wipes the reputation instead.
11. Promotion happens in the morning. A better business card lowers the thresholds a little and
    raises all reputation earned.
12. Without a watch there is no clock and no lunch notice. Clues: walking colleagues head to the
    canteen, and after the punctual window the stomach "growls". Lunch on time with a watch gives a
    status bonus and unlocks the proper lunch. Free tea counts as lunch.
13. The assistant carries one delivery at a time (including bringing signatures back). While he
    carries it, the deadline does not apply.
14. The red chair opens after `BOSS_TASKS` tasks in one day. If the day ends first with the
    business done, the summary leads straight to the chair.
15. The design says salary is the only income, so director decisions never pay money; a bonus
    costs you money.
16. Leaving early without having had lunch counts as a missed lunch.
17. Designer shortcuts F1-F4 work in the office in debug runs (`DEBUG_KEYS` in balance).
18. Talking, relations and conversation lines are minimal placeholders in `data/texts.json`; no story
    was added. Names of employees and the assistant ("Jamie") are my placeholders.
19. All balance values are first guesses and need playtesting.
