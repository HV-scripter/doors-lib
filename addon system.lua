local AddonsAPI = loadstring([=[
        if getgenv().hvhubaddons then
        return getgenv().hvhubaddons
        end

        local function checkFileSystem()
        return type(isfolder) == "function"
                and type(listfiles) == "function"
                and type(readfile) == "function"
                and type(writefile) == "function"
        end

        if not checkFileSystem() then
        warn("[HVHUB Addons] Executor does not support the file system. Add-ons are disabled.")
        return
        end

        local AddonsAPI = {}
        local AddonTab = nil
        local LastGroupSide = "Right"
        local MainWindow = nil  -- для создания вкладок в окне

        -- === ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ ===
        local function validateGame(addon, fileName)
        local gameField = addon.Game
        if not gameField then return true end
        if type(gameField) == "string" then return true end

        local currentPlaceId = game.PlaceId
        if type(gameField) == "number" then
                return gameField == currentPlaceId
        end
        if type(gameField) == "table" then
                for _, v in pairs(gameField) do
                if type(v) == "number" and v == currentPlaceId then
                        return true
                end
                end
                return true
        end
        return true
        end

        -- === ОБРАБОТКА ЭЛЕМЕНТОВ ===
        local function addElement(container, addonName, element, isTab)
        if type(element) ~= "table" or not element.Type then return nil end

        local elemType = element.Type
        if elemType:sub(1, 3) == "Add" then
                elemType = elemType:sub(4)
        end

        local args = element.Arguments or {}
        local name = element.Name and (addonName .. "_" .. element.Name) or nil

        -- === TAB (новая вкладка в окне) ===
        if elemType == "Tab" and isTab then
                local tab = MainWindow:AddTab(args.Text or "Tab", args.Icon, args.Description)
                if element.Elements then
                        loadElements(tab, addonName, element.Elements)
                end
                return tab
        end

        -- Если мы в режиме загрузки верхнеуровневых вкладок, а элемент не Tab – пропускаем
        if isTab and elemType ~= "Tab" then
                warn("[HVHUB Addons] Add-on '" .. addonName .. "' contains top-level elements other than Tab. They will be ignored.")
                return nil
        end

        -- === TABBOX (контейнер для вкладок) ===
        if elemType == "Tabbox" then
                local side = args.Side or "Left"
                local tabbox
                if side:lower() == "left" then
                        tabbox = container:AddLeftTabbox()
                else
                        tabbox = container:AddRightTabbox()
                end
                -- Обрабатываем вложенные Tabs
                if element.Elements then
                        for _, subElement in pairs(element.Elements) do
                                if subElement.Type == "Tab" then
                                        local tab = tabbox:AddTab(subElement.Arguments.Text or "Tab")
                                        if subElement.Elements then
                                                loadElements(tab, addonName, subElement.Elements)
                                        end
                                end
                        end
                end
                return tabbox
        end

        -- === TAB (вкладка внутри Tabbox) ===
        -- ВНИМАНИЕ: обрабатывается внутри Tabbox, если используется отдельно – игнорируем
        if elemType == "Tab" then
                return nil
        end

        -- === ОСТАЛЬНЫЕ ЭЛЕМЕНТЫ ===
        if elemType == "Divider" then
                return container:AddDivider(args.Text)
        end
        if elemType == "DependencyBox" then
                return container:AddDependencyBox()
        end
        if elemType == "Label" then
                if type(args) == "table" and not args.Text then
                return container:AddLabel(table.unpack(args))
                end
                return container:AddLabel(args.Text or "Label", args.DoesWrap)
        end
        if elemType == "Paragraph" then
                return container:AddLabel(args.Text or "", true)
        end
        if elemType == "Button" then
                return container:AddButton({
                Text = args.Text or "Button",
                Func = args.Func or args.Callback,
                DoubleClick = args.DoubleClick,
                Tooltip = args.Tooltip,
                DisabledTooltip = args.DisabledTooltip,
                Risky = args.Risky,
                Disabled = args.Disabled,
                Visible = args.Visible,
                })
        end

        if not name then
                warn("[HVHUB Addons] Element '" .. tostring(element.Name) .. " (" .. tostring(elemType) .. ")' not loaded: invalid name.")
                return nil
        end

        if elemType == "Toggle" then
                return container:AddToggle(name, {
                Text = args.Text or "Toggle",
                Default = args.Default,
                Tooltip = args.Tooltip,
                DisabledTooltip = args.DisabledTooltip,
                Callback = args.Callback or args.Changed,
                Risky = args.Risky,
                Disabled = args.Disabled,
                Visible = args.Visible,
                })
        end
        if elemType == "Checkbox" then
                return container:AddCheckbox(name, {
                Text = args.Text or "Checkbox",
                Default = args.Default,
                Tooltip = args.Tooltip,
                DisabledTooltip = args.DisabledTooltip,
                Callback = args.Callback or args.Changed,
                Risky = args.Risky,
                Disabled = args.Disabled,
                Visible = args.Visible,
                })
        end
        if elemType == "Slider" then
                return container:AddSlider(name, {
                Text = args.Text or "Slider",
                Min = args.Min or 0,
                Max = args.Max or 100,
                Default = args.Default or 0,
                Rounding = args.Rounding or 0,
                Prefix = args.Prefix,
                Suffix = args.Suffix,
                Compact = args.Compact,
                HideMax = args.HideMax,
                FormatDisplayValue = args.FormatDisplayValue,
                Tooltip = args.Tooltip,
                DisabledTooltip = args.DisabledTooltip,
                Callback = args.Callback or args.Changed,
                Disabled = args.Disabled,
                Visible = args.Visible,
                })
        end
        if elemType == "Input" then
                return container:AddInput(name, {
                Text = args.Text or "Input",
                Default = args.Default or "",
                Numeric = args.Numeric,
                Finished = args.Finished,
                ClearTextOnFocus = args.ClearTextOnFocus,
                ClearTextOnBlur = args.ClearTextOnBlur,
                Placeholder = args.Placeholder,
                AllowEmpty = args.AllowEmpty,
                EmptyReset = args.EmptyReset,
                MaxLength = args.MaxLength,
                VerifyValue = args.VerifyValue,
                Tooltip = args.Tooltip,
                DisabledTooltip = args.DisabledTooltip,
                Callback = args.Callback or args.Changed,
                Disabled = args.Disabled,
                Visible = args.Visible,
                })
        end
        if elemType == "Dropdown" then
                return container:AddDropdown(name, {
                Text = args.Text,
                Values = args.Values or {},
                DisabledValues = args.DisabledValues or {},
                Default = args.Default,
                Multi = args.Multi,
                AllowNull = args.AllowNull,
                Searchable = args.Searchable,
                MaxVisibleDropdownItems = args.MaxVisibleDropdownItems,
                SpecialType = args.SpecialType,
                ExcludeLocalPlayer = args.ExcludeLocalPlayer,
                EnablePlayerImages = args.EnablePlayerImages,
                FormatDisplayValue = args.FormatDisplayValue,
                FormatListValue = args.FormatListValue,
                ValueImages = args.ValueImages,
                Tooltip = args.Tooltip,
                DisabledTooltip = args.DisabledTooltip,
                Callback = args.Callback or args.Changed,
                Disabled = args.Disabled,
                Visible = args.Visible,
                })
        end
        if elemType == "ColorPicker" then
                return container:AddColorPicker(name, {
                Default = args.Default or Color3.new(1, 1, 1),
                Title = args.Title,
                Transparency = args.Transparency,
                Tooltip = args.Tooltip,
                DisabledTooltip = args.DisabledTooltip,
                Callback = args.Callback or args.Changed,
                Visible = args.Visible,
                })
        end
        if elemType == "KeyPicker" then
                return container:AddKeyPicker(name, {
                Text = args.Text,
                Default = args.Default or "None",
                DefaultModifiers = args.DefaultModifiers or {},
                Mode = args.Mode or "Toggle",
                Modes = args.Modes or {"Always", "Toggle", "Hold"},
                SyncToggleState = args.SyncToggleState,
                WaitForCallback = args.WaitForCallback,
                Blacklist = args.Blacklist or args.Blacklisted,
                Whitelisted = args.Whitelisted,
                BlacklistModifiers = args.BlacklistModifiers or args.BlacklistedModifiers,
                WhitelistedModifiers = args.WhitelistedModifiers,
                NoUI = args.NoUI,
                Tooltip = args.Tooltip,
                DisabledTooltip = args.DisabledTooltip,
                Callback = args.Callback or args.Changed,
                ChangedCallback = args.ChangedCallback,
                Clicked = args.Clicked,
                Visible = args.Visible,
                })
        end
        if elemType == "Viewport" then
                return container:AddViewport({
                Object = args.Object,
                Camera = args.Camera,
                Clone = args.Clone,
                AutoFocus = args.AutoFocus,
                Interactive = args.Interactive,
                Height = args.Height or 200,
                Visible = args.Visible,
                })
        end
        if elemType == "Image" then
                return container:AddImage({
                Image = args.Image,
                Transparency = args.Transparency or 0,
                BackgroundTransparency = args.BackgroundTransparency or 0,
                Color = args.Color or Color3.new(1, 1, 1),
                RectOffset = args.RectOffset or Vector2.zero,
                RectSize = args.RectSize or Vector2.zero,
                ScaleType = args.ScaleType or Enum.ScaleType.Fit,
                Height = args.Height or 200,
                Visible = args.Visible,
                })
        end
        if elemType == "Video" then
                return container:AddVideo({
                Video = args.Video,
                Looped = args.Looped,
                Playing = args.Playing,
                Volume = args.Volume or 1,
                Height = args.Height or 200,
                Visible = args.Visible,
                })
        end
        if elemType == "UIPassthrough" then
                return container:AddUIPassthrough({
                Instance = args.Instance,
                Height = args.Height or 24,
                Visible = args.Visible,
                })
        end

        warn("[HVHUB Addons] Element '" .. tostring(element.Name) .. " (" .. tostring(elemType) .. ")' not loaded: unknown type.")
        return nil
        end

        -- === ЗАГРУЗКА ЭЛЕМЕНТОВ (рекурсивно) ===
        local function loadElements(container, addonName, elements, isTab)
        if not elements or type(elements) ~= "table" then return end
        for _, element in pairs(elements) do
                local ok, err = pcall(function()
                local created = addElement(container, addonName, element, isTab)
                if created then
                        -- Если это Tabbox, элементы внутри уже обработаны в addElement,
                        -- поэтому не пытаемся загружать их повторно.
                        if element.Type ~= "Tabbox" and element.Type ~= "AddTabbox" then
                                loadElements(created, addonName, element.Elements)
                        end
                end
                end)
                if not ok then
                warn("[HVHUB Addons] Error in the add-on '" .. addonName .. "': " .. tostring(err))
                end
        end
        end

        -- === ОТОБРАЖЕНИЕ ОШИБКИ ===
        local function createErrorUI(addonName, errorMsg)
        local groupbox
        if LastGroupSide == "Right" then
                groupbox = AddonTab:AddLeftGroupbox("❌ " .. addonName)
                LastGroupSide = "Left"
        else
                groupbox = AddonTab:AddRightGroupbox("❌ " .. addonName)
                LastGroupSide = "Right"
        end
        pcall(function()
                groupbox:AddLabel(tostring(errorMsg), true)
                groupbox:AddDivider()
                groupbox:AddButton({
                Text = "Copy Error",
                Func = function()
                        if setclipboard then
                        setclipboard(tostring(errorMsg))
                        end
                end,
                })
        end)
        end

        -- === ОПРЕДЕЛЕНИЕ СТОРОНЫ ГРУППЫ ===
        local function resolveGroupboxSide(addonSide)
        local side = type(addonSide) == "string" and addonSide:lower() or nil
        if side == "left" then return "Left" end
        if side == "right" then return "Right" end
        if LastGroupSide == "Right" then
                LastGroupSide = "Left"
                return "Left"
        else
                LastGroupSide = "Right"
                return "Right"
        end
        end

        -- === ОКРУЖЕНИЕ ДЛЯ ДЕКЛАРАТИВНЫХ АДДОНОВ ===
        local function buildDeclarativeEnv(addonInfo, groupbox)
                local Library = getgenv().Library or getgenv().lib
                local Toggles = Library and Library.Toggles or {}
                local Options = Library and Library.Options or {}

                local shared = {
                        AddonInfo = addonInfo,
                        Groupbox = groupbox,
                        Window = MainWindow
                        Library = Library,
                        Toggles = Toggles,
                        Options = Options,
                        ExecutorSupport = {
                                fireproximityprompt = type(fireproximityprompt) == "function",
                                firetouchinterest = type(firetouchinterest) == "function",
                                replicatesignal = type(replicatesignal) == "function",
                                getconnections = type(getconnections) == "function",
                                hookfunction = type(hookfunction) == "function",
                                restorefunction = type(restorefunction) == "function",
                                isfunctionhooked = type(isfunctionhooked) == "function",
                                hookmetamethod = type(hookmetamethod) == "function",
                                restoremetamethod = type(restoremetamethod) == "function",
                                getrawmetatable = type(getrawmetatable) == "function",
                                setreadonly = type(setreadonly) == "function",
                                isnetworkowner = type(isnetworkowner) == "function",
                                sethiddenproperty = type(sethiddenproperty) == "function",
                                gethiddenproperty = type(gethiddenproperty) == "function",
                                getcallbackvalue = type(getcallbackvalue) == "function",
                                getnamecallmethod = type(getnamecallmethod) == "function",
                                checkcaller = type(checkcaller) == "function",
                                newcclosure = type(newcclosure) == "function",
                                debug = type(debug) == "table",
                                filtergc = type(filtergc) == "function",
                                queue_on_teleport = type(queue_on_teleport) == "function",
                                clear_teleport_queue = type(clear_teleport_queue) == "function",
                                raknet = type(raknet) == "table",
                                firesignal = type(firesignal) == "function",
                        },
                }

                local env = setmetatable({}, {
                        __index = function(_, k)
                                if k == "mspaint" then return shared end
                                if k == "hvhub" then return shared end
                                local v = rawget(getfenv(0), k)
                                if v ~= nil then return v end
                                return getfenv(0)[k]
                        end,
                })
                return env
        end

        -- === ЗАГРУЗКА ДЕКЛАРАТИВНЫХ АДДОНОВ ===
        local function tryLoadDeclarativeAddon(file, fileName, fileContent)
                local addonInfo = nil
                local isMspaint = false
                local infoBlock = fileContent:match("mspaint%.AddonInfo%s*=%s*(%b{})")
                if infoBlock then
                        isMspaint = true
                else
                        infoBlock = fileContent:match("hvhub%.AddonInfo%s*=%s*(%b{})")
                end
                if infoBlock then
                        local infoFunc, _ = loadstring("return " .. infoBlock)
                        if infoFunc then
                                local ok, result = pcall(setfenv(infoFunc, getfenv(0)))
                                if ok and type(result) == "table" then
                                        addonInfo = result
                                end
                        end
                end

                if not addonInfo or type(addonInfo.Name) ~= "string" then
                        error("AddonInfo not found or invalid.")
                end

                if not validateGame(addonInfo, fileName) then return true end

                addonInfo.Name = addonInfo.Name:gsub("%s+", "")
                local title = type(addonInfo.Title) == "string" and addonInfo.Title or addonInfo.Name

                local side = resolveGroupboxSide(addonInfo.Side)
                local groupbox

                if isMspaint then
                        -- Для mspaint: заголовок группы пустой, Title и остальное добавляем как метки (старое поведение)
                        if side == "Left" then
                                groupbox = AddonTab:AddLeftGroupbox("")
                        else
                                groupbox = AddonTab:AddRightGroupbox("")
                        end
                        groupbox:AddLabel(title)
                        if type(addonInfo.Description) == "string" then
                                groupbox:AddLabel(addonInfo.Description, true)
                        end
                        if addonInfo.Author ~= nil then
                                local authors = type(addonInfo.Author) == "table" and table.concat(addonInfo.Author, ", ") or tostring(addonInfo.Author)
                                groupbox:AddLabel("Автор: " .. authors)
                        end
                        if type(addonInfo.Version) == "string" then
                                groupbox:AddLabel("v" .. addonInfo.Version)
                        end
                        if addonInfo.Description or addonInfo.Author or addonInfo.Version then
                                groupbox:AddDivider()
                        end
                else
                        -- Для hvhub: заголовок группы = Title, описание и т.д. добавляем как метки (новое поведение)
                        if side == "Left" then
                                groupbox = AddonTab:AddLeftGroupbox(title)
                        else
                                groupbox = AddonTab:AddRightGroupbox(title)
                        end
                        if type(addonInfo.Description) == "string" then
                                groupbox:AddLabel(addonInfo.Description, true)
                        end
                        if addonInfo.Author ~= nil then
                                local authors = type(addonInfo.Author) == "table" and table.concat(addonInfo.Author, ", ") or tostring(addonInfo.Author)
                                groupbox:AddLabel("Автор: " .. authors)
                        end
                        if type(addonInfo.Version) == "string" then
                                groupbox:AddLabel("v" .. addonInfo.Version)
                        end
                        if addonInfo.Description or addonInfo.Author or addonInfo.Version then
                                groupbox:AddDivider()
                        end
                end

                local env = buildDeclarativeEnv(addonInfo, groupbox)

                local func, err = loadstring(fileContent)
                if not func then
                        error("Syntax error: " .. tostring(err))
                end
                setfenv(func, env)
                task.spawn(func)

                return true
        end

        -- === ЗАГРУЗКА КЛАССИЧЕСКИХ АДДОНОВ (return { ... }) ===
        local function tryLoadClassicAddon(file, fileName, fileContent)
                local addonFunc, loadErr = loadstring(fileContent)
                if not addonFunc then
                        error("Syntax error: " .. tostring(loadErr))
                end

                task.spawn(function()
                        local addon = addonFunc()
                        if type(addon) ~= "table" then
                                warn("[HVHUB Addons] Add-on '" .. fileName .. "' not loaded: invalid return type.")
                                return
                        end
                        if type(addon.Name) ~= "string" or type(addon.Elements) ~= "table" then
                                warn("[HVHUB Addons] Add-on '" .. fileName .. "' not loaded: invalid Name/Elements.")
                                return
                        end
                        if not validateGame(addon, fileName) then return end

                        addon.Name = addon.Name:gsub("%s+", "")
                        if type(addon.Title) ~= "string" then
                                addon.Title = addon.Name
                        end

                        -- Разделяем элементы на верхнеуровневые вкладки и остальные
                        local topLevelTabs = {}
                        local otherElements = {}
                        for _, element in pairs(addon.Elements) do
                                if element.Type == "Tab" then
                                        table.insert(topLevelTabs, element)
                                else
                                        table.insert(otherElements, element)
                                end
                        end

                        if #topLevelTabs > 0 then
                                -- Если есть вкладки на верхнем уровне, загружаем только их,
                                -- остальные игнорируем
                                if #otherElements > 0 then
                                        warn("[HVHUB Addons] Add-on '" .. addon.Name .. "' has top-level Tabs and other elements. The other elements will be ignored.")
                                end
                                loadElements(MainWindow, addon.Name, topLevelTabs, true)
                        else
                                -- Нет верхнеуровневых вкладок – создаём группу и загружаем всё
                                local side = resolveGroupboxSide(addon.Side)
                                local groupbox
                                if side == "Left" then
                                        groupbox = AddonTab:AddLeftGroupbox(addon.Title)
                                else
                                        groupbox = AddonTab:AddRightGroupbox(addon.Title)
                                end

                                -- Добавляем описание, автора, версию (для классического стиля тоже)
                                if type(addon.Description) == "string" then
                                        groupbox:AddLabel(addon.Description, true)
                                end
                                if addon.Author ~= nil then
                                        local authors = type(addon.Author) == "table" and table.concat(addon.Author, ", ") or tostring(addon.Author)
                                        groupbox:AddLabel("Автор: " .. authors)
                                end
                                if type(addon.Version) == "string" then
                                        groupbox:AddLabel("v" .. addon.Version)
                                end
                                if addon.Description or addon.Author or addon.Version then
                                        groupbox:AddDivider()
                                end

                                loadElements(groupbox, addon.Name, addon.Elements)
                        end
                end)
                return true
        end

        -- === ОПРЕДЕЛЕНИЕ ТИПА АДДОНА ===
        local function tryLoadAddon(file, fileName)
                local fileContent = readfile(file)

                local isDeclarative = fileContent:find("mspaint%.AddonInfo") or
                                      fileContent:find("hvhub%.AddonInfo") or
                                      fileContent:find("mspaint%.Groupbox") or
                                      fileContent:find("hvhub%.Groupbox")

                if isDeclarative then
                        return tryLoadDeclarativeAddon(file, fileName, fileContent)
                else
                        return tryLoadClassicAddon(file, fileName, fileContent)
                end
        end

        -- === ГЛАВНАЯ ФУНКЦИЯ ===
        function AddonsAPI:Initialize(Window)
        if not checkFileSystem() then
                warn("[HVHUB Addons] File system unavailable. Add-ons disabled.")
                return false
        end

        self.Window = Window
        MainWindow = Window

        AddonTab = Window:AddTab("Addons", "diamond-plus")
        AddonTab:UpdateWarningBox({
                Title = "HVHUB Add-ons",
                Text = "You can create addon using docs from discord server (discord.gg/BmXuyR3AUP)",
                IsNormal = false,
                Visible = true,
                LockSize = true,
        })

        if not isfolder("HVHUB/Addon") then
                makefolder("HVHUB/Addon")
                warn("[HVHUB Addons] Folder created HVHUB/Addon")
        end

        local files = listfiles("HVHUB/Addon")
        local total = 0

        for _, file in pairs(files) do
                local fileName = file:match("([^/\\]+)$") or file
                local ext = fileName:match("%.([^%.]+)$")
                if ext ~= "lua" and ext ~= "luau" and ext ~= "txt" then
                continue
                end

                total = total + 1
                task.spawn(function()
                local success, errorMessage = pcall(tryLoadAddon, file, fileName)
                if not success then
                        warn("[HVHUB Addons] Error loading add-on '" .. fileName .. "': " .. tostring(errorMessage))
                        pcall(createErrorUI, fileName:gsub("%.luau?$", ""):gsub("%.txt$", ""), errorMessage)
                end
                end)
        end

        if total == 0 then
                warn("[HVHUB Addons] No add-ons found in the folder HVHUB/Addon")
        end

        return true
        end
        return AddonsAPI
]=])()












if getgenv().hvhubaddons then
	return getgenv().hvhubaddons
end

local function checkFileSystem()
	return type(isfolder) == "function"
		and type(listfiles) == "function"
		and type(readfile) == "function"
		and type(writefile) == "function"
end

if not checkFileSystem() then
	warn("[HVHUB Addons] Executor does not support the file system. Add-ons are disabled.")
	return
end

local AddonsAPI = {}
local AddonTab = nil
local LastGroupSide = "Right"
local MainWindow = nil

local function validateGame(addon, fileName)
	local gameField = addon.Game
	if not gameField then return true end
	if type(gameField) == "string" then return true end

	local currentPlaceId = game.PlaceId
	if type(gameField) == "number" then
		return gameField == currentPlaceId
	end
	if type(gameField) == "table" then
		for _, v in pairs(gameField) do
			if type(v) == "number" and v == currentPlaceId then
				return true
			end
		end
		return true
	end
	return true
end

local loadElements

local function addElement(container, addonName, element, isTab)
	if type(element) ~= "table" or not element.Type then return nil end

	local elemType = element.Type
	if elemType:sub(1, 3) == "Add" then
		elemType = elemType:sub(4)
	end

	local args = element.Arguments or {}
	local name = element.Name and (addonName .. "_" .. element.Name) or nil

	if elemType == "Tab" and isTab then
		local tab = MainWindow:AddTab(args.Text or "Tab", args.Icon, args.Description)
		if element.Elements then
			loadElements(tab, addonName, element.Elements)
		end
		return tab
	end

	if isTab and elemType ~= "Tab" then
		warn("[HVHUB Addons] Add-on '" .. addonName .. "' contains top-level elements other than Tab. They will be ignored.")
		return nil
	end

	if elemType == "Tabbox" then
		local side = args.Side or "Left"
		local tabbox
		if side:lower() == "left" then
			tabbox = container:AddLeftTabbox()
		else
			tabbox = container:AddRightTabbox()
		end
		if element.Elements then
			for _, subElement in pairs(element.Elements) do
				if subElement.Type == "Tab" then
					local tab = tabbox:AddTab(subElement.Arguments.Text or "Tab")
					if subElement.Elements then
						loadElements(tab, addonName, subElement.Elements)
					end
				end
			end
		end
		return tabbox
	end

	if elemType == "Tab" then
		return nil
	end

	if elemType == "Divider" then
		return container:AddDivider(args.Text)
	end
	if elemType == "DependencyBox" then
		return container:AddDependencyBox()
	end
	if elemType == "Label" then
		if type(args) == "table" and not args.Text then
			return container:AddLabel(table.unpack(args))
		end
		return container:AddLabel(args.Text or "Label", args.DoesWrap)
	end
	if elemType == "Paragraph" then
		return container:AddLabel(args.Text or "", true)
	end
	if elemType == "Button" then
		return container:AddButton({
			Text = args.Text or "Button",
			Func = args.Func or args.Callback,
			DoubleClick = args.DoubleClick,
			Tooltip = args.Tooltip,
			DisabledTooltip = args.DisabledTooltip,
			Risky = args.Risky,
			Disabled = args.Disabled,
			Visible = args.Visible,
		})
	end

	if not name then
		warn("[HVHUB Addons] Element '" .. tostring(element.Name) .. " (" .. tostring(elemType) .. ")' not loaded: invalid name.")
		return nil
	end

	if elemType == "Toggle" then
		return container:AddToggle(name, {
			Text = args.Text or "Toggle",
			Default = args.Default,
			Tooltip = args.Tooltip,
			DisabledTooltip = args.DisabledTooltip,
			Callback = args.Callback or args.Changed,
			Risky = args.Risky,
			Disabled = args.Disabled,
			Visible = args.Visible,
		})
	end
	if elemType == "Checkbox" then
		return container:AddCheckbox(name, {
			Text = args.Text or "Checkbox",
			Default = args.Default,
			Tooltip = args.Tooltip,
			DisabledTooltip = args.DisabledTooltip,
			Callback = args.Callback or args.Changed,
			Risky = args.Risky,
			Disabled = args.Disabled,
			Visible = args.Visible,
		})
	end
	if elemType == "Slider" then
		return container:AddSlider(name, {
			Text = args.Text or "Slider",
			Min = args.Min or 0,
			Max = args.Max or 100,
			Default = args.Default or 0,
			Rounding = args.Rounding or 0,
			Prefix = args.Prefix,
			Suffix = args.Suffix,
			Compact = args.Compact,
			HideMax = args.HideMax,
			FormatDisplayValue = args.FormatDisplayValue,
			Tooltip = args.Tooltip,
			DisabledTooltip = args.DisabledTooltip,
			Callback = args.Callback or args.Changed,
			Disabled = args.Disabled,
			Visible = args.Visible,
		})
	end
	if elemType == "Input" then
		return container:AddInput(name, {
			Text = args.Text or "Input",
			Default = args.Default or "",
			Numeric = args.Numeric,
			Finished = args.Finished,
			ClearTextOnFocus = args.ClearTextOnFocus,
			ClearTextOnBlur = args.ClearTextOnBlur,
			Placeholder = args.Placeholder,
			AllowEmpty = args.AllowEmpty,
			EmptyReset = args.EmptyReset,
			MaxLength = args.MaxLength,
			VerifyValue = args.VerifyValue,
			Tooltip = args.Tooltip,
			DisabledTooltip = args.DisabledTooltip,
			Callback = args.Callback or args.Changed,
			Disabled = args.Disabled,
			Visible = args.Visible,
		})
	end
	if elemType == "Dropdown" then
		return container:AddDropdown(name, {
			Text = args.Text,
			Values = args.Values or {},
			DisabledValues = args.DisabledValues or {},
			Default = args.Default,
			Multi = args.Multi,
			AllowNull = args.AllowNull,
			Searchable = args.Searchable,
			MaxVisibleDropdownItems = args.MaxVisibleDropdownItems,
			SpecialType = args.SpecialType,
			ExcludeLocalPlayer = args.ExcludeLocalPlayer,
			EnablePlayerImages = args.EnablePlayerImages,
			FormatDisplayValue = args.FormatDisplayValue,
			FormatListValue = args.FormatListValue,
			ValueImages = args.ValueImages,
			Tooltip = args.Tooltip,
			DisabledTooltip = args.DisabledTooltip,
			Callback = args.Callback or args.Changed,
			Disabled = args.Disabled,
			Visible = args.Visible,
		})
	end
	if elemType == "ColorPicker" then
		return container:AddColorPicker(name, {
			Default = args.Default or Color3.new(1, 1, 1),
			Title = args.Title,
			Transparency = args.Transparency,
			Tooltip = args.Tooltip,
			DisabledTooltip = args.DisabledTooltip,
			Callback = args.Callback or args.Changed,
			Visible = args.Visible,
		})
	end
	if elemType == "KeyPicker" then
		return container:AddKeyPicker(name, {
			Text = args.Text,
			Default = args.Default or "None",
			DefaultModifiers = args.DefaultModifiers or {},
			Mode = args.Mode or "Toggle",
			Modes = args.Modes or {"Always", "Toggle", "Hold"},
			SyncToggleState = args.SyncToggleState,
			WaitForCallback = args.WaitForCallback,
			Blacklist = args.Blacklist or args.Blacklisted,
			Whitelisted = args.Whitelisted,
			BlacklistModifiers = args.BlacklistModifiers or args.BlacklistedModifiers,
			WhitelistedModifiers = args.WhitelistedModifiers,
			NoUI = args.NoUI,
			Tooltip = args.Tooltip,
			DisabledTooltip = args.DisabledTooltip,
			Callback = args.Callback or args.Changed,
			ChangedCallback = args.ChangedCallback,
			Clicked = args.Clicked,
			Visible = args.Visible,
		})
	end
	if elemType == "Viewport" then
		return container:AddViewport({
			Object = args.Object,
			Camera = args.Camera,
			Clone = args.Clone,
			AutoFocus = args.AutoFocus,
			Interactive = args.Interactive,
			Height = args.Height or 200,
			Visible = args.Visible,
		})
	end
	if elemType == "Image" then
		return container:AddImage({
			Image = args.Image,
			Transparency = args.Transparency or 0,
			BackgroundTransparency = args.BackgroundTransparency or 0,
			Color = args.Color or Color3.new(1, 1, 1),
			RectOffset = args.RectOffset or Vector2.zero,
			RectSize = args.RectSize or Vector2.zero,
			ScaleType = args.ScaleType or Enum.ScaleType.Fit,
			Height = args.Height or 200,
			Visible = args.Visible,
		})
	end
	if elemType == "Video" then
		return container:AddVideo({
			Video = args.Video,
			Looped = args.Looped,
			Playing = args.Playing,
			Volume = args.Volume or 1,
			Height = args.Height or 200,
			Visible = args.Visible,
		})
	end
	if elemType == "UIPassthrough" then
		return container:AddUIPassthrough({
			Instance = args.Instance,
			Height = args.Height or 24,
			Visible = args.Visible,
		})
	end

	warn("[HVHUB Addons] Element '" .. tostring(element.Name) .. " (" .. tostring(elemType) .. ")' not loaded: unknown type.")
	return nil
end

loadElements = function(container, addonName, elements, isTab)
	if not elements or type(elements) ~= "table" then return end
	for _, element in pairs(elements) do
		local ok, err = pcall(function()
			local created = addElement(container, addonName, element, isTab)
			if created then
				if element.Type ~= "Tabbox" and element.Type ~= "AddTabbox" then
					loadElements(created, addonName, element.Elements)
				end
			end
		end)
		if not ok then
			warn("[HVHUB Addons] Error in the add-on '" .. addonName .. "': " .. tostring(err))
		end
	end
end

local function createErrorUI(addonName, errorMsg)
	local groupbox
	if LastGroupSide == "Right" then
		groupbox = AddonTab:AddLeftGroupbox("❌ " .. addonName)
		LastGroupSide = "Left"
	else
		groupbox = AddonTab:AddRightGroupbox("❌ " .. addonName)
		LastGroupSide = "Right"
	end
	pcall(function()
		groupbox:AddLabel(tostring(errorMsg), true)
		groupbox:AddDivider()
		groupbox:AddButton({
			Text = "Copy Error",
			Func = function()
				if setclipboard then
					setclipboard(tostring(errorMsg))
				end
			end,
		})
	end)
end

local function resolveGroupboxSide(addonSide)
	local side = type(addonSide) == "string" and addonSide:lower() or nil
	if side == "left" then return "Left" end
	if side == "right" then return "Right" end
	if LastGroupSide == "Right" then
		LastGroupSide = "Left"
		return "Left"
	else
		LastGroupSide = "Right"
		return "Right"
	end
end

local function buildDeclarativeEnv(addonInfo, groupbox)
	local Library = getgenv().Library or getgenv().lib
	local Toggles = Library and Library.Toggles or {}
	local Options = Library and Library.Options or {}

	local shared = {
		AddonInfo = addonInfo,
		Groupbox = groupbox,
		Library = Library,
		Toggles = Toggles,
		Options = Options,
		ExecutorSupport = {
			fireproximityprompt = type(fireproximityprompt) == "function",
			firetouchinterest = type(firetouchinterest) == "function",
			replicatesignal = type(replicatesignal) == "function",
			getconnections = type(getconnections) == "function",
			hookfunction = type(hookfunction) == "function",
			restorefunction = type(restorefunction) == "function",
			isfunctionhooked = type(isfunctionhooked) == "function",
			hookmetamethod = type(hookmetamethod) == "function",
			restoremetamethod = type(restoremetamethod) == "function",
			getrawmetatable = type(getrawmetatable) == "function",
			setreadonly = type(setreadonly) == "function",
			isnetworkowner = type(isnetworkowner) == "function",
			sethiddenproperty = type(sethiddenproperty) == "function",
			gethiddenproperty = type(gethiddenproperty) == "function",
			getcallbackvalue = type(getcallbackvalue) == "function",
			getnamecallmethod = type(getnamecallmethod) == "function",
			checkcaller = type(checkcaller) == "function",
			newcclosure = type(newcclosure) == "function",
			debug = type(debug) == "table",
			filtergc = type(filtergc) == "function",
			queue_on_teleport = type(queue_on_teleport) == "function",
			clear_teleport_queue = type(clear_teleport_queue) == "function",
			raknet = type(raknet) == "table",
			firesignal = type(firesignal) == "function",
		},
	}

	local env = setmetatable({}, {
		__index = function(_, k)
			if k == "mspaint" then return shared end
			if k == "hvhub" then return shared end
			local v = rawget(getfenv(0), k)
			if v ~= nil then return v end
			return getfenv(0)[k]
		end,
	})
	return env
end

local function tryLoadDeclarativeAddon(file, fileName, fileContent)
	local addonInfo = nil
	local isMspaint = false
	local infoBlock = fileContent:match("mspaint%.AddonInfo%s*=%s*(%b{})")
	if infoBlock then
		isMspaint = true
	else
		infoBlock = fileContent:match("hvhub%.AddonInfo%s*=%s*(%b{})")
	end
	if infoBlock then
		local infoFunc, _ = loadstring("return " .. infoBlock)
		if infoFunc then
			local ok, result = pcall(setfenv(infoFunc, getfenv(0)))
			if ok and type(result) == "table" then
				addonInfo = result
			end
		end
	end

	if not addonInfo or type(addonInfo.Name) ~= "string" then
		error("AddonInfo not found or invalid.")
	end

	if not validateGame(addonInfo, fileName) then return true end

	addonInfo.Name = addonInfo.Name:gsub("%s+", "")
	local title = type(addonInfo.Title) == "string" and addonInfo.Title or addonInfo.Name
	local side = resolveGroupboxSide(addonInfo.Side)
	local groupbox

	if isMspaint then
		if side == "Left" then
			groupbox = AddonTab:AddLeftGroupbox("")
		else
			groupbox = AddonTab:AddRightGroupbox("")
		end
		groupbox:AddLabel(title)
		if type(addonInfo.Description) == "string" then
			groupbox:AddLabel(addonInfo.Description, true)
		end
		if addonInfo.Author ~= nil then
			local authors = type(addonInfo.Author) == "table" and table.concat(addonInfo.Author, ", ") or tostring(addonInfo.Author)
			groupbox:AddLabel("Автор: " .. authors)
		end
		if type(addonInfo.Version) == "string" then
			groupbox:AddLabel("v" .. addonInfo.Version)
		end
		if addonInfo.Description or addonInfo.Author or addonInfo.Version then
			groupbox:AddDivider()
		end
	else
		if side == "Left" then
			groupbox = AddonTab:AddLeftGroupbox(title)
		else
			groupbox = AddonTab:AddRightGroupbox(title)
		end
		if type(addonInfo.Description) == "string" then
			groupbox:AddLabel(addonInfo.Description, true)
		end
		if addonInfo.Author ~= nil then
			local authors = type(addonInfo.Author) == "table" and table.concat(addonInfo.Author, ", ") or tostring(addonInfo.Author)
			groupbox:AddLabel("Автор: " .. authors)
		end
		if type(addonInfo.Version) == "string" then
			groupbox:AddLabel("v" .. addonInfo.Version)
		end
		if addonInfo.Description or addonInfo.Author or addonInfo.Version then
			groupbox:AddDivider()
		end
	end

	local env = buildDeclarativeEnv(addonInfo, groupbox)
	local func, err = loadstring(fileContent)
	if not func then
		error("Syntax error: " .. tostring(err))
	end
	setfenv(func, env)
	task.spawn(func)

	return true
end

local function tryLoadClassicAddon(file, fileName, fileContent)
	local addonFunc, loadErr = loadstring(fileContent)
	if not addonFunc then
		error("Syntax error: " .. tostring(loadErr))
	end

	task.spawn(function()
		local addon = addonFunc()
		if type(addon) ~= "table" then
			warn("[HVHUB Addons] Add-on '" .. fileName .. "' not loaded: invalid return type.")
			return
		end
		if type(addon.Name) ~= "string" or type(addon.Elements) ~= "table" then
			warn("[HVHUB Addons] Add-on '" .. fileName .. "' not loaded: invalid Name/Elements.")
			return
		end
		if not validateGame(addon, fileName) then return end

		addon.Name = addon.Name:gsub("%s+", "")
		if type(addon.Title) ~= "string" then
			addon.Title = addon.Name
		end

		local topLevelTabs = {}
		local otherElements = {}
		for _, element in pairs(addon.Elements) do
			if element.Type == "Tab" then
				table.insert(topLevelTabs, element)
			else
				table.insert(otherElements, element)
			end
		end

		if #topLevelTabs > 0 then
			if #otherElements > 0 then
				warn("[HVHUB Addons] Add-on '" .. addon.Name .. "' has top-level Tabs and other elements. The other elements will be ignored.")
			end
			loadElements(MainWindow, addon.Name, topLevelTabs, true)
		else
			local side = resolveGroupboxSide(addon.Side)
			local groupbox
			if side == "Left" then
				groupbox = AddonTab:AddLeftGroupbox(addon.Title)
			else
				groupbox = AddonTab:AddRightGroupbox(addon.Title)
			end

			if type(addon.Description) == "string" then
				groupbox:AddLabel(addon.Description, true)
			end
			if addon.Author ~= nil then
				local authors = type(addon.Author) == "table" and table.concat(addon.Author, ", ") or tostring(addon.Author)
				groupbox:AddLabel("Автор: " .. authors)
			end
			if type(addon.Version) == "string" then
				groupbox:AddLabel("v" .. addon.Version)
			end
			if addon.Description or addon.Author or addon.Version then
				groupbox:AddDivider()
			end

			loadElements(groupbox, addon.Name, addon.Elements)
		end
	end)
	return true
end

local function tryLoadAddon(file, fileName)
	local fileContent = readfile(file)

	local isDeclarative = fileContent:find("mspaint%.AddonInfo") or
			fileContent:find("hvhub%.AddonInfo") or
			fileContent:find("mspaint%.Groupbox") or
			fileContent:find("hvhub%.Groupbox")

	if isDeclarative then
		return tryLoadDeclarativeAddon(file, fileName, fileContent)
	else
		return tryLoadClassicAddon(file, fileName, fileContent)
	end
end

function AddonsAPI:Initialize(Window)
	if not checkFileSystem() then
		warn("[HVHUB Addons] File system unavailable. Add-ons disabled.")
		return false
	end

	self.Window = Window
	MainWindow = Window

	AddonTab = Window:AddTab("Addons", "diamond-plus")
	AddonTab:UpdateWarningBox({
		Title = "HVHUB Add-ons",
		Text = "You can create addon using docs from discord server (discord.gg/BmXuyR3AUP)",
		IsNormal = false,
		Visible = true,
		LockSize = true,
	})

	if not isfolder("HVHUB/Addon") then
		makefolder("HVHUB/Addon")
		warn("[HVHUB Addons] Folder created HVHUB/Addon")
	end

	local files = listfiles("HVHUB/Addon")
	local total = 0

	for _, file in pairs(files) do
		local fileName = file:match("([^/\\]+)$") or file
		local ext = fileName:match("%.([^%.]+)$")
		if ext ~= "lua" and ext ~= "luau" and ext ~= "txt" then
			continue
		end

		total = total + 1
		task.spawn(function()
			local success, errorMessage = pcall(tryLoadAddon, file, fileName)
			if not success then
				warn("[HVHUB Addons] Error loading add-on '" .. fileName .. "': " .. tostring(errorMessage))
				pcall(createErrorUI, fileName:gsub("%.luau?$", ""):gsub("%.txt$", ""), errorMessage)
			end
		end)
	end

	if total == 0 then
		warn("[HVHUB Addons] No add-ons found in the folder HVHUB/Addon")
	end

	return true
end

return AddonsAPI
