--[[
    SaveManager.lua
    - Config System inside Settings Tab:
      * Config Name Input
      * Config List (Dropdown)
      * Save Config
      * Load Config
      * Delete Config
      * Refresh List
    - Menu Keybind & Mobile Toggle Button Visibility
    - Executor File API Safe + In-Memory Fallback (Never Errors)
]]

local HttpService = game:GetService("HttpService")

local SaveManager = {}

SaveManager.Library = nil
SaveManager.Folder = "ObsidianLinoriaMobile"
SaveManager.SubFolder = "Configs"
SaveManager.Ignore = {
    Theme_Preset = true,
    Theme_Accent = true,
    Theme_Bg = true,
    Theme_Emoji = true,
    Theme_ToggleBg = true,
    Theme_ToggleAccent = true,
    Cfg_Name = true,
    Cfg_List = true,
}

SaveManager._MemoryConfigs = {}
SaveManager._AutoloadName = nil

local HasFileAPI = (
    type(isfolder) == "function"
    and type(makefolder) == "function"
    and type(writefile) == "function"
    and type(readfile) == "function"
    and type(isfile) == "function"
    and type(listfiles) == "function"
)

local CanDeleteFile = (type(delfile) == "function")

function SaveManager:SetLibrary(lib)
    self.Library = lib
end

function SaveManager:SetFolder(folder)
    self.Folder = tostring(folder or "ObsidianLinoriaMobile")
end

function SaveManager:SetSubFolder(subFolder)
    self.SubFolder = tostring(subFolder or "Configs")
end

function SaveManager:IgnoreThemeSettings()
    self.Ignore.Theme_Preset = true
    self.Ignore.Theme_Accent = true
    self.Ignore.Theme_Bg = true
    self.Ignore.Theme_Emoji = true
    self.Ignore.Theme_ToggleBg = true
    self.Ignore.Theme_ToggleAccent = true
end

function SaveManager:GetBasePath()
    if self.SubFolder and self.SubFolder ~= "" then
        return self.Folder .. "/" .. self.SubFolder
    end
    return self.Folder
end

function SaveManager:EnsureFolders()
    if not HasFileAPI then return end
    pcall(function()
        if not isfolder(self.Folder) then
            makefolder(self.Folder)
        end
        local sub = self:GetBasePath()
        if sub ~= self.Folder and not isfolder(sub) then
            makefolder(sub)
        end
    end)
end

local function SanitizeName(name)
    local cleaned = tostring(name or "default"):gsub("[^%w%-%_]", "")
    if cleaned == "" then
        cleaned = "default"
    end
    return cleaned
end

function SaveManager:GetConfigPath(configName)
    return self:GetBasePath() .. "/" .. SanitizeName(configName) .. ".json"
end

function SaveManager:SerializeCurrentOptions()
    local lib = self.Library
    if not lib then return {} end

    local payload = {}
    for flag, opt in pairs(lib.Options) do
        if not self.Ignore[flag] and opt and opt.Value ~= nil then
            if opt.Type == "ColorPicker" and typeof(opt.Value) == "Color3" then
                payload[flag] = {
                    __type = "Color3",
                    R = opt.Value.R,
                    G = opt.Value.G,
                    B = opt.Value.B,
                }
            else
                payload[flag] = opt.Value
            end
        end
    end
    return payload
end

function SaveManager:ApplySerializedData(data)
    local lib = self.Library
    if not lib or type(data) ~= "table" then return end

    for flag, val in pairs(data) do
        if not self.Ignore[flag] then
            local opt = lib.Options[flag]
            if opt and opt.SetValue then
                if type(val) == "table" and val.__type == "Color3" then
                    opt:SetValue(Color3.new(val.R or 1, val.G or 1, val.B or 1))
                else
                    opt:SetValue(val)
                end
            end
        end
    end
end

function SaveManager:SaveConfig(configName)
    local name = SanitizeName(configName)
    local data = self:SerializeCurrentOptions()
    local encoded = HttpService:JSONEncode(data)

    self._MemoryConfigs[name] = encoded

    if HasFileAPI then
        self:EnsureFolders()
        local ok = pcall(function()
            writefile(self:GetConfigPath(name), encoded)
        end)
        return ok, name
    end

    return true, name
end

function SaveManager:LoadConfig(configName)
    local name = SanitizeName(configName)
    local raw = nil

    if HasFileAPI then
        local path = self:GetConfigPath(name)
        pcall(function()
            if isfile(path) then
                raw = readfile(path)
            end
        end)
    end

    if not raw then
        raw = self._MemoryConfigs[name]
    end

    if not raw then
        return false, "Config not found: " .. name
    end

    local ok, decoded = pcall(function()
        return HttpService:JSONDecode(raw)
    end)

    if not ok or type(decoded) ~= "table" then
        return false, "Failed to decode config"
    end

    self:ApplySerializedData(decoded)
    return true, name
end

function SaveManager:DeleteConfig(configName)
    local name = SanitizeName(configName)
    self._MemoryConfigs[name] = nil

    if HasFileAPI and CanDeleteFile then
        local path = self:GetConfigPath(name)
        pcall(function()
            if isfile(path) then
                delfile(path)
            end
        end)
    end

    return true, name
end

function SaveManager:RefreshConfigList()
    local names = {}
    local seen = {}

    local function AddName(n)
        local clean = SanitizeName(n)
        if clean ~= "" and clean ~= "autoload" and not seen[clean] then
            seen[clean] = true
            table.insert(names, clean)
        end
    end

    for k in pairs(self._MemoryConfigs) do
        AddName(k)
    end

    if HasFileAPI then
        self:EnsureFolders()
        pcall(function()
            local files = listfiles(self:GetBasePath())
            for _, filePath in ipairs(files) do
                local base = tostring(filePath):match("([^/\\]+)%.json$")
                if base then
                    AddName(base)
                end
            end
        end)
    end

    table.sort(names)
    return names
end

function SaveManager:SetAutoloadConfig(configName)
    local name = SanitizeName(configName)
    self._AutoloadName = name
    if HasFileAPI then
        self:EnsureFolders()
        pcall(function()
            writefile(self:GetBasePath() .. "/autoload.txt", name)
        end)
    end
end

function SaveManager:LoadAutoloadConfig()
    local target = self._AutoloadName
    if not target and HasFileAPI then
        local autoPath = self:GetBasePath() .. "/autoload.txt"
        pcall(function()
            if isfile(autoPath) then
                target = SanitizeName(readfile(autoPath))
            end
        end)
    end
    if target and target ~= "" then
        return self:LoadConfig(target)
    end
    return false
end

function SaveManager:BuildConfigSection(tab)
    local lib = self.Library
    if not lib or not tab then return end

    -- 1. Menu Keybind & Mobile Toggle 제어 그룹박스
    local menuGb = tab:AddGroupbox({ Name = "Menu & Keybind", Side = "Auto" })

    menuGb:AddKeybind("Cfg_MenuKeybind", {
        Text = "Menu Keybind",
        Default = Enum.KeyCode.RightShift,
        Callback = function(keyCode)
            if lib.WindowFrame then
                for _, tabItem in ipairs(lib.Flags) do end
            end
            -- WindowState의 ToggleKey 갱신
            if lib._ActiveWindowState then
                lib._ActiveWindowState:SetMenuKeybind(keyCode)
            end
        end,
    })

    menuGb:AddToggle("Cfg_MobileToggleBtn", {
        Text = "Mobile Toggle UI",
        Default = true,
        Callback = function(vis)
            if lib.ScreenGui then
                local holder = lib.ScreenGui:FindFirstChild("MobileToggleHolder")
                if holder then
                    holder.Visible = vis
                end
            end
        end,
    })

    -- 2. Config 관리 그룹박스 (Save / Load / Delete / Config List)
    local cfgGb = tab:AddGroupbox({ Name = "Config Manager", Side = "Auto" })

    local initialList = self:RefreshConfigList()
    if #initialList == 0 then
        initialList = { "default" }
    end

    cfgGb:AddInput("Cfg_Name", {
        Text = "Config Name",
        Placeholder = "e.g. mobile_cfg",
        Default = initialList[1] or "default",
    })

    cfgGb:AddDropdown("Cfg_List", {
        Text = "Config List",
        Values = initialList,
        Default = initialList[1] or "default",
        Callback = function(selected)
            if selected and selected ~= "" and lib.Options.Cfg_Name and lib.Options.Cfg_Name.SetValue then
                lib.Options.Cfg_Name:SetValue(selected)
            end
        end,
    })

    local statusLbl = cfgGb.Container:FindFirstChild("CfgStatusLabel")
    if not statusLbl then
        statusLbl = Instance.new("TextLabel")
        statusLbl.Name = "CfgStatusLabel"
        statusLbl.Size = UDim2.new(1, 0, 0, 14)
        statusLbl.BackgroundTransparency = 1
        statusLbl.Text = "Status: Ready"
        statusLbl.Font = Enum.Font.Code
        statusLbl.TextSize = 9
        statusLbl.TextXAlignment = Enum.TextXAlignment.Left
        statusLbl.TextColor3 = lib.Theme.SubTextColor
        statusLbl.LayoutOrder = cfgGb:NextOrder()
        statusLbl.ZIndex = 16
        statusLbl.Parent = cfgGb.Container
        table.insert(lib.ThemeObjects, { Inst = statusLbl, Type = "SubText" })
    end

    local function SyncList(selectName)
        local list = self:RefreshConfigList()
        if #list == 0 then
            list = { "default" }
        end
        local listOpt = lib.Options.Cfg_List
        if listOpt and listOpt.SetValues then
            listOpt:SetValues(list, selectName or list[1])
        end
    end

    cfgGb:AddButton({
        Text = "Save Config",
        Func = function()
            local targetName = (lib.Flags.Cfg_Name and lib.Flags.Cfg_Name ~= "") and lib.Flags.Cfg_Name or lib.Flags.Cfg_List or "default"
            local ok, savedName = self:SaveConfig(targetName)
            SyncList(savedName)
            statusLbl.Text = ok and ("Saved: " .. tostring(savedName)) or "Save Failed"
        end,
    })

    cfgGb:AddButton({
        Text = "Load Config",
        Func = function()
            local targetName = (lib.Flags.Cfg_List and lib.Flags.Cfg_List ~= "") and lib.Flags.Cfg_List or lib.Flags.Cfg_Name or "default"
            local ok, info = self:LoadConfig(targetName)
            statusLbl.Text = ok and ("Loaded: " .. tostring(info)) or tostring(info)
        end,
    })

    cfgGb:AddButton({
        Text = "Delete Config",
        Func = function()
            local targetName = (lib.Flags.Cfg_List and lib.Flags.Cfg_List ~= "") and lib.Flags.Cfg_List or lib.Flags.Cfg_Name or "default"
            local ok, delName = self:DeleteConfig(targetName)
            SyncList(nil)
            statusLbl.Text = ok and ("Deleted: " .. tostring(delName)) or "Delete Failed"
        end,
    })

    cfgGb:AddButton({
        Text = "Refresh List",
        Func = function()
            SyncList(lib.Flags.Cfg_List)
            statusLbl.Text = "Status: Refreshed"
        end,
    })

    return cfgGb
end

return SaveManager
