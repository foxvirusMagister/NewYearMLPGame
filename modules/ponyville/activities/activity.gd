extends Control
## One playthrough per instance. The host owns the session and grants rewards.

signal completed
signal note(pitch: int)

const Kitchen := preload("kitchen.gd")
const Picnic := preload("picnic.gd")
const Workshop := preload("workshop.gd")
const BirdhouseWorkshop := preload("../birdhouses/workshop.gd")
const Tiles := preload("tiles.gd")
const Choices := preload("choices.gd")
const Movement := preload("movement.gd")
const Music := preload("music.gd")
const Tea := preload("tea.gd")
const Flight := preload("flight.gd")
const Pie := preload("pie.gd")
const Wind := preload("wind.gd")
const Light := preload("light.gd")
const Constellation := preload("constellation.gd")

const GOALS := {
	&"table": "Собери три ягоды и докати булочку до корзинки.",
	&"twilight_sparkle": "Расставь книги по трём подсказкам.",
	&"spike": "Найди три пары одинаковых печатей.",
	&"pinkie_pie": "Укрась и упакуй два кекса.",
	&"rarity": "Подбери фасон, узор и бант для платья.",
	&"mayor_mare": "Поставь три прилавка и оставь проход к фонтану.",
	&"applejack": "Собери шесть яблок в корзинку.",
	&"big_macintosh": "Сдвинь ящики с дороги и выкати тележку.",
	&"granny_smith": "Повтори рецепт и закрой две баночки.",
	&"babs_seed": "Заплети косу и укрась её бантом.",
	&"starlight_glimmer": "Выслушай друзей и пригласи их на встречу.",
	&"apple_bloom": "Выбери чертёж, собери, раскрась и укрась скворечник.",
	&"sweetie_belle": "Сочини и сыграй четыре такта.",
	&"diamond_tiara": "Подбери каждому дело по душе.",
	&"snails": "Поймай пять мячей по их теням.",
	&"fluttershy": "Устрой трёх зверят на ночлег.",
	&"zecora": "Найди три листа и чашку для чая.",
	&"maud_pie": "Коснись трёх камней у воды.",
	&"discord": "Разлей три сорта чая по разным чашкам.",
	&"rainbow_dash": "Проложи радужный путь через пять колец.",
	&"spitfire": "Придумай манёвр, который звено повторит дважды.",
	&"soarin": "Подели два пирога так, чтобы всем досталось поровну ягод.",
	&"fleetfoot": "Распутай пути двух бумажных самолётиков.",
	&"petunia_petals": "Верни три цвета старой афише.",
	&"derpy": "Соедини станцию и три почтовых ящика.",
	&"daisy": "Собери букет и поставь его в вазу.",
	&"daring_do": "Найди две метки и выбери подпись к находке.",
	&"sunset_shimmer": "Закончи зеркальный узор витража.",
	&"flash_sentry": "Проводи трёх гостей к нужным дверям.",
	&"sombra": "Освети три кристалла одним лучом.",
	&"nightmare_moon": "Восстанови два созвездия по памяти.",
	&"chrysalis": "Найди три отличия в двух витринах.",
}

var pattern := 0
var _host: StringName


static func goal(id: StringName) -> String:
	return GOALS.get(id, "")


func setup(host_id: StringName) -> void:
	_host = host_id


func _ready() -> void:
	if not GOALS.has(_host):
		push_error("Missing activity for " + str(_host))
		return
	resized.connect(_fit)
	_fit()
	var board: Control
	match _host:
		&"table":
			board = Picnic.new()
		&"pinkie_pie":
			board = Kitchen.new()
		&"rarity", &"babs_seed", &"daisy":
			board = Workshop.new()
		&"apple_bloom":
			board = BirdhouseWorkshop.new()
		&"mayor_mare", &"big_macintosh", &"derpy", &"spike", &"chrysalis", &"twilight_sparkle":
			board = Tiles.new()
		&"applejack", &"snails", &"rainbow_dash", &"sunset_shimmer":
			board = Movement.new()
		&"maud_pie", &"sweetie_belle", &"granny_smith":
			board = Music.new()
		&"discord":
			board = Tea.new()
		&"spitfire":
			board = Flight.new()
		&"soarin":
			board = Pie.new()
		&"fleetfoot":
			board = Wind.new()
		&"sombra":
			board = Light.new()
		&"nightmare_moon":
			board = Constellation.new()
		_:
			board = Choices.new()
	board.host = _host
	board.size = %Stage.size
	board.hint = %Hint
	board.progress = %Progress
	board.note.connect(note.emit)
	board.solved.connect(_finish)
	%Stage.add_child(board)
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _finish(design: int) -> void:
	pattern = design
	completed.emit()


func reward_saved() -> void:
	var board := %Stage.get_child(0)
	if board.has_method("celebrate"):
		board.celebrate()


func _fit() -> void:
	var factor := minf(1.0, minf(size.x / %Paper.size.x, size.y / %Paper.size.y))
	%Paper.scale = Vector2.ONE * factor
	%Paper.position = ((size - %Paper.size * factor) / 2.0).round()
