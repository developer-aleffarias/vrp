



fx_version 'adamant'
game 'gta5'
-- HAVANNA GROUP
ui_page "web-side/index.html"
server_scripts {
	"lib/utils.lua",
	"base.lua",
	"modules/*"
}
client_scripts {
	"lib/utils.lua",
	"client-side/*"
}
files {
	"lib/Tunnel.lua",
	"lib/Proxy.lua",
	"lib/Tools.lua",
	"web-side/*",
	"web-side/races.css",
	"web-side/races.js",
	"loading/*",
}
loadscreen "loading/darkside.html"                            