extends Node
## Все числа баланса игры. Меняй здесь, код трогать не нужно.
## Уровни считаются с нуля: 0 стажёр, 1 клерк, 2 менеджер, 3 директор, 4 босс.

# --- Рабочий день ---
const DAY_SECONDS := 150.0        # сколько реальных секунд длится рабочий день
const DAY_START := 540            # начало дня в игровых минутах (540 = 09:00)
const DAY_END := 1080             # конец дня (1080 = 18:00)

# --- Движение (пикселей в секунду) ---
const PLAYER_SPEED := 170.0       # скорость героя в офисе
const WALKER_SPEED := 55.0        # скорость сотрудников, которые ходят по офису
const ASSISTANT_SPEED := 150.0    # скорость помощника
const STREET_SPEED := 95.0        # скорость героя на ночной улице (идёт медленно)
const INTERACT_RADIUS := 46.0     # с какого расстояния работает кнопка действия

# --- Карьера ---
const PROMOTION_REP := [0, 110, 290, 520, 800]  # сколько репутации нужно для каждой должности
const CARD_PROMOTION_DISCOUNT := 0.02           # на сколько снижает порог каждое очко визитки (2%)

# --- Задачи: pay деньги, rep репутация, time срок в секундах ---
const TASKS := {
	"deliver":  {"pay": 20,  "rep": 9,  "time": 40.0},  # отнести бумаги
	"sort":     {"pay": 30,  "rep": 13, "time": 50.0},  # сортировка в архиве
	"report":   {"pay": 45,  "rep": 15, "time": 45.0},  # отчёт за компьютером
	"sign":     {"pay": 55,  "rep": 17, "time": 65.0},  # собрать подписи
	"meeting":  {"pay": 65,  "rep": 19, "time": 55.0},  # провести встречу
	"decision": {"pay": 75,  "rep": 21, "time": 55.0},  # принять решение
}
const LEVEL_TASKS := [            # какие задачи выдаются на каждом уровне
	["deliver", "deliver", "sort"],
	["deliver", "report"],
	["deliver", "sign", "meeting"],
	["deliver", "decision", "sign"],
	["decision", "meeting", "deliver"],
]
const LEVEL_PAY_MULT := [1.0, 1.3, 1.7, 2.3, 3.0]  # множитель зарплаты по уровням
const LATE_REP := -6              # репутация за просроченную задачу
const UNFINISHED_REP := -3        # репутация за задачу, не сданную к концу дня
const INTERN_QUOTA := 5           # стажёру платят, только если за день сделано столько задач
const FIRST_OFFERS := 2           # сколько поручений ждёт героя в начале дня
const OFFER_INTERVAL := 8.0       # раз в столько секунд появляется новое поручение
const MAX_OFFERS := 3             # сколько поручений может ждать одновременно
const MAX_ACTIVE := 4             # сколько задач можно держать в работе
const SORT_DOCUMENTS := 8         # сколько документов надо разложить в архиве
const REPORT_KEYS := 10           # длина «отчёта» в нажатиях стрелок
const MEETING_HITS := 3           # сколько удачных попаданий нужно на встрече
const MEETING_ZONE := 0.24        # ширина зелёной зоны на встрече (доля полосы)
const MEETING_SPEED := 0.75       # скорость маркера на встрече (полос в секунду)

# --- Решения директора (три варианта) ---
const DECISIONS := {
	"bonus":  {"money": -40, "rep": 8,   "rel": 3,  "suspicion": -3},  # выписать премию
	"load":   {"money": 40,  "rep": 4,   "rel": -2, "suspicion": 0},   # нагрузить работой
	"fine":   {"money": 80,  "rep": -4,  "rel": -4, "suspicion": 5},   # оштрафовать
}

# --- Разговоры (эффект один раз в день с каждым человеком) ---
const TALK := {
	"key": {
		"chat":   {"rep": 2,  "rel": 1,  "suspicion": 0},
		"praise": {"rep": 3,  "rel": 1,  "suspicion": 0},
		"rude":   {"rep": -4, "rel": -3, "suspicion": 3},
	},
	"sycophant": {  # подхалим: любит похвалу
		"chat":   {"rep": 1,  "rel": 1,  "suspicion": 0},
		"praise": {"rep": 6,  "rel": 2,  "suspicion": 0},
		"rude":   {"rep": -6, "rel": -2, "suspicion": 0},
	},
	"workaholic": {  # трудоголик: может подсунуть задачу с коротким сроком
		"chat":   {"rep": 0,  "rel": 1,  "suspicion": 0},
		"praise": {"rep": 2,  "rel": 1,  "suspicion": 0},
		"rude":   {"rep": -2, "rel": -2, "suspicion": 0},
	},
	"gossip": {  # сплетник: конфликтовать опасно
		"chat":   {"rep": 2,  "rel": 1,  "suspicion": -3},
		"praise": {"rep": 2,  "rel": 1,  "suspicion": 0},
		"rude":   {"rep": -8, "rel": -3, "suspicion": 15},
	},
}
const TRAP_CHANCE := 0.6          # шанс, что разговор с трудоголиком даст лишнюю задачу
const TRAP_TIME_MULT := 0.6       # срок такой задачи от обычного
const CARD_SHOW_REP := 2          # репутация за каждое очко своей визитки сверх чужой
const CARD_SHOW_FAIL_REP := -3    # репутация, если чужая визитка лучше

# --- Обеды ---
const LUNCH_FROM_LEVEL := 1       # с какого уровня есть обеды
const LUNCH_START := 780          # начало обеда (13:00)
const LUNCH_END := 870            # конец обеда (14:30), позже уже опоздание
const LUNCH_PUNCTUAL := 30        # столько минут от начала считается «успел вовремя»
const LUNCH_MISS_REP := -15       # репутация за пропущенный обед
const LUNCH_SUSPICION := -5       # обед с коллегами снижает подозрения
const LUNCH_CHEAP_COST := 20      # простой обед
const LUNCH_CHEAP_REP := 3
const LUNCH_GOOD_COST := 60       # нормальный обед (только с часами и вовремя)
const LUNCH_GOOD_REP := 12
const LUNCH_WATCH_REP := 5        # бонус статуса за обед вовремя с часами

# --- Магазины: цена каждой ступени (первая бесплатна, она есть со старта) ---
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
const CAR_PRICES := [0, 450, 1400, 4000]   # пешком, «Лада», немец, суперкар
const CAR_MORNING_REP := [0, 3, 7, 14]     # репутация каждое утро за машину
const CARD_REP_BONUS := 0.04      # +4% к получаемой репутации за очко визитки
const SUIT_REP_BONUS := 0.10      # +10% за ступень костюма
const LOOK_REP_BONUS := 0.03      # +3% за ступень причёски, очков, ухода

# --- Ночная улица ---
const UNLOCK_LEVEL := {           # с какого уровня открыто место
	"bar": 0, "watch": 1, "cards": 1, "atelier": 1, "barber": 1, "alley": 1, "cars": 2,
}
const BAR_COST := 15
const BAR_REP := 6
const BAR_SUSPICION := -12

# --- Подозрения и расправа ---
const SUSPICION_MAX := 100
const SUSPICION_DAILY_DECAY := 8  # на сколько спадают подозрения каждое утро
const KILL_BASE := 35             # базовый рост за расправу
const KILL_PER_PREVIOUS := 6      # добавка за каждую прошлую расправу
const KILL_PER_BAD_REL := 6       # добавка за каждое очко плохих отношений с целью
const KILL_PER_GOOD_REL := 2      # скидка за каждое очко хороших отношений
const KILL_KEY_EXTRA := 8         # ключевого персонажа ищут активнее
const KILL_REP_SHIELD := 15       # максимальная скидка за высокую репутацию (полная полоса)
const KILL_MIN := 10              # расправа не может добавить меньше этого
const KILL_REWARD_REP := 15       # репутация за исчезновение обычного соперника
const KILL_REWARD_REP_KEY := 35   # за исчезновение ключевого соперника
const MIN_STAFF_ALIVE := 6        # меньше этого числа людей на этаже убрать нельзя
const ASSISTANT_FROM_LEVEL := 2   # с какого уровня появляется помощник

# --- Рулетка судьбы: веса секторов (чем больше вес, тем больше сектор) ---
const ROULETTE_BASE := {"nothing": 30.0, "demote": 35.0, "fire": 20.0}
const ROULETTE_PER := {
	# счётчик забега: [какой сектор растёт, на сколько за единицу]
	"kills":        ["fire", 8.0],
	"late":         ["fire", 1.0],
	"missed_lunch": ["demote", 3.0],
	"failed":       ["demote", 2.0],
	"lunches":      ["nothing", 2.0],
	"bars":         ["nothing", 3.0],
	"ontime":       ["nothing", 0.3],
}
const ROULETTE_PER_CARD := 2.0    # «ничего» растёт за очко визитки
const ROULETTE_PER_SUIT := 4.0    # и за ступень костюма
const SUSPICION_AFTER_NOTHING := 60
const SUSPICION_AFTER_DEMOTE := 40

# --- Финал ---
const BOSS_TASKS := 4             # после стольких задач боссом открывается красное кресло
