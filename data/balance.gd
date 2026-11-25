extends Node
## Every balance number of the game. Change values here, no code changes needed.
## Levels are counted from zero: 0 intern, 1 clerk, 2 manager, 3 director, 4 boss.

# --- Designer shortcuts ---
const DEBUG_KEYS := true          # F1-F4 in the office; set to false to hide them

# --- Working day ---
const DAY_SECONDS := 150.0        # length of a working day in real seconds
const DAY_START := 540            # start of the day in game minutes (540 = 09:00)
const DAY_END := 1080             # end of the day (1080 = 18:00)

# --- Movement (pixels per second) ---
const PLAYER_SPEED := 170.0       # hero speed in the office
const WALKER_SPEED := 55.0        # speed of employees walking around the office
const ASSISTANT_SPEED := 150.0    # assistant speed
const STREET_SPEED := 95.0        # hero speed on the night street (a slow walk)
const INTERACT_RADIUS := 46.0     # reach of the action button

# --- Career ---
const PROMOTION_REP := [0, 110, 290, 520, 800]  # reputation needed for each position
const CARD_PROMOTION_DISCOUNT := 0.02           # each business card point lowers the threshold by 2%

# --- Tasks: pay = money, rep = reputation, time = deadline in seconds ---
const TASKS := {
	"deliver":  {"pay": 20,  "rep": 9,  "time": 40.0},  # carry papers to someone
	"sort":     {"pay": 30,  "rep": 13, "time": 50.0},  # sort documents in the archive
	"report":   {"pay": 45,  "rep": 15, "time": 45.0},  # type a report on the computer
	"sign":     {"pay": 55,  "rep": 17, "time": 65.0},  # collect signatures
	"meeting":  {"pay": 65,  "rep": 19, "time": 55.0},  # run a meeting
	"decision": {"pay": 75,  "rep": 21, "time": 55.0},  # make a decision
}
const LEVEL_TASKS := [            # task types given out on each level (repeats raise the odds)
	["deliver", "deliver", "sort"],
	["deliver", "report"],
	["deliver", "sign", "meeting"],
	["deliver", "decision", "sign"],
	["decision", "meeting", "deliver"],
]
const LEVEL_PAY_MULT := [1.0, 1.3, 1.7, 2.3, 3.0]  # salary multiplier per level
const LATE_REP := -6              # reputation for a missed deadline
const UNFINISHED_REP := -3        # reputation for a task not finished by the end of the day
const INTERN_QUOTA := 5           # the intern is paid only after this many tasks in a day
const FIRST_OFFERS := 2           # assignments waiting at the start of the day
const OFFER_INTERVAL := 8.0       # a new assignment appears every this many seconds
const MAX_OFFERS := 3             # how many assignments can wait at once
const MAX_ACTIVE := 4             # how many tasks the hero can carry at once
const SORT_DOCUMENTS := 8         # documents to sort in the archive
const REPORT_KEYS := 10           # length of a report in arrow presses
const MEETING_HITS := 3           # successful hits needed in a meeting
const MEETING_ZONE := 0.24        # width of the green zone in a meeting (share of the bar)
const MEETING_SPEED := 0.75       # speed of the meeting marker (bars per second)

# --- Director decisions (three choices) ---
const DECISIONS := {
	"bonus":  {"money": -40, "rep": 10, "rel": 3,  "suspicion": -3},  # grant a bonus from your pocket
	"load":   {"money": 0,   "rep": 4,  "rel": -2, "suspicion": 0},   # pile on more work
	"fine":   {"money": 0,   "rep": 7,  "rel": -4, "suspicion": 5},   # issue a fine
}

# --- Conversations (effects once a day per person) ---
const TALK := {
	"key": {
		"chat":   {"rep": 2,  "rel": 1,  "suspicion": 0},
		"praise": {"rep": 3,  "rel": 1,  "suspicion": 0},
		"rude":   {"rep": -4, "rel": -3, "suspicion": 3},
	},
	"sycophant": {  # loves praise
		"chat":   {"rep": 1,  "rel": 1,  "suspicion": 0},
		"praise": {"rep": 6,  "rel": 2,  "suspicion": 0},
		"rude":   {"rep": -6, "rel": -2, "suspicion": 0},
	},
	"workaholic": {  # may slip you a task with a short deadline
		"chat":   {"rep": 0,  "rel": 1,  "suspicion": 0},
		"praise": {"rep": 2,  "rel": 1,  "suspicion": 0},
		"rude":   {"rep": -2, "rel": -2, "suspicion": 0},
	},
	"gossip": {  # dangerous to quarrel with
		"chat":   {"rep": 2,  "rel": 1,  "suspicion": -3},
		"praise": {"rep": 2,  "rel": 1,  "suspicion": 0},
		"rude":   {"rep": -8, "rel": -3, "suspicion": 15},
	},
}
const RELATION_LIMIT := 6         # relations stay between minus and plus this value
const TRAP_CHANCE := 0.6          # chance that talking to a workaholic gives an extra task
const TRAP_TIME_MULT := 0.6       # deadline of that task as a share of the normal one
const CARD_SHOW_REP := 2          # reputation per card point above the other person's card
const CARD_SHOW_FAIL_REP := -3    # reputation if the other card is better

# --- Lunch ---
const LUNCH_FROM_LEVEL := 1       # first level with lunch breaks
const LUNCH_START := 780          # lunch starts (13:00)
const LUNCH_END := 870            # lunch ends (14:30), later counts as missed
const LUNCH_PUNCTUAL := 30        # minutes after the start that count as "on time"
const LUNCH_MISS_REP := -15       # reputation for a missed lunch
const LUNCH_SUSPICION := -5       # lunch with colleagues lowers suspicion
const LUNCH_CHEAP_COST := 20      # simple lunch price
const LUNCH_CHEAP_REP := 3
const LUNCH_GOOD_COST := 60       # proper lunch (needs a watch and being on time)
const LUNCH_GOOD_REP := 12
const LUNCH_WATCH_REP := 5        # status bonus for an on-time lunch with a watch

# --- Shops: price of each tier (the first one is free, you start with it) ---
const WATCH_PRICE := 120
const CARD_PRICES := {
	"paper":  [0, 70, 220],
	"font":   [0, 50, 160],
	"emboss": [0, 100, 300],
}
const SUIT_PRICES := [0, 180, 550]
const LOOK_PRICES := {
	"hair":    [0, 40, 130],
	"glasses": [0, 70, 190],
	"care":    [0, 50, 160],
}
const CAR_PRICES := [0, 450, 1400, 4000]   # on foot, Lada, German car, supercar
const CAR_MORNING_REP := [0, 3, 7, 14]     # reputation every morning for the car
const CARD_REP_BONUS := 0.04      # +4% earned reputation per card point
const SUIT_REP_BONUS := 0.10      # +10% per suit tier
const LOOK_REP_BONUS := 0.03      # +3% per tier of haircut, glasses, grooming

# --- Night street ---
const UNLOCK_LEVEL := {           # level at which each place opens
	"bar": 0, "watch": 1, "cards": 1, "atelier": 1, "barber": 1, "alley": 1, "cars": 2,
}
const BAR_COST := 15
const BAR_REP := 6
const BAR_SUSPICION := -12

# --- Suspicion and eliminations ---
const SUSPICION_MAX := 100
const SUSPICION_DAILY_DECAY := 8  # suspicion lost every morning
const ALLEY_OTHER_TARGETS := 4     # ordinary employees offered besides the key characters
const KILL_BASE := 35             # base suspicion for an elimination
const KILL_PER_PREVIOUS := 6      # extra for every earlier elimination
const KILL_PER_BAD_REL := 6       # extra per point of bad relations with the target
const KILL_PER_GOOD_REL := 2      # discount per point of good relations
const KILL_KEY_EXTRA := 8         # key characters are searched for harder
const KILL_REP_SHIELD := 15       # largest discount for high reputation (full promotion bar)
const KILL_MIN := 10              # an elimination never adds less than this
const KILL_REWARD_REP := 15       # reputation when an ordinary rival disappears
const KILL_REWARD_REP_KEY := 35   # when a key rival disappears
const MIN_STAFF_ALIVE := 6        # a floor cannot drop below this many people
const ASSISTANT_FROM_LEVEL := 2   # level at which the assistant appears

# --- Roulette of fate: sector weights (bigger weight = bigger sector) ---
const ROULETTE_BASE := {"nothing": 30.0, "demote": 35.0, "fire": 20.0}
const ROULETTE_PER := {
	# run counter: [sector that grows, weight per unit]
	"kills":        ["fire", 8.0],
	"late":         ["fire", 1.0],
	"missed_lunch": ["demote", 3.0],
	"failed":       ["demote", 2.0],
	"lunches":      ["nothing", 2.0],
	"bars":         ["nothing", 3.0],
	"ontime":       ["nothing", 0.3],
}
const ROULETTE_PER_CARD := 2.0    # "nothing" grows per card point
const ROULETTE_PER_SUIT := 4.0    # and per suit tier
const SUSPICION_AFTER_NOTHING := 60
const SUSPICION_AFTER_DEMOTE := 40

# --- Finale ---
const BOSS_TASKS := 4             # tasks to finish as the boss before the red chair opens
