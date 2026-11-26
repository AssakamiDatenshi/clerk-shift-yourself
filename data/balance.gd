extends Node
## Все числа баланса игры. Меняй значения здесь, код трогать не нужно.
## Уровни считаются с нуля: 0 стажёр, 1 клерк, 2 менеджер, 3 директор, 4 босс.
## В списках вида [a, b, c, d, e] каждое число относится к своему уровню по порядку.

# --- Клавиши для проверки ---
const DEBUG_KEYS := true          # F1-F4 в офисе; false — выключить

# --- Рабочий день ---
const DAY_SECONDS := 100.0        # длина рабочего дня в реальных секундах
const DAY_START := 540            # начало дня в игровых минутах (540 = 09:00)
const DAY_END := 1080             # конец дня (1080 = 18:00)

# --- Движение (пикселей в секунду) ---
const PLAYER_SPEED := 170.0       # скорость героя в офисе
const WALKER_SPEED := 55.0        # скорость сотрудников, которые ходят по офису
const ASSISTANT_SPEED := 150.0    # скорость помощника
const STREET_SPEED := 95.0        # скорость героя на ночной улице (идёт медленно)
const INTERACT_RADIUS := 46.0     # с какого расстояния работает кнопка действия

# --- Начало забега ---
const START_MONEY := 0            # деньги в начале забега
const START_REP := 0              # репутация в начале забега

# --- Карьера ---
const PROMOTION_REP := [0, 110, 290, 520, 800]  # сколько репутации нужно для каждой должности
const CARD_PROMOTION_DISCOUNT := 0.02           # на сколько очко визитки снижает порог (0.02 = 2%)

# --- Задачи: pay деньги, rep репутация, time срок в секундах ---
const TASKS := {
	"deliver":  {"pay": 10,  "rep": 9,  "time": 26.0},  # отнести бумаги
	"sort":     {"pay": 15,  "rep": 13, "time": 32.0},  # сортировка в архиве
	"report":   {"pay": 22,  "rep": 15, "time": 30.0},  # отчёт за компьютером
	"sign":     {"pay": 28,  "rep": 17, "time": 44.0},  # собрать подписи
	"meeting":  {"pay": 32,  "rep": 19, "time": 36.0},  # провести встречу
	"decision": {"pay": 38,  "rep": 21, "time": 34.0},  # принять решение
}
const LEVEL_TIME_MULT := [1.0, 0.94, 0.88, 0.83, 0.78]  # на сколько умножается срок на каждом этаже
const LEVEL_TASKS := [            # какие задачи выдаются на уровне (повтор повышает шанс)
	["deliver", "deliver", "sort"],
	["deliver", "report"],
	["deliver", "sign", "meeting"],
	["deliver", "decision", "sign"],
	["decision", "meeting", "deliver"],
]
const LEVEL_PAY_MULT := [1.0, 1.3, 1.7, 2.3, 3.0]  # множитель зарплаты по уровням
const LATE_REP := -8              # репутация за просроченную задачу (денег за неё не платят)
const UNFINISHED_REP := -3        # репутация за задачу, не сданную к концу дня
const INTERN_QUOTA := 6           # стажёру платят, только если за день сдано столько задач
const FIRST_OFFERS := 3           # сколько поручений ждёт героя в начале дня
const OFFER_INTERVAL := [10.0, 9.5, 9.5, 9.5, 9.5]  # раз в столько секунд новое поручение (по этажам)
const MAX_OFFERS := 8             # сколько поручений может ждать одновременно
const MAX_ACTIVE := 4             # сколько задач можно держать в работе

# --- Мини-игры ---
const SORT_DOCUMENTS := [8, 9, 10, 11, 12]  # сколько документов разложить в архиве
const SORT_MISTAKE_PENALTY := 0   # на сколько откатывает ошибка в сортировке
const REPORT_KEYS := [10, 10, 12, 14, 16]   # длина отчёта в нажатиях стрелок
const REPORT_MISTAKE_PENALTY := 2 # на сколько откатывает ошибка в отчёте
const MEETING_HITS := [3, 3, 3, 4, 4]       # сколько попаданий нужно на встрече
const MEETING_MISS_PENALTY := 1   # на сколько откатывает промах на встрече
const MEETING_ZONE := [0.24, 0.24, 0.22, 0.20, 0.18]    # ширина зелёной зоны (доля полосы)
const MEETING_SPEED := [0.75, 0.75, 0.82, 0.90, 1.0]    # скорость маркера (полос в секунду)

# --- Решения директора (три варианта) ---
const DECISIONS := {
	"bonus":  {"money": -40, "rep": 10, "rel": 3,  "suspicion": -3},  # премия из своего кармана
	"load":   {"money": 0,   "rep": 4,  "rel": -2, "suspicion": 0},   # нагрузить работой
	"fine":   {"money": 0,   "rep": 7,  "rel": -4, "suspicion": 5},   # оштрафовать
}

# --- Разговоры (эффект один раз в день с каждым человеком) ---
const RELATION_LIMIT := 6         # отношения держатся между минус и плюс этим числом
const TALK := {
	"key": {  # ключевые персонажи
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
	"gossip": {  # сплетник: ссориться опасно
		"chat":   {"rep": 2,  "rel": 1,  "suspicion": -3},
		"praise": {"rep": 2,  "rel": 1,  "suspicion": 0},
		"rude":   {"rep": -8, "rel": -3, "suspicion": 15},
	},
}
const TRAP_CHANCE := 0.6          # шанс, что разговор с трудоголиком даст лишнюю задачу
const TRAP_TIME_MULT := 0.6       # срок такой задачи как доля обычного
const CARD_SHOW_REP := 2          # репутация за каждое очко своей визитки сверх чужой
const CARD_SHOW_REL := 1          # насколько лучшая визитка улучшает отношения
const CARD_SHOW_FAIL_REP := -3    # репутация, если чужая визитка лучше

# --- Визитки коллег (очки от 0 до 6) ---
const KEY_CARDS := {              # визитки ключевых персонажей
	"grimsby": 1, "gene": 0, "brooks": 2, "max": 3, "paula": 3,
	"edward": 5, "sterling": 4, "inga": 5, "howard": 5, "roman": 6,
}
const STAFF_CARD_BY_LEVEL := [0, 1, 2, 3, 4]  # средняя визитка обычных сотрудников
const STAFF_CARD_SPREAD := 1      # разброс вокруг средней (плюс-минус)
const CARD_MAX := 6               # больше этого очков у визитки не бывает

# --- Обеды ---
const LUNCH_FROM_LEVEL := 1       # с какого уровня есть обеды
const LUNCH_START := 780          # начало обеда (780 = 13:00)
const LUNCH_END := 900            # конец обеда (900 = 15:00), позже — пропуск
const LUNCH_PUNCTUAL := 45        # столько минут от начала считается «вовремя» для бонуса часов
const LUNCH_MISS_REP := -15       # репутация за пропущенный обед
const LUNCH_SUSPICION := -5       # обед с коллегами снижает подозрения
const LUNCH_CHEAP_COST := 25      # цена простого обеда
const LUNCH_CHEAP_REP := 3        # репутация за простой обед
const LUNCH_GOOD_COST := 90       # цена нормального обеда (только с часами и вовремя)
const LUNCH_GOOD_REP := 12        # репутация за нормальный обед
const LUNCH_WATCH_REP := 5        # бонус статуса за обед вовремя с часами

# --- Магазины: цена каждой ступени (первая бесплатна, она есть со старта) ---
const WATCH_PRICE := 350          # часы
const CARD_PRICES := {            # визитки
	"paper":  [0, 250, 700],      # бумага
	"font":   [0, 220, 600],      # шрифт
	"emboss": [0, 350, 900],      # тиснение
}
const SUIT_PRICES := [0, 450, 1400]  # костюмы
const LOOK_PRICES := {            # внешность
	"hair":    [0, 200, 450],     # причёска
	"glasses": [0, 260, 600],     # очки
	"care":    [0, 220, 500],     # уход
}
const CAR_PRICES := [0, 700, 2200, 5500]   # пешком, «Лада», немец, «Феррари»/«Ламборгини»
const CAR_MORNING_REP := [0, 3, 7, 14]     # репутация каждое утро за машину
const CARD_REP_BONUS := 0.04      # +4% к получаемой репутации за очко визитки
const SUIT_REP_BONUS := 0.10      # +10% за ступень костюма
const LOOK_REP_BONUS := 0.03      # +3% за ступень причёски, очков, ухода

# --- Ночная улица ---
const UNLOCK_LEVEL := {           # с какого уровня открыто место
	"bar": 0, "watch": 1, "cards": 1, "atelier": 1, "barber": 1, "alley": 1, "cars": 2,
}
const BAR_COST := 15              # цена вечера в баре
const BAR_REP := 6                # репутация за бар
const BAR_SUSPICION := -12        # насколько бар снижает подозрения

# --- Подозрения и расправа ---
const SUSPICION_MAX := 100        # на этом значении крутится рулетка
const SUSPICION_DAILY_DECAY := 8  # на сколько спадают подозрения каждое утро
const ALLEY_OTHER_TARGETS := 4    # сколько обычных сотрудников предлагают кроме ключевых
const KILL_BASE := 35             # базовый рост подозрений за расправу
const KILL_PER_PREVIOUS := 6      # добавка за каждую прошлую расправу
const KILL_PER_BAD_REL := 6       # добавка за каждое очко плохих отношений с целью
const KILL_PER_GOOD_REL := 2      # скидка за каждое очко хороших отношений
const KILL_KEY_EXTRA := 8         # ключевого персонажа ищут активнее
const KILL_REP_SHIELD := 15       # наибольшая скидка за репутацию (полная полоса)
const KILL_MIN := 10              # расправа не добавляет меньше этого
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
const SUSPICION_AFTER_NOTHING := 60  # подозрения после исхода «ничего»
const SUSPICION_AFTER_DEMOTE := 40   # подозрения после понижения

# --- Финал ---
const BOSS_TASKS := 4             # после стольких задач за день боссу открывается красное кресло
