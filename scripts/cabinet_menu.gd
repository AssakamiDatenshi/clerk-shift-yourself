extends RefCounted
## The windows of the hero's office: the room, the stations, the assistant, the rent.
## "host" is scripts/cabinet_office.gd; its office holds the open window in "modal".

const Cabinet := preload("res://scripts/cabinet.gd")
const Confirm := preload("res://scripts/cabinet_confirm.gd")
const Dialog := preload("res://scripts/dialog.gd")


## The menu at the hero's desk; a locked office only asks for the rent.
static func open(host: RefCounted) -> void:
	if Cabinet.locked():
		locked_door(host)
	else:
		_main(host)


static func _show(host: RefCounted, title: String, body: String, options: Array,
		on_escape: Callable = Callable()) -> void:
	var window := Dialog.open(host.office, title, body, options)
	Confirm.escape(window, on_escape)
	host.office.modal = window


static func _main(host: RefCounted) -> void:
	var lines: Array = [
		Texts.t("cabinet.size", {"n": Cabinet.level() + 1, "max": Balance.CABINET_SLOTS.size(),
			"used": Cabinet.stations().size(), "slots": Cabinet.slots()}),
		Texts.t("cabinet.rent", {"n": Cabinet.rent(), "days": Balance.CABINET_RENT_DAYS,
			"left": Cabinet.rent_in()}),
		_helper_line()]
	var options: Array = []
	if Cabinet.can_upgrade():
		var next := Cabinet.level() + 1
		options.append({"text": Texts.t("cabinet.upgrade", {"n": Cabinet.upgrade_price(),
				"slots": Balance.CABINET_SLOTS[next], "rent": Cabinet.rent(next)}),
			"enabled": GameState.can_pay(Cabinet.upgrade_price()), "call": _ask_upgrade.bind(host)})
	options.append({"text": Texts.t("cabinet.stations_option", {"used": Cabinet.stations().size(),
		"slots": Cabinet.slots()}), "call": _stations.bind(host)})
	if GameState.level() < Balance.ASSISTANT_FROM_LEVEL:
		options.append({"text": Texts.t("cabinet.helper_later",
			{"position": GameState.position_name(Balance.ASSISTANT_FROM_LEVEL)}), "enabled": false})
	elif Cabinet.hired() and Cabinet.wage_paid_today():
		options.append({"text": Texts.t("cabinet.dismiss"), "call": _ask_dismiss.bind(host)})
	else:
		# also offered to a hired assistant whose wage is still owed today
		var price := Cabinet.hire_price()
		var key := "cabinet.pay_today" if Cabinet.hired() else "cabinet.hire"
		options.append({"text": Texts.t(key, {"n": price, "wage": Balance.ASSISTANT_WAGE}),
			"enabled": GameState.can_pay(price), "call": _ask_hire.bind(host)})
		if Cabinet.hired():
			options.append({"text": Texts.t("cabinet.dismiss"), "call": _ask_dismiss.bind(host)})
	options.append({"text": Texts.t("common.close")})
	_show(host, Texts.t("cabinet.title"), "\n".join(lines), options)


static func _helper_line() -> String:
	if not Cabinet.hired():
		return Texts.t("cabinet.helper.none", {"n": Balance.ASSISTANT_WAGE})
	if GameState.level() < Balance.ASSISTANT_FROM_LEVEL:
		return Texts.t("cabinet.helper.away")
	var key := "working" if Cabinet.wage_paid_today() else "unpaid"
	return Texts.t("cabinet.helper." + key, {"n": Balance.ASSISTANT_WAGE})


static func _ask_upgrade(host: RefCounted) -> void:
	host.office.modal = Confirm.buy(host.office, Texts.t("cabinet.items.upgrade"), Cabinet.upgrade_price(),
		func():
			if Cabinet.upgrade():
				Sound.play("done")
				host.office.hud.toast(Texts.t("cabinet.upgraded"))
			_main(host),
		_main.bind(host))


static func _stations(host: RefCounted) -> void:
	var options: Array = []
	for id in Cabinet.STATIONS:
		var item := Texts.t("cabinet.station." + id)
		if Cabinet.stations().has(id):
			options.append({"text": Texts.t("cabinet.station_owned", {"item": item}), "enabled": false})
			continue
		options.append({"text": Texts.t("cabinet.station_buy", {"item": item, "n": Cabinet.station_price(id)}),
			"enabled": Cabinet.can_install(id), "call": _ask_station.bind(host, id)})
	options.append({"text": Texts.t("common.back"), "call": _main.bind(host)})
	var key := "cabinet.stations_full" if Cabinet.stations().size() >= Cabinet.slots() else "cabinet.stations_text"
	_show(host, Texts.t("cabinet.stations_title"), Texts.t(key, {"used": Cabinet.stations().size(),
		"slots": Cabinet.slots()}), options, _main.bind(host))


static func _ask_station(host: RefCounted, id: String) -> void:
	host.office.modal = Confirm.buy(host.office,
		Texts.t("cabinet.items.station", {"item": Texts.t("cabinet.station." + id)}), Cabinet.station_price(id),
		func():
			if Cabinet.install(id):
				Sound.play("done")
				host.office.hud.toast(Texts.t("cabinet.installed"))
			_stations(host),
		_stations.bind(host))


static func _ask_hire(host: RefCounted) -> void:
	var price := Cabinet.hire_price()
	var key := "cabinet.confirm.hire" if price > 0 else "cabinet.confirm.hire_paid"
	host.office.modal = Confirm.ask(host.office, Texts.t(key, {"n": Balance.ASSISTANT_WAGE}),
		Texts.t("cabinet.confirm.yes_hire"), func():
			if Cabinet.hire():
				Sound.play("done")
				host.sync_assistant()
				host.office.hud.toast(Texts.t("cabinet.hired"))
			_main(host),
		_main.bind(host))


static func _ask_dismiss(host: RefCounted) -> void:
	host.office.modal = Confirm.ask(host.office, Texts.t("cabinet.confirm.dismiss"),
		Texts.t("cabinet.confirm.yes_dismiss"), func():
			Cabinet.dismiss()
			host.sync_assistant()
			host.office.hud.toast(Texts.t("cabinet.dismissed"))
			_main(host),
		_main.bind(host))


## At the shut door (and at the desk of a plan without one): pay the rent to get in.
static func locked_door(host: RefCounted) -> void:
	var price := Cabinet.rent()
	_show(host, Texts.t("cabinet.locked_title"), Texts.t("cabinet.locked_text", {"n": price}), [
		{"text": Texts.t("common.back")},
		{"text": Texts.t("cabinet.pay", {"n": price}), "enabled": GameState.can_pay(price),
			"call": _ask_rent.bind(host)}])


static func _ask_rent(host: RefCounted) -> void:
	host.office.modal = Confirm.ask(host.office, Texts.t("cabinet.confirm.rent", {"n": Cabinet.rent(),
		"days": Balance.CABINET_RENT_DAYS}), Texts.t("cabinet.confirm.yes_pay"), func():
			if Cabinet.pay_rent():
				Sound.play("done")
				host.unlock()
				host.office.hud.toast(Texts.t("cabinet.unlocked")),
		locked_door.bind(host))
