@tool
## Created by: Vishwanath Mishra
class_name TaggedText
extends Label

signal OnTextUpdated(NewText : String)
signal OnLanguageChanged(NewLanguage : int, LanguageCode : String)

const Type : String = "text"
const AUTHOR : String = "Vishwanath Mishra"

enum Language {
	ENGLISH,
	HINDI,
	BENGALI,
	MARATHI,
	TAMIL,
	TELUGU,
	GUJARATI,
	PUNJABI,
	KANNADA,
	MALAYALAM,
	URDU,
	SPANISH,
	FRENCH,
	GERMAN,
	PORTUGUESE,
	ARABIC,
	JAPANESE,
	KOREAN,
	CHINESE,
	RUSSIAN,
}

const LANGUAGE_CODES : Dictionary = {
	Language.ENGLISH: "en",
	Language.HINDI: "hi",
	Language.BENGALI: "bn",
	Language.MARATHI: "mr",
	Language.TAMIL: "ta",
	Language.TELUGU: "te",
	Language.GUJARATI: "gu",
	Language.PUNJABI: "pa",
	Language.KANNADA: "kn",
	Language.MALAYALAM: "ml",
	Language.URDU: "ur",
	Language.SPANISH: "es",
	Language.FRENCH: "fr",
	Language.GERMAN: "de",
	Language.PORTUGUESE: "pt",
	Language.ARABIC: "ar",
	Language.JAPANESE: "ja",
	Language.KOREAN: "ko",
	Language.CHINESE: "zh-CN",
	Language.RUSSIAN: "ru",
}

const LANGUAGE_NAMES : Dictionary = {
	Language.ENGLISH: "English",
	Language.HINDI: "Hindi",
	Language.BENGALI: "Bengali",
	Language.MARATHI: "Marathi",
	Language.TAMIL: "Tamil",
	Language.TELUGU: "Telugu",
	Language.GUJARATI: "Gujarati",
	Language.PUNJABI: "Punjabi",
	Language.KANNADA: "Kannada",
	Language.MALAYALAM: "Malayalam",
	Language.URDU: "Urdu",
	Language.SPANISH: "Spanish",
	Language.FRENCH: "French",
	Language.GERMAN: "German",
	Language.PORTUGUESE: "Portuguese",
	Language.ARABIC: "Arabic",
	Language.JAPANESE: "Japanese",
	Language.KOREAN: "Korean",
	Language.CHINESE: "Chinese",
	Language.RUSSIAN: "Russian",
}

# Built-in offline phrase & keyword dictionary (longest phrases matched first).
const OFFLINE_PHRASES : Dictionary = {
	"en": {},
	"hi": {
		"ANDERSON-TENDULKAR TROPHY": "एंडरसन-तेंदुलकर ट्रॉफी",
		"ANDERSON TENDULKAR TROPHY": "एंडरसन-तेंदुलकर ट्रॉफी",
		"BORDER-GAVASKAR TROPHY": "बॉर्डर-गावस्कर ट्रॉफी",
		"BORDER GAVASKAR TROPHY": "बॉर्डर-गावस्कर ट्रॉफी",
		"PLAYER OF THE MATCH": "प्लेयर ऑफ द मैच",
		"MAN OF THE MATCH": "मैन ऑफ द मैच",
		"PLAYER OF THE SERIES": "प्लेयर ऑफ द सीरीज़",
		"T20 WORLD CUP": "टी20 विश्व कप",
		"CHAMPIONS TROPHY": "चैंपियंस ट्रॉफी",
		"REQUIRED RUN RATE": "आवश्यक रन रेट",
		"CURRENT RUN RATE": "वर्तमान रन रेट",
		"BATTING CARD": "बैटिंग कार्ड",
		"BOWLING CARD": "बॉलिंग कार्ड",
		"THIRD UMPIRE": "तीसरा अंपायर",
		"SEMI FINAL": "सेमीफाइनल",
		"QUARTER FINAL": "क्वार्टर फाइनल",
		"WORLD CUP": "विश्व कप",
		"ASIA CUP": "एशिया कप",
		"RUN RATE": "रन रेट",
		"STRIKE RATE": "स्ट्राइक रेट",
		"NOT OUT": "नाबाद",
		"WON BY": "से जीता",
		"NO RESULT": "कोई परिणाम नहीं",
		"RUN OUT": "रन आउट",
		"SOUTH AFRICA": "दक्षिण अफ्रीका",
		"NEW ZEALAND": "न्यूज़ीलैंड",
		"SRI LANKA": "श्रीलंका",
		"WEST INDIES": "वेस्टइंडीज़",
		"ANDERSON": "एंडरसन",
		"TENDULKAR": "तेंदुलकर",
		"BORDER": "बॉर्डर",
		"GAVASKAR": "गावस्कर",
		"TROPHY": "ट्रॉफी",
		"MATCH": "मैच",
		"SERIES": "सीरीज़",
		"TOURNAMENT": "टूर्नामेंट",
		"CHAMPIONSHIP": "चैंपियनशिप",
		"QUALIFIER": "क्वालिफायर",
		"ELIMINATOR": "एलिमिनेटर",
		"FINAL": "फाइनल",
		"TEST": "टेस्ट",
		"LIVE": "लाइव",
		"SCORECARD": "स्कोरकार्ड",
		"SCORE": "स्कोर",
		"WICKETS": "विकेट",
		"WICKET": "विकेट",
		"OVERS": "ओवर",
		"OVER": "ओवर",
		"RUNS": "रन",
		"RUN": "रन",
		"BALLS": "गेंदें",
		"BALL": "गेंद",
		"TARGET": "लक्ष्य",
		"INNINGS": "पारी",
		"EXTRAS": "अतिरिक्त",
		"TOTAL": "कुल",
		"BOUNDARY": "बाउंड्री",
		"FOURS": "चौके",
		"FOUR": "चौका",
		"SIXES": "छक्के",
		"SIX": "छक्का",
		"OUT": "आउट",
		"WON": "जीता",
		"WIN": "जीत",
		"LOST": "हारा",
		"DRAW": "ड्रॉ",
		"TIED": "टाई",
		"TOSS": "टॉस",
		"BATTING": "बल्लेबाज़ी",
		"BOWLING": "गेंदबाज़ी",
		"CAPTAIN": "कप्तान",
		"PARTNERSHIP": "साझेदारी",
		"POWERPLAY": "पावरप्ले",
		"ECONOMY": "इकॉनमी",
		"MAIDEN": "मेडन",
		"UMPIRE": "अंपायर",
		"CATCH": "कैच",
		"BOWLED": "बोल्ड",
		"STUMPED": "स्टंप आउट",
		"DAY": "दिन",
		"SESSION": "सत्र",
		"LUNCH": "लंच",
		"TEA": "टी",
		"DRINKS": "ड्रिंक्स",
		"STUMPS": "स्टंप्स",
		"STADIUM": "स्टेडियम",
		"VENUE": "स्थान",
		"SUMMARY": "सारांश",
		"HIGHLIGHTS": "मुख्य अंश",
		"RESULT": "परिणाम",
		"UPCOMING": "आगामी",
		"TEAM": "टीम",
		"VS": "बनाम",
		"INDIA": "भारत",
		"ENGLAND": "इंग्लैंड",
		"AUSTRALIA": "ऑस्ट्रेलिया",
		"PAKISTAN": "पाकिस्तान",
		"BANGLADESH": "बांग्लादेश",
		"AFGHANISTAN": "अफगानिस्तान",
		"IRELAND": "आयरलैंड",
		"ZIMBABWE": "ज़िम्बाब्वे",
		"NEPAL": "नेपाल",
		"NOTHING": "कुछ नहीं",
	},
	"bn": {
		"ANDERSON-TENDULKAR TROPHY": "অ্যান্ডারসন-তেন্ডুলকার ট্রফি",
		"BORDER-GAVASKAR TROPHY": "বর্ডার-গাভাস্কার ট্রফি",
		"PLAYER OF THE MATCH": "ম্যাচ সেরা",
		"NOT OUT": "অপরাজিত",
		"ANDERSON": "অ্যান্ডারসন",
		"TENDULKAR": "তেন্ডুলকার",
		"TROPHY": "ট্রফি",
		"MATCH": "ম্যাচ",
		"SERIES": "সিরিজ",
		"LIVE": "লাইভ",
		"SCORE": "স্কোর",
		"RUNS": "রান",
		"WICKETS": "উইকেট",
		"OVERS": "ওভার",
		"TARGET": "লক্ষ্য",
		"INNINGS": "ইনিংস",
		"TOTAL": "মোট",
		"FINAL": "ফাইনাল",
		"TEAM": "দল",
		"VS": "বনাম",
		"INDIA": "ভারত",
		"ENGLAND": "ইংল্যান্ড",
		"AUSTRALIA": "অস্ট্রেলিয়া",
		"BANGLADESH": "বাংলাদেশ",
		"NOTHING": "কিছু না",
	},
	"mr": {
		"ANDERSON-TENDULKAR TROPHY": "अँडरसन-तेंडुलकर ट्रॉफी",
		"BORDER-GAVASKAR TROPHY": "बॉर्डर-गावस्कर ट्रॉफी",
		"PLAYER OF THE MATCH": "सामनावीर",
		"NOT OUT": "नाबाद",
		"ANDERSON": "अँडरसन",
		"TENDULKAR": "तेंडुलकर",
		"TROPHY": "ट्रॉफी",
		"MATCH": "सामना",
		"SERIES": "मालिका",
		"LIVE": "थेट",
		"SCORE": "धावसंख्या",
		"RUNS": "धावा",
		"WICKETS": "गडी",
		"OVERS": "षटके",
		"TARGET": "लक्ष्य",
		"INNINGS": "डाव",
		"TOTAL": "एकूण",
		"FINAL": "अंतिम सामना",
		"TEAM": "संघ",
		"VS": "विरुद्ध",
		"INDIA": "भारत",
		"ENGLAND": "इंग्लंड",
		"AUSTRALIA": "ऑस्ट्रेलिया",
		"NOTHING": "काहीही नाही",
	},
	"ta": {
		"ANDERSON-TENDULKAR TROPHY": "ஆண்டர்சன்-டெண்டுல்கர் கோப்பை",
		"BORDER-GAVASKAR TROPHY": "பார்டர்-கவாஸ்கர் கோப்பை",
		"PLAYER OF THE MATCH": "ஆட்ட நாயகன்",
		"NOT OUT": "ஆட்டமிழக்காமல்",
		"ANDERSON": "ஆண்டர்சன்",
		"TENDULKAR": "டெண்டுல்கர்",
		"TROPHY": "கோப்பை",
		"MATCH": "போட்டி",
		"SERIES": "தொடர்",
		"LIVE": "நேரலை",
		"SCORE": "ஸ்கோர்",
		"RUNS": "ரன்கள்",
		"WICKETS": "விக்கெட்டுகள்",
		"OVERS": "ஓவர்கள்",
		"TARGET": "இலக்கு",
		"INNINGS": "இன்னிங்ஸ்",
		"TOTAL": "மொத்தம்",
		"FINAL": "இறுதிப் போட்டி",
		"TEAM": "அணி",
		"VS": "எதிர்",
		"INDIA": "இந்தியா",
		"ENGLAND": "இங்கிலாந்து",
		"AUSTRALIA": "ஆஸ்திரேலியா",
		"NOTHING": "ஒன்றுமில்லை",
	},
	"te": {
		"ANDERSON-TENDULKAR TROPHY": "ఆండర్సన్-టెండూల్కర్ ట్రోఫీ",
		"PLAYER OF THE MATCH": "ప్లేయర్ ఆఫ్ ది మ్యాచ్",
		"NOT OUT": "నాటౌట్",
		"TROPHY": "ట్రోఫీ",
		"MATCH": "మ్యాచ్",
		"SERIES": "సిరీస్",
		"LIVE": "లైవ్",
		"SCORE": "స్కోరు",
		"RUNS": "పరుగులు",
		"WICKETS": "వికెట్లు",
		"OVERS": "ఓవర్లు",
		"TARGET": "లక్ష్యం",
		"TOTAL": "మొత్తం",
		"FINAL": "ఫైనల్",
		"TEAM": "జట్టు",
		"VS": "వర్సెస్",
		"INDIA": "భారత్",
		"ENGLAND": "ఇంగ్లాండ్",
		"NOTHING": "ఏమీ లేదు",
	},
	"gu": {
		"ANDERSON-TENDULKAR TROPHY": "એન્ડરસન-તેંડુલકર ટ્રોફી",
		"PLAYER OF THE MATCH": "પ્લેયર ઓફ ધ મેચ",
		"TROPHY": "ટ્રોફી",
		"MATCH": "મેચ",
		"SERIES": "શ્રેણી",
		"LIVE": "લાઇવ",
		"SCORE": "સ્કોર",
		"RUNS": "રન",
		"WICKETS": "વિકેટ",
		"OVERS": "ઓવર",
		"TARGET": "લક્ષ્ય",
		"TOTAL": "કુલ",
		"FINAL": "ફાઇનલ",
		"TEAM": "ટીમ",
		"VS": "વિરુદ્ધ",
		"INDIA": "ભારત",
		"ENGLAND": "ઇંગ્લેન્ડ",
		"NOTHING": "કંઈ નહીં",
	},
	"pa": {
		"ANDERSON-TENDULKAR TROPHY": "ਐਂਡਰਸਨ-ਤੇਂਦੁਲਕਰ ਟਰਾਫੀ",
		"TROPHY": "ਟਰਾਫੀ",
		"MATCH": "ਮੈਚ",
		"SERIES": "ਲੜੀ",
		"LIVE": "ਲਾਈਵ",
		"SCORE": "ਸਕੋਰ",
		"RUNS": "ਦੌੜਾਂ",
		"WICKETS": "ਵਿਕਟਾਂ",
		"OVERS": "ਓਵਰ",
		"TARGET": "ਟੀਚਾ",
		"TOTAL": "ਕੁੱਲ",
		"FINAL": "ਫਾਈਨਲ",
		"TEAM": "ਟੀਮ",
		"VS": "ਬਨਾਮ",
		"INDIA": "ਭਾਰਤ",
		"ENGLAND": "ਇੰਗਲੈਂਡ",
		"NOTHING": "ਕੁਝ ਨਹੀਂ",
	},
	"kn": {
		"ANDERSON-TENDULKAR TROPHY": "ಆಂಡರ್ಸನ್-ತೆಂಡೂಲ್ಕರ್ ಟ್ರೋಫಿ",
		"TROPHY": "ಟ್ರೋಫಿ",
		"MATCH": "ಪಂದ್ಯ",
		"LIVE": "ಲೈವ್",
		"SCORE": "ಸ್ಕೋರ್",
		"RUNS": "ರನ್",
		"WICKETS": "ವಿಕೆಟ್",
		"OVERS": "ಓವರ್",
		"TEAM": "ತಂಡ",
		"INDIA": "ಭಾರತ",
		"ENGLAND": "ಇಂಗ್ಲೆಂಡ್",
	},
	"ml": {
		"ANDERSON-TENDULKAR TROPHY": "ആൻഡേഴ്സൺ-ടെണ്ടുൽക്കർ ട്രോഫി",
		"TROPHY": "ട്രോഫി",
		"MATCH": "മത്സരം",
		"LIVE": "ലൈവ്",
		"SCORE": "സ്കോർ",
		"RUNS": "റൺസ്",
		"WICKETS": "വിക്കറ്റുകൾ",
		"OVERS": "ഓവറുകൾ",
		"TEAM": "ടീം",
		"INDIA": "ഇന്ത്യ",
		"ENGLAND": "ഇംഗ്ലണ്ട്",
	},
	"ur": {
		"ANDERSON-TENDULKAR TROPHY": "اینڈرسن-ٹنڈولکر ٹرافی",
		"TROPHY": "ٹرافی",
		"MATCH": "میچ",
		"SERIES": "سیریز",
		"LIVE": "لائیو",
		"SCORE": "اسکور",
		"RUNS": "رنز",
		"WICKETS": "وکٹیں",
		"OVERS": "اوورز",
		"TARGET": "ہدف",
		"FINAL": "فائنل",
		"TEAM": "ٹیم",
		"VS": "بمقابلہ",
		"INDIA": "بھارت",
		"ENGLAND": "انگلینڈ",
		"PAKISTAN": "پاکستان",
	},
	"es": {
		"ANDERSON-TENDULKAR TROPHY": "TROFEO ANDERSON-TENDULKAR",
		"BORDER-GAVASKAR TROPHY": "TROFEO BORDER-GAVASKAR",
		"PLAYER OF THE MATCH": "JUGADOR DEL PARTIDO",
		"WORLD CUP": "COPA DEL MUNDO",
		"TROPHY": "TROFEO",
		"MATCH": "PARTIDO",
		"SERIES": "SERIE",
		"LIVE": "EN VIVO",
		"SCORE": "MARCADOR",
		"RUNS": "CARRERAS",
		"WICKETS": "WICKETS",
		"OVERS": "OVERS",
		"TARGET": "OBJETIVO",
		"TOTAL": "TOTAL",
		"FINAL": "FINAL",
		"TEAM": "EQUIPO",
		"VS": "VS",
		"INDIA": "INDIA",
		"ENGLAND": "INGLATERRA",
		"AUSTRALIA": "AUSTRALIA",
		"NOTHING": "Nada",
	},
	"fr": {
		"ANDERSON-TENDULKAR TROPHY": "TROPHÉE ANDERSON-TENDULKAR",
		"BORDER-GAVASKAR TROPHY": "TROPHÉE BORDER-GAVASKAR",
		"PLAYER OF THE MATCH": "JOUEUR DU MATCH",
		"WORLD CUP": "COUPE DU MONDE",
		"TROPHY": "TROPHÉE",
		"MATCH": "MATCH",
		"SERIES": "SÉRIE",
		"LIVE": "EN DIRECT",
		"SCORE": "SCORE",
		"RUNS": "POINTS",
		"TARGET": "CIBLE",
		"TOTAL": "TOTAL",
		"FINAL": "FINALE",
		"TEAM": "ÉQUIPE",
		"VS": "CONTRE",
		"INDIA": "INDE",
		"ENGLAND": "ANGLETERRE",
		"AUSTRALIA": "AUSTRALIE",
		"NOTHING": "Rien",
	},
	"de": {
		"ANDERSON-TENDULKAR TROPHY": "ANDERSON-TENDULKAR-TROPHÄE",
		"PLAYER OF THE MATCH": "SPIELER DES SPIELS",
		"WORLD CUP": "WELTMEISTERSCHAFT",
		"TROPHY": "TROPHÄE",
		"MATCH": "SPIEL",
		"SERIES": "SERIE",
		"LIVE": "LIVE",
		"SCORE": "SPIELSTAND",
		"TARGET": "ZIEL",
		"TOTAL": "GESAMT",
		"FINAL": "FINALE",
		"TEAM": "TEAM",
		"VS": "GEGEN",
		"INDIA": "INDIEN",
		"ENGLAND": "ENGLAND",
		"AUSTRALIA": "AUSTRALIEN",
		"NOTHING": "Nichts",
	},
	"pt": {
		"ANDERSON-TENDULKAR TROPHY": "TROFÉU ANDERSON-TENDULKAR",
		"PLAYER OF THE MATCH": "JOGADOR DA PARTIDA",
		"TROPHY": "TROFÉU",
		"MATCH": "PARTIDA",
		"SERIES": "SÉRIE",
		"LIVE": "AO VIVO",
		"SCORE": "PLACAR",
		"TARGET": "ALVO",
		"TOTAL": "TOTAL",
		"FINAL": "FINAL",
		"TEAM": "EQUIPE",
		"INDIA": "ÍNDIA",
		"ENGLAND": "INGLATERRA",
		"NOTHING": "Nada",
	},
	"ar": {
		"ANDERSON-TENDULKAR TROPHY": "كأس أندرسون-تيندولكار",
		"PLAYER OF THE MATCH": "رجل المباراة",
		"TROPHY": "كأس",
		"MATCH": "مباراة",
		"SERIES": "سلسلة",
		"LIVE": "مباشر",
		"SCORE": "النتيجة",
		"TARGET": "الهدف",
		"TOTAL": "المجموع",
		"FINAL": "النهائي",
		"TEAM": "فريق",
		"VS": "ضد",
		"INDIA": "الهند",
		"ENGLAND": "إنجلترا",
		"NOTHING": "لا شيء",
	},
	"ja": {
		"ANDERSON-TENDULKAR TROPHY": "アンダーソン＝テンドゥルカール・トロフィー",
		"PLAYER OF THE MATCH": "プレイヤー・オブ・ザ・マッチ",
		"TROPHY": "トロフィー",
		"MATCH": "試合",
		"SERIES": "シリーズ",
		"LIVE": "ライブ",
		"SCORE": "スコア",
		"RUNS": "ラン",
		"TARGET": "目標",
		"TOTAL": "合計",
		"FINAL": "決勝",
		"TEAM": "チーム",
		"INDIA": "インド",
		"ENGLAND": "イングランド",
		"NOTHING": "なし",
	},
	"ko": {
		"ANDERSON-TENDULKAR TROPHY": "앤더슨-텐둘카르 트로피",
		"TROPHY": "트로피",
		"MATCH": "경기",
		"SERIES": "시리즈",
		"LIVE": "라이브",
		"SCORE": "점수",
		"TARGET": "목표",
		"TOTAL": "합계",
		"FINAL": "결승",
		"TEAM": "팀",
		"INDIA": "인도",
		"ENGLAND": "잉글랜드",
		"NOTHING": "없음",
	},
	"zh-CN": {
		"ANDERSON-TENDULKAR TROPHY": "安德森-滕杜尔卡奖杯",
		"TROPHY": "奖杯",
		"MATCH": "比赛",
		"SERIES": "系列赛",
		"LIVE": "直播",
		"SCORE": "比分",
		"RUNS": "得分",
		"TARGET": "目标",
		"TOTAL": "总计",
		"FINAL": "决赛",
		"TEAM": "球队",
		"VS": "对阵",
		"INDIA": "印度",
		"ENGLAND": "英格兰",
		"NOTHING": "无",
	},
	"ru": {
		"ANDERSON-TENDULKAR TROPHY": "ТРОФЕЙ АНДЕРСОНА-ТЕНДУЛКАРА",
		"TROPHY": "ТРОФЕЙ",
		"MATCH": "МАТЧ",
		"SERIES": "СЕРИЯ",
		"LIVE": "ПРЯМОЙ ЭФИР",
		"SCORE": "СЧЁТ",
		"TARGET": "ЦЕЛЬ",
		"TOTAL": "ИТОГО",
		"FINAL": "ФИНАЛ",
		"TEAM": "КОМАНДА",
		"VS": "ПРОТИВ",
		"INDIA": "ИНДИЯ",
		"ENGLAND": "АНГЛИЯ",
		"NOTHING": "Ничего",
	},
}

static var _registered_instances : Array = []
static var _global_language : int = -1
static var _shared_auto_cache : Dictionary = {}
static var _fallback_system_font : SystemFont = null

@export var Tag : String = "NONE"
@export var UseMaxWidth : bool = false:
	set(newUseMaxWidth):
		UseMaxWidth = newUseMaxWidth
		_handle_max_width(MaxWidth)

@export var MaxWidth : float = 350:
	set = _handle_max_width

@export_category("Language Settings")
## Just pick a language here — updates immediately in Editor and at Runtime.
@export var CurrentLanguage : Language = Language.ENGLISH:
	set(new_language):
		if CurrentLanguage == new_language:
			return
		CurrentLanguage = new_language
		_apply_language()
		OnLanguageChanged.emit(CurrentLanguage, _get_language_code(CurrentLanguage))

## Optional custom translations per language, e.g. {"Hindi": "...", "Spanish": "..."} or {"hi": "..."}.
@export var Translations : Dictionary = {}:
	set(new_translations):
		Translations = new_translations
		_apply_language()

# could have used @export_multiline for multiline export
@export var CustomText : String = "Nothing":
	set(newText):
		CustomText = newText
		_runtime_source_text = ""
		_apply_language()

## Below both setters are just here to make sure that the functionality is visible in editor also.
@export var IsSlave : bool = false:
	set(newSlave):
		IsSlave = newSlave
		#Current parent text could be null
		if ParentText:
			ParentText.OnTextUpdated.disconnect(SlaveTextUpdate)
			ParentText.OnTextUpdated.connect(SlaveTextUpdate)

@export var ParentText : TaggedText:
	set(newParentText):
		#Old parentText could be null
		if ParentText:
			ParentText.OnTextUpdated.disconnect(SlaveTextUpdate)
		ParentText = newParentText
		if ParentText: ## Incoming new parent text is not null
			ParentText.OnTextUpdated.connect(SlaveTextUpdate)

@export_category("TeamData")
@export var Team : GTypes.Teams = GTypes.Teams.TeamA :
	set(new_team):
		Team = new_team
		_handle_color(GTypes.DebugDefaultTeams.get(Team))
@export var ColorProfile : GTypes.ColorTypes = GTypes.ColorTypes.NONE :
	set(new_type):
		ColorProfile = new_type
		_handle_color(GTypes.DebugDefaultTeams.get(Team))

@export_category("Timer Settings")
@export var IsTimer : bool = false

@export_category("Author")
@export var CreatedBy : String = AUTHOR

var _runtime_source_text : String = ""
var _is_applying_language : bool = false
var _original_font : Font = null
var _has_captured_original_font : bool = false
var _http_request : HTTPRequest = null
var _pending_request_key : String = ""


func _enter_tree() -> void:
	if not _registered_instances.has(self):
		_registered_instances.append(self)

	if not Engine.is_editor_hint():
		return
	if not get("label_settings"):
		set("label_settings", LabelSettings.new())


func _exit_tree() -> void:
	_registered_instances.erase(self)
	if _http_request and is_instance_valid(_http_request):
		_http_request.queue_free()
		_http_request = null


func _validate_property(property: Dictionary):
	# Check if the property name is "text"
	if property.name == "text":
		# Hide it from the Inspector while keeping it saved in the scene
		property.usage = PROPERTY_USAGE_NO_EDITOR
	elif property.name == "CreatedBy":
		property.usage = PROPERTY_USAGE_DEFAULT | PROPERTY_USAGE_READ_ONLY


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	_capture_original_font()

	if _global_language != -1:
		CurrentLanguage = _global_language as Language

	if IsTimer:
		TimerManager.register_label(self)
		return

	if IsSlave:
		if not ParentText:
			return
		if ParentText.ParentText == self:
			print("Circular relationship detected!! ABORT ABORT ABORT : ", self.get_path())
			return
		#Although this connection is made, we still need to make sure that both texts are same, hence next line.
		ParentText.OnTextUpdated.connect(SlaveTextUpdate)
		text = ParentText.text
		return

	# If CustomText is still default ("Nothing") but scene has text, preserve it as English source.
	if (CustomText == "Nothing" or CustomText.is_empty()) and not text.is_empty() and text != "Nothing":
		CustomText = text
	else:
		_apply_language()

	if Tag == "NONE":
		return

	if Engine.is_editor_hint():
		return

	var SceneName : String = owner.scene_file_path.get_file().get_basename()
	if SceneName == "BattingCard" : print(SceneName, " : ", Tag)
	if not EventManager.Tags.has(SceneName):
		EventManager.Tags[SceneName] = {
			"tags" : {}
		}
	EventManager.Tags[SceneName]["tags"][Tag] = {
		"type" : Type,
		"object" : self
	}


func SlaveTextUpdate(NewText : String):
	_is_applying_language = true
	text = NewText
	_is_applying_language = false
	_ensure_font_supports_text(NewText)
	_handle_max_width(MaxWidth)


func _set(property: StringName, value: Variant) -> bool:
	if property == "text":
		if _is_applying_language or IsSlave:
			OnTextUpdated.emit(value)
			if text == value:
				return true
			text = value
			_handle_max_width(MaxWidth)
			_queue_parent_container_sort()
			return true

		# External update (e.g. EventManager): treat incoming string as source text and translate it.
		var incoming := str(value)
		_runtime_source_text = incoming
		var resolved := _resolve_translation(incoming, CurrentLanguage)
		_ensure_font_supports_text(resolved)
		OnTextUpdated.emit(resolved)
		if text != resolved:
			text = resolved
		_handle_max_width(MaxWidth)
		_queue_parent_container_sort()
		return true
	return false


func _queue_parent_container_sort() -> void:
	#If the parent of a tagged text is a container, its queue_sort function will get called as
	#soon as new text is arrived. It seems to somehow fix the issue of overlapping of multiple
	#elements existing in the container
	if get_parent() and get_parent().has_method("queue_sort"):
		get_parent().call_deferred("queue_sort")


func _handle_max_width(new_max_width : float):
	if not UseMaxWidth : return
	MaxWidth = new_max_width
	#Setting it to zero makes the size to reach minimum to the text
	self.size.x = 0.0
	if self.size.x > MaxWidth:
		#self.label_settings.font_size =
		self.scale.x = (1/(self.size.x/MaxWidth))
		#self.scale.y = (1/(self.size.x/MaxWidth))
	else:
		self.scale.x = 1.0
		self.scale.y = 1.0
		self.size.x = MaxWidth


## TeamName to be String
func _handle_color(TeamName) -> void :
	if ColorProfile == GTypes.ColorTypes.NONE:
		return

	var this_label_settings : LabelSettings = get("label_settings")

	if TeamName == null:
		print(GTypes.Teams.keys()[Team], " is not available for debug.")
		return

	this_label_settings.font_color = GTypes.PER_TEAM_DATA.get(TeamName).get("Colors").get(ColorProfile)
	print(name, " color updated")


# ------------------------------------------------------------------------------
# Simple Multi-Language API
# ------------------------------------------------------------------------------

## Change language on this single label using TaggedText.Language enum.
func change_language(lang : Language) -> void:
	CurrentLanguage = lang


## Change language on this single label using code ("hi", "en", "es") or name ("Hindi").
func change_language_by_code(code_or_name : String) -> bool:
	var lang := _parse_language(code_or_name)
	if lang == -1:
		return false
	CurrentLanguage = lang as Language
	return true


## Set text dynamically from code and automatically translate into the active language.
func set_source_text(new_text : String) -> void:
	_runtime_source_text = new_text
	_apply_language()


## Add or update a custom translation on this label.
func set_language_translation(code_or_name : String, translated_text : String) -> void:
	Translations[code_or_name] = translated_text
	_apply_language()


## Change language for ALL TaggedText labels at once.
static func change_all_languages(lang : Language) -> void:
	set_global_language(lang)


## Alias for change_all_languages.
static func set_global_language(lang : Language) -> void:
	_global_language = lang
	for node in _registered_instances:
		if is_instance_valid(node):
			node.CurrentLanguage = lang


## Change language for ALL TaggedText labels using code ("hi", "en") or name ("Hindi").
static func set_global_language_by_code(code_or_name : String) -> bool:
	var lang := _parse_language(code_or_name)
	if lang == -1:
		return false
	set_global_language(lang as Language)
	return true


static func get_global_language() -> int:
	return _global_language


static func get_supported_languages() -> Array[String]:
	var list : Array[String] = []
	for lang in Language.values():
		list.append(LANGUAGE_NAMES[lang])
	return list


static func _get_language_code(lang : int) -> String:
	return LANGUAGE_CODES.get(lang, "en")


static func _get_language_name(lang : int) -> String:
	return LANGUAGE_NAMES.get(lang, "English")


static func _parse_language(code_or_name : String) -> int:
	var normalized := code_or_name.strip_edges().to_lower()
	for lang in LANGUAGE_CODES:
		if str(LANGUAGE_CODES[lang]).to_lower() == normalized:
			return lang
	for lang in LANGUAGE_NAMES:
		if str(LANGUAGE_NAMES[lang]).to_lower() == normalized:
			return lang
	return -1


# ------------------------------------------------------------------------------
# Internal Translation & Font Handling
# ------------------------------------------------------------------------------

func _get_effective_source_text() -> String:
	if not _runtime_source_text.is_empty():
		return _runtime_source_text
	if CustomText != "Nothing" and not CustomText.is_empty():
		return CustomText
	# Fallback for existing scenes where text was set directly before CustomText was populated.
	if not text.is_empty() and text != "Nothing":
		_runtime_source_text = text
		return text
	return CustomText


func _apply_language() -> void:
	if IsSlave or IsTimer:
		return
	var source := _get_effective_source_text()
	var lang_code := _get_language_code(CurrentLanguage)
	set("language", lang_code.replace("-", "_"))
	var resolved := _resolve_translation(source, CurrentLanguage)
	_ensure_font_supports_text(resolved)
	_set_displayed_text(resolved)


func _set_displayed_text(new_value : String) -> void:
	_is_applying_language = true
	self.text = new_value
	_is_applying_language = false
	_handle_max_width(MaxWidth)
	_queue_parent_container_sort()


func _capture_original_font() -> void:
	if _has_captured_original_font:
		return
	var ls : LabelSettings = get("label_settings")
	if ls:
		_original_font = ls.font
		_has_captured_original_font = true


func _get_fallback_system_font() -> SystemFont:
	if _fallback_system_font == null:
		_fallback_system_font = SystemFont.new()
		_fallback_system_font.font_names = PackedStringArray([
			"Nirmala UI",
			"Noto Sans Devanagari",
			"Noto Sans",
			"Mangal",
			"Segoe UI",
			"Arial Unicode MS",
			"Sans-Serif",
		])
	return _fallback_system_font


func _ensure_font_supports_text(display_text : String) -> void:
	_capture_original_font()
	var ls : LabelSettings = get("label_settings")
	if not ls:
		return

	if CurrentLanguage == Language.ENGLISH:
		if _has_captured_original_font:
			ls.font = _original_font
		return

	var base_font : Font = _original_font if _has_captured_original_font else ls.font
	if base_font == null:
		base_font = get_theme_font("font")
	if base_font == null:
		return

	# Check if the current font can render all non-ASCII characters (e.g. Hindi Devanagari).
	var needs_fallback := false
	for i in display_text.length():
		var code := display_text.unicode_at(i)
		if code > 127 and not base_font.has_char(code):
			needs_fallback = true
			break

	if needs_fallback:
		ls.font = _get_fallback_system_font()
	elif _has_captured_original_font:
		ls.font = _original_font


func _resolve_translation(source : String, lang : Language) -> String:
	var lang_code := _get_language_code(lang)
	var lang_name := _get_language_name(lang)

	# 1. Per-node custom dictionary override
	var manual_entry : Variant = _lookup_dict_ci(Translations, lang_code, lang_name)
	if manual_entry is String and not manual_entry.is_empty():
		return manual_entry

	if lang == Language.ENGLISH:
		return source

	# 2. Godot TranslationServer (if project uses .csv / .po translation files)
	if not source.is_empty():
		var ts_result := _try_translation_server(source, lang_code)
		if not ts_result.is_empty():
			return ts_result

	# 3. Cached online translation
	var cache_key := lang_code + "|" + source
	if _shared_auto_cache.has(cache_key):
		return _shared_auto_cache[cache_key]

	# 4. Built-in offline phrase/keyword translation + automatic online fallback when needed
	var offline_result := _translate_offline(source, lang_code)
	if is_inside_tree():
		var needs_online := _is_latin_language(lang_code) or _has_ascii_letters(offline_result)
		if needs_online:
			_request_online_translation(source, lang_code)

	return offline_result


func _is_latin_language(lang_code : String) -> bool:
	return lang_code in ["en", "es", "fr", "de", "pt"]


func _has_ascii_letters(text_in : String) -> bool:
	for i in text_in.length():
		var c := text_in.unicode_at(i)
		if (c >= 65 and c <= 90) or (c >= 97 and c <= 122):
			return true
	return false


func _lookup_dict_ci(dict : Dictionary, code : String, lang_name : String) -> Variant:
	if dict.is_empty():
		return null
	if dict.has(code):
		return dict[code]
	if dict.has(lang_name):
		return dict[lang_name]
	var code_l := code.to_lower()
	var name_l := lang_name.to_lower()
	for k in dict:
		var kl := str(k).strip_edges().to_lower()
		if kl == code_l or kl == name_l:
			return dict[k]
	return null


func _try_translation_server(source : String, lang_code : String) -> String:
	var prev_locale := TranslationServer.get_locale()
	if prev_locale == lang_code:
		var direct := TranslationServer.translate(source)
		return "" if direct == source else direct

	if TranslationServer.has_method("get_translation_object"):
		var tr_obj : Translation = TranslationServer.call("get_translation_object", lang_code)
		if tr_obj:
			var msg := tr_obj.get_message(source)
			if not msg.is_empty() and msg != source:
				return msg
	return ""


func _translate_offline(source : String, lang_code : String) -> String:
	if source.is_empty() or lang_code == "en":
		return source

	var table : Dictionary = OFFLINE_PHRASES.get(lang_code, {})
	if table.is_empty():
		return source

	var keys : Array = table.keys()
	keys.sort_custom(func(a, b): return str(a).length() > str(b).length())

	var output := source
	for k in keys:
		var key_str := str(k)
		var regex := RegEx.new()
		var err := regex.compile("(?i)(?<![A-Za-z0-9])" + _escape_regex(key_str) + "(?![A-Za-z0-9])")
		if err == OK:
			output = regex.sub(output, str(table[k]), true)
	return output


func _escape_regex(text_in : String) -> String:
	var special := "\\.^$*+?()[]{}|"
	var out := ""
	for i in text_in.length():
		var ch := text_in.substr(i, 1)
		if special.contains(ch):
			out += "\\" + ch
		else:
			out += ch
	return out


func _request_online_translation(source : String, lang_code : String) -> void:
	if lang_code == "en" or source.strip_edges().is_empty():
		return
	if not is_inside_tree():
		return

	var cache_key := lang_code + "|" + source
	if _shared_auto_cache.has(cache_key) or _pending_request_key == cache_key:
		return
	_pending_request_key = cache_key

	if _http_request and is_instance_valid(_http_request):
		_http_request.cancel_request()
		_http_request.queue_free()

	_http_request = HTTPRequest.new()
	_http_request.timeout = 5.0
	add_child(_http_request)
	_http_request.request_completed.connect(
		_on_translation_http_completed.bind(source, lang_code, cache_key, _http_request)
	)

	var url := "https://translate.googleapis.com/translate_a/single?client=gtx&sl=en&tl=%s&dt=t&q=%s" % [
		lang_code.uri_encode(),
		source.uri_encode()
	]
	var err := _http_request.request(url)
	if err != OK:
		_pending_request_key = ""
		if is_instance_valid(_http_request):
			_http_request.queue_free()
		_http_request = null


func _on_translation_http_completed(
	result : int,
	response_code : int,
	_headers : PackedStringArray,
	body : PackedByteArray,
	source : String,
	lang_code : String,
	cache_key : String,
	req_node : HTTPRequest
) -> void:
	if is_instance_valid(req_node):
		req_node.queue_free()
	if _http_request == req_node:
		_http_request = null
	if _pending_request_key == cache_key:
		_pending_request_key = ""

	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		return

	var parsed : Variant = JSON.parse_string(body.get_string_from_utf8())
	if typeof(parsed) != TYPE_ARRAY or parsed.is_empty():
		return

	var segments : Variant = parsed[0]
	if typeof(segments) != TYPE_ARRAY:
		return

	var translated := ""
	for seg in segments:
		if typeof(seg) == TYPE_ARRAY and seg.size() > 0 and typeof(seg[0]) == TYPE_STRING:
			translated += seg[0]

	if translated.is_empty():
		return

	_shared_auto_cache[cache_key] = translated
	if _get_language_code(CurrentLanguage) == lang_code and _get_effective_source_text() == source:
		_ensure_font_supports_text(translated)
		_set_displayed_text(translated)
