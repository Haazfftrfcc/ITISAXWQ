--[[
    ThemeManager.lua
    - Obsidian + Linoria Presets
    - ColorPicker Controls for:
      * Emoji Color
      * UI Accent / UI Background / Groupbox Colors
      * Mobile Toggle Button Color & Toggle Accent Color
]]

local HttpService = game:GetService("HttpService")

local ThemeManager = {}

ThemeManager.Library = nil
ThemeManager.Folder = "ObsidianLinoriaMobile"
ThemeManager.BuiltInThemes = {
    ["Obsidian Linoria"] = {
        BackgroundColor = Color3.fromRGB(16, 16, 19),
        SecondaryColor = Color3.fromRGB(22, 22, 26),
        GroupboxColor = Color3.fromRGB(19, 19, 23),
        ElementColor = Color3.fromRGB(28, 28, 33),
        OutlineDark = Color3.fromRGB(5, 5, 6),
        OutlineLight = Color3.fromRGB(46, 46, 54),
        TextColor = Color3.fromRGB(238, 238, 244),
        SubTextColor = Color3.fromRGB(155, 155, 168),
        AccentColor = Color3.fromRGB(124, 92, 255),
        EmojiColor = Color3.fromRGB(255, 214, 102),
        ToggleBtnColor = Color3.fromRGB(24, 24, 30),
        ToggleBtnAccent = Color3.fromRGB(124, 92, 255),
    },
    ["Obsidian Crimson"] = {
        BackgroundColor = Color3.fromRGB(17, 15, 17),
        SecondaryColor = Color3.fromRGB(24, 20, 23),
        GroupboxColor = Color3.fromRGB(20, 17, 20),
        ElementColor = Color3.fromRGB(32, 27, 31),
        OutlineDark = Color3.fromRGB(6, 4, 5),
        OutlineLight = Color3.fromRGB(54, 42, 48),
        TextColor = Color3.fromRGB(242, 236, 240),
        SubTextColor = Color3.fromRGB(165, 150, 158),
        AccentColor = Color3.fromRGB(235, 64, 96),
        EmojiColor = Color3.fromRGB(255, 185, 90),
        ToggleBtnColor = Color3.fromRGB(26, 20, 24),
        ToggleBtnAccent = Color3.fromRGB(235, 64, 96),
    },
    ["Linoria Mint"] = {
        BackgroundColor = Color3.fromRGB(15, 18, 18),
        SecondaryColor = Color3.fromRGB(20, 25, 25),
        GroupboxColor = Color3.fromRGB(17, 21, 21),
        ElementColor = Color3.fromRGB(26, 33, 33),
        OutlineDark = Color3.fromRGB(5, 7, 7),
        OutlineLight = Color3.fromRGB(42, 56, 55),
        TextColor = Color3.fromRGB(235, 246, 244),
        SubTextColor = Color3.fromRGB(145, 168, 165),
        AccentColor = Color3.fromRGB(48, 214, 168),
        EmojiColor = Color3.fromRGB(150, 245, 210),
        ToggleBtnColor = Color3.fromRGB(20, 28, 27),
        ToggleBtnAccent = Color3.fromRGB(48, 214, 168),
    },
}

function ThemeManager:SetLibrary(lib)
    self.Library = lib
end

function ThemeManager:SetFolder(folderName)
    self.Folder = tostring(folderName or "ObsidianLinoriaMobile")
end

function ThemeManager:GetThemeNames()
    local names = {}
    for name in pairs(self.BuiltInThemes) do
        table.insert(names, name)
    end
    table.sort(names)
    return names
end

function ThemeManager:ApplyTheme(themeName)
    local lib = self.Library
    if not lib then return end
    local preset = self.BuiltInThemes[themeName]
    if not preset then return end

    lib:ApplyTheme(preset)

    local opts = lib.Options
    if opts.Theme_Accent and opts.Theme_Accent.SetValue then
        opts.Theme_Accent:SetValue(preset.AccentColor)
    end
    if opts.Theme_Bg and opts.Theme_Bg.SetValue then
        opts.Theme_Bg:SetValue(preset.BackgroundColor)
    end
    if opts.Theme_Emoji and opts.Theme_Emoji.SetValue then
        opts.Theme_Emoji:SetValue(preset.EmojiColor)
    end
    if opts.Theme_ToggleBg and opts.Theme_ToggleBg.SetValue then
        opts.Theme_ToggleBg:SetValue(preset.ToggleBtnColor)
    end
    if opts.Theme_ToggleAccent and opts.Theme_ToggleAccent.SetValue then
        opts.Theme_ToggleAccent:SetValue(preset.ToggleBtnAccent)
    end
end

function ThemeManager:GetCurrentThemeData()
    local lib = self.Library
    if not lib then return {} end
    local out = {}
    for k, v in pairs(lib.Theme) do
        if typeof(v) == "Color3" then
            out[k] = { R = v.R, G = v.G, B = v.B }
        end
    end
    return out
end

function ThemeManager:ApplyThemeData(data)
    local lib = self.Library
    if not lib or type(data) ~= "table" then return end
    local converted = {}
    for k, v in pairs(data) do
        if type(v) == "table" and v.R and v.G and v.B then
            converted[k] = Color3.new(v.R, v.G, v.B)
        elseif typeof(v) == "Color3" then
            converted[k] = v
        end
    end
    lib:ApplyTheme(converted)
end

function ThemeManager:ApplyToTab(tab)
    local lib = self.Library
    if not lib or not tab then return end

    local themeGb = tab:AddGroupbox({ Name = "Theme & Colors", Side = "Auto" })

    themeGb:AddDropdown("Theme_Preset", {
        Text = "Theme Preset",
        Values = self:GetThemeNames(),
        Default = "Obsidian Linoria",
        Callback = function(selected)
            self:ApplyTheme(selected)
        end,
    })

    themeGb:AddColorPicker("Theme_Accent", {
        Text = "UI Accent Color",
        Default = lib.Theme.AccentColor,
        Callback = function(col)
            lib:SetAccentColor(col)
        end,
    })

    themeGb:AddColorPicker("Theme_Bg", {
        Text = "UI Main Color",
        Default = lib.Theme.BackgroundColor,
        Callback = function(col)
            lib:ApplyTheme({ BackgroundColor = col })
        end,
    })

    themeGb:AddColorPicker("Theme_Emoji", {
        Text = "Emoji Color",
        Default = lib.Theme.EmojiColor,
        Callback = function(col)
            lib:SetEmojiColor(col)
        end,
    })

    themeGb:AddColorPicker("Theme_ToggleBg", {
        Text = "Toggle Button Color",
        Default = lib.Theme.ToggleBtnColor,
        Callback = function(col)
            lib:SetToggleButtonColors(col, nil)
        end,
    })

    themeGb:AddColorPicker("Theme_ToggleAccent", {
        Text = "Toggle Border Color",
        Default = lib.Theme.ToggleBtnAccent,
        Callback = function(col)
            lib:SetToggleButtonColors(nil, col)
        end,
    })

    return themeGb
end

return ThemeManager
