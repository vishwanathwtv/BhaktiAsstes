@tool
extends Node

enum ColorTypes {
	NONE,
	Base1, Highlight1, Text1,
	Base2, Highlight2, Text2,
	Base3, Highlight3, Text3,
	Base4, Highlight4, Text4,
	Base5, Highlight5, Text5
}

enum ImageTypes {
	NONE,
	MainLogo,
	BlackAndWhite,
	Msc1,
	Msc2,
	Msc3,
	Msc4,
	Msc5,
	Msc6
}

enum Teams {
	TeamA,
	TeamB,
	TeamC,
	TeamD,
	TeamE,
	TeamF,
	TeamG,
	TeamH,
	TeamI,
	TeamJ,
	TeamK
}

var PER_TEAM_DATA : Dictionary = {
	"FRA" : {
		"Colors" : {
			ColorTypes.Base1 : Color("2271b6"),
			ColorTypes.Highlight1 : Color("ee00a5ff"),
			ColorTypes.Text1 : Color("ffffffff"),
			ColorTypes.Base2 : Color("d3a724ff"),
			ColorTypes.Highlight2 : Color("ff0000ff"),
			ColorTypes.Text2 : Color("ffffffff"),
			ColorTypes.Base3 : Color("ff0000ff"),
			ColorTypes.Highlight3 : Color("ff0000ff"),
			ColorTypes.Text3 : Color("ffffffff"),
			ColorTypes.Base4 : Color("ff0000ff"),
			ColorTypes.Highlight4 : Color("ff0000ff"),
			ColorTypes.Text4 : Color("ffffffff"),
			ColorTypes.Base5 : Color("ff0000ff"),
			ColorTypes.Highlight5 : Color("ff0000ff"),
			ColorTypes.Text5 : Color("ffffffff")
		},
		"Images" : {
			ImageTypes.MainLogo : "res://Content/Assets/Logo/FRA.png",
			ImageTypes.BlackAndWhite : "res://addons/overlaygraphicsutility/Assets/Textures/1.png",
			ImageTypes.Msc1 : "res://addons/overlaygraphicsutility/Assets/Textures/1.png",
			ImageTypes.Msc2 : "res://addons/overlaygraphicsutility/Assets/Textures/1.png",
			ImageTypes.Msc3 : "res://addons/overlaygraphicsutility/Assets/Textures/1.png",
			ImageTypes.Msc4 : "res://addons/overlaygraphicsutility/Assets/Textures/1.png",
			ImageTypes.Msc5 : "res://addons/overlaygraphicsutility/Assets/Textures/1.png",
			ImageTypes.Msc6 : "res://addons/overlaygraphicsutility/Assets/Textures/1.png"
		}
	},
	"BRA" :{
		"Colors" : {
			ColorTypes.Base1 : Color("00a850"),
			ColorTypes.Highlight1 : Color("008bf0ff"),
			ColorTypes.Text1 : Color("ffffffff"),
			ColorTypes.Base2 : Color("9a1d25ff"),
			ColorTypes.Highlight2 : Color("1d85ffff"),
			ColorTypes.Text2 : Color("ffffffff"),
			ColorTypes.Base3 : Color("1d85ffff"),
			ColorTypes.Highlight3 : Color("1d85ffff"),
			ColorTypes.Text3 : Color("ffffffff"),
			ColorTypes.Base4 : Color("1d85ffff"),
			ColorTypes.Highlight4 : Color("1d85ffff"),
			ColorTypes.Text4 : Color("ffffffff"),
			ColorTypes.Base5 : Color("1d85ffff"),
			ColorTypes.Highlight5 : Color("1d85ffff"),
			ColorTypes.Text5 : Color("ffffffff")
		},
		"Images" : {
			ImageTypes.MainLogo : "res://Content/Assets/Logo/BRA.png",
			ImageTypes.BlackAndWhite : "res://addons/overlaygraphicsutility/Assets/Textures/1.png",
			ImageTypes.Msc1 : "res://addons/overlaygraphicsutility/Assets/Textures/1.png",
			ImageTypes.Msc2 : "res://addons/overlaygraphicsutility/Assets/Textures/1.png",
			ImageTypes.Msc3 : "res://addons/overlaygraphicsutility/Assets/Textures/1.png",
			ImageTypes.Msc4 : "res://addons/overlaygraphicsutility/Assets/Textures/1.png",
			ImageTypes.Msc5 : "res://addons/overlaygraphicsutility/Assets/Textures/1.png",
			ImageTypes.Msc6 : "res://addons/overlaygraphicsutility/Assets/Textures/1.png"
		}
	},
	"surguja_tigers" :{
		"Colors" : {
			ColorTypes.Base1 : Color("e51762ff"),
			ColorTypes.Highlight1 : Color("0769b4ff"),
			ColorTypes.Text1 : Color("ffffffff"),
			ColorTypes.Base2 : Color("1e1774ff"),
			ColorTypes.Highlight2 : Color("1d85ffff"),
			ColorTypes.Text2 : Color("ffffffff"),
			ColorTypes.Base3 : Color("1d85ffff"),
			ColorTypes.Highlight3 : Color("1d85ffff"),
			ColorTypes.Text3 : Color("ffffffff"),
			ColorTypes.Base4 : Color("1d85ffff"),
			ColorTypes.Highlight4 : Color("1d85ffff"),
			ColorTypes.Text4 : Color("ffffffff"),
			ColorTypes.Base5 : Color("1d85ffff"),
			ColorTypes.Highlight5 : Color("1d85ffff"),
			ColorTypes.Text5 : Color("ffffffff")
		},
		"Images" : {
			ImageTypes.MainLogo : "res://Content/Assets/Badge/surguja_tigers.png",
			ImageTypes.BlackAndWhite : "res://addons/overlaygraphicsutility/Assets/Textures/1.png",
			ImageTypes.Msc1 : "res://addons/overlaygraphicsutility/Assets/Textures/1.png",
			ImageTypes.Msc2 : "res://addons/overlaygraphicsutility/Assets/Textures/1.png",
			ImageTypes.Msc3 : "res://addons/overlaygraphicsutility/Assets/Textures/1.png",
			ImageTypes.Msc4 : "res://addons/overlaygraphicsutility/Assets/Textures/1.png",
			ImageTypes.Msc5 : "res://addons/overlaygraphicsutility/Assets/Textures/1.png",
			ImageTypes.Msc6 : "res://addons/overlaygraphicsutility/Assets/Textures/1.png"
		}
	}
}

var DebugDefaultTeams : Dictionary[Teams, String] = {
	Teams.TeamA : "FRA",
	Teams.TeamB : "BRA",
	Teams.TeamC : "surguja_tigers"
}


'''
PER_TEAM_DATA = {
	"Chennai Super Kings" : {
		"Colors" : {
			"Base1" : "#FFFFFFFF",
			"Base2" : "#AA4522FF" .... and so on
		},
		"Images" : {
			"MainLogo" : "url to that image",
			"BlackAndWhite" : "url to.." ..... and so on
		}
	}
}
'''

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
