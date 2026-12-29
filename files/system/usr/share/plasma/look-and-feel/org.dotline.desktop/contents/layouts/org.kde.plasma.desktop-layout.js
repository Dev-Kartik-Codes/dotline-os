// Dotline OS — Minimal macOS-Inspired Plasma 6 Top Bar Layout
// Replaces KDE's default bottom taskbar with a single crisp 28px top bar:
//   [Global Menu / Active App]  ---  [Dotline Dot Clock]  ---  [System Tray]

var panel = new Panel
panel.location = "top"
panel.height = 28
panel.alignment = "center"
panel.floating = false
panel.hiding = "none"

// Left: minimalist launcher icon + global menu bar (macOS feel)
var kickoff = panel.addWidget("org.kde.plasma.kickoff")
kickoff.currentConfigGroup = ["General"]
kickoff.writeConfig("icon", "start-here-kde-symbolic")
kickoff.writeConfig("favoritesPortedToKAstats", "true")

panel.addWidget("org.kde.plasma.appmenu")

var leftSpacer = panel.addWidget("org.kde.plasma.panelspacer")
leftSpacer.currentConfigGroup = ["General"]
leftSpacer.writeConfig("expanding", "true")

// Center: Dotline Doto dot-matrix clock widget
panel.addWidget("org.dotline.dotclock")

var rightSpacer = panel.addWidget("org.kde.plasma.panelspacer")
rightSpacer.currentConfigGroup = ["General"]
rightSpacer.writeConfig("expanding", "true")

// Right: clean system tray (network, audio, mic-active privacy dot, battery)
var tray = panel.addWidget("org.kde.plasma.systemtray")
tray.currentConfigGroup = ["General"]
tray.writeConfig("iconSpacing", "2")
