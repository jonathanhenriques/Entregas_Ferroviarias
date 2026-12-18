extends RefCounted

const Campaign = preload("res://game/campaign/campaign_state.gd")
const Settings = preload("res://game/settings/settings_store.gd")
const UiFactory = preload("res://game/ui/ui_factory.gd")
const Records = preload("res://game/campaign/record_book.gd")

## Dados e ações recebidos ao montar uma tela. Nenhuma tela procura o controlador.
var campaign: Campaign
var settings: Settings
var ui: UiFactory
var actions: Dictionary = {}
var travelling: bool = false
var selection: Vector2i = Vector2i.ZERO
var return_choice: bool = false
var toast_text: String = ""
var toast_bad: bool = false
var can_continue: bool = false
var extra: String = ""
var records: Records
var setup_mode: String = "easy"
var setup_seed: int = 770


func invoke(action: String, arguments: Array = []) -> void:
	var handler: Callable = actions.get(action, Callable())
	assert(handler.is_valid(), "Ação da tela não configurada: " + action)
	if handler.is_valid():
		handler.callv(arguments)


func callback(action: String, arguments: Array = []) -> Callable:
	return func(): invoke(action, arguments)
