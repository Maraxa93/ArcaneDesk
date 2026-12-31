local addonName, ns = ...
ns = ns or _G.MageServices or {}
_G.MageServices = ns

local FOOD_KEYS_BY_RANK = {
    "muffin", "bread", "rye", "pumpernickel", "sourdough", "sweetRoll", "cinnamonRoll",
}

local WATER_KEYS_BY_RANK = {
    "water", "freshWater", "purifiedWater", "springWater", "mineralWater", "sparklingWater", "crystalWater",
}

local PORTAL_KEYS = {
    stormwind = "stormwind",
    ironforge = "ironforge",
    darnassus = "darnassus",
    orgrimmar = "orgrimmar",
    undercity = "undercity",
    thunderbluff = "thunderBluff",
}

local function Lower(value)
    return string.lower(tostring(value or ""))
end

local function ParseRank(subName)
    return tonumber(tostring(subName or ""):match("[Rr]ank%s*(%d+)"))
end

local function NormalizeKey(value)
    return Lower(value):gsub("[^%a]", "")
end

local function IsEnchantingProfession(info)
    if type(info) ~= "table" then return false end
    local name = Lower(info.professionName or info.name)
    return name:find("enchant", 1, true) ~= nil or tonumber(info.professionID) == 333
end

function ns:FindEnchantingSkillLine()
    local api = C_TradeSkillUI
    if not api or type(api.GetAllProfessionTradeSkillLines) ~= "function"
        or type(api.GetProfessionInfoBySkillLineID) ~= "function" then
        return nil, nil, "Forever profession discovery APIs are unavailable."
    end

    local ok, skillLineIDs = pcall(api.GetAllProfessionTradeSkillLines)
    if not ok or type(skillLineIDs) ~= "table" then
        return nil, nil, "Could not read the character's profession skill lines."
    end

    for _, skillLineID in ipairs(skillLineIDs) do
        local infoOK, info = pcall(api.GetProfessionInfoBySkillLineID, skillLineID)
        if infoOK and IsEnchantingProfession(info) then
            return skillLineID, tonumber(info.professionID) or 333, info.professionName
        end
    end

    return nil, nil, "Enchanting was not found in this character's known professions."
end

function ns:OpenEnchantingProfession()
    local api = C_TradeSkillUI
    if not api or type(api.OpenTradeSkill) ~= "function" then
        self.EnchantingScan = {
            available = false,
            professionFound = false,
            recipes = {},
            message = "This client does not expose C_TradeSkillUI.OpenTradeSkill.",
        }
        if self.RefreshUI then self:RefreshUI() end
        return false
    end

    local skillLineID, professionID, professionName = self:FindEnchantingSkillLine()
    if not skillLineID then
        self.EnchantingScan = {
            available = true,
            professionFound = false,
            recipes = {},
            message = professionID or professionName or "Enchanting was not found.",
        }
        if self.RefreshUI then self:RefreshUI() end
        return false
    end

    self.EnchantingSkillLineID = skillLineID
    self.EnchantingProfessionID = professionID

    -- OpenTradeSkill is restricted and requires a hardware event. This function
    -- is called directly from the addon's Open Enchanting button OnClick handler.
    -- Do not wrap it in pcall: that breaks the hardware-event execution path.
    local opened = api.OpenTradeSkill(skillLineID)

    if not opened then
        self.EnchantingScan = {
            available = true,
            professionFound = true,
            recipes = {},
            message = "Forever rejected OpenTradeSkill for skill line " .. tostring(skillLineID) .. ". Open Enchanting manually from your profession list, then press Rescan.",
        }
        if self.RefreshUI then self:RefreshUI() end
        return false
    end

    self.EnchantingScan = {
        available = true,
        professionFound = true,
        recipes = {},
        message = "Opening Enchanting and loading the full recipe list...",
    }

    -- Apply recipe visibility after the profession window opens; these are
    -- ordinary configuration calls and may be safely guarded.
    if type(api.SetShowLearned) == "function" then
        pcall(api.SetShowLearned, true)
    end
    if type(api.SetShowUnlearned) == "function" then
        pcall(api.SetShowUnlearned, true)
    end

    if self.RefreshUI then self:RefreshUI() end

    if C_Timer and C_Timer.After then
        C_Timer.After(1.0, function()
            if ns.ScanEnchantingRecipes then
                ns:ScanEnchantingRecipes()
                if ns.RefreshUI then ns:RefreshUI() end
            end
        end)
    end
    return true
end

function ns:ScanEnchantingRecipes()
    local result = {
        available = false,
        professionFound = false,
        professionOpen = false,
        complete = false,
        recipes = {},
        knownRecipes = {},
        missingRecipes = {},
        unknownRecipes = {},
        message = "Enchanting scan has not run yet.",
        source = nil,
    }

    local api = C_TradeSkillUI
    if not api then
        result.message = "C_TradeSkillUI is unavailable in this client."
        self.EnchantingScan = result
        self.EnchantingRecipes = {}
        self.KnownEnchantingRecipes = {}
        self.MissingEnchantingRecipes = {}
        return result
    end

    local skillLineID, professionID = self:FindEnchantingSkillLine()
    if skillLineID then
        self.EnchantingSkillLineID = skillLineID
        self.EnchantingProfessionID = professionID
    end
    result.professionFound = skillLineID ~= nil

    local openProfession
    if type(api.GetBaseProfessionInfo) == "function" then
        local openOK, info = pcall(api.GetBaseProfessionInfo)
        if openOK and IsEnchantingProfession(info) then
            openProfession = info
        end
    end

    if not openProfession then
        result.message = result.professionFound
            and "Enchanting is learned. Click Open Enchanting, wait for its recipe list to load, then click Rescan."
            or "Enchanting was not found among this character's learned professions."
        self.EnchantingScan = result
        self.EnchantingRecipes = {}
        self.KnownEnchantingRecipes = {}
        self.MissingEnchantingRecipes = {}
        return result
    end

    result.professionOpen = true
    result.available = true

    -- Forever hides unlearned recipes from the profession list by default.
    -- Enable both visibility flags before reading its filtered recipe list.
    local showUnlearnedEnabled = false
    if type(api.SetShowLearned) == "function" then
        pcall(api.SetShowLearned, true)
    end
    if type(api.SetShowUnlearned) == "function" then
        local setOK = pcall(api.SetShowUnlearned, true)
        showUnlearnedEnabled = setOK
    end

    -- Clear optional list filters if this build exposes them. These are guarded
    -- because the functions are not documented in every Forever API snapshot.
    if type(api.ClearRecipeCategoryFilter) == "function" then
        pcall(api.ClearRecipeCategoryFilter)
    end
    if type(api.ClearRecipeSourceTypeFilter) == "function" then
        pcall(api.ClearRecipeSourceTypeFilter)
    end
    if type(api.SetOnlyShowAvailableForOrders) == "function" then
        pcall(api.SetOnlyShowAvailableForOrders, false)
    end

    local recipeIDs
    local recipeSource

    -- GetFilteredRecipeIDs is what the Forever profession UI uses. With
    -- SetShowUnlearned(true), it can return both learned and missing recipes.
    if type(api.GetFilteredRecipeIDs) == "function" then
        local listOK, ids = pcall(api.GetFilteredRecipeIDs)
        if listOK and type(ids) == "table" then
            recipeIDs = ids
            recipeSource = "GetFilteredRecipeIDs"
            result.complete = showUnlearnedEnabled
        end
    end

    -- Some client builds expose GetAllRecipeIDs instead. This can be a complete
    -- list as well; we still verify each recipe's learned flag individually.
    if (type(recipeIDs) ~= "table" or #recipeIDs == 0)
        and type(api.GetAllRecipeIDs) == "function" then
        local listOK, ids = pcall(api.GetAllRecipeIDs)
        if listOK and type(ids) == "table" then
            recipeIDs = ids
            recipeSource = "GetAllRecipeIDs"
            result.complete = true
        end
    end

    -- Last-resort fallback: profession spells are known spells only. Never
    -- label absent recipes as missing if the API gave us only this known list.
    if (type(recipeIDs) ~= "table" or #recipeIDs == 0)
        and type(api.GetProfessionSpells) == "function" then
        local currentProfessionID = tonumber(openProfession.professionID) or professionID or 333
        local listOK, ids = pcall(api.GetProfessionSpells, currentProfessionID, skillLineID)
        if listOK and type(ids) == "table" then
            recipeIDs = ids
            recipeSource = "GetProfessionSpells (known only)"
            result.complete = false
        end
    end

    if type(recipeIDs) ~= "table" or #recipeIDs == 0 then
        result.message = "Enchanting is open, but this client has not returned a recipe list. Wait for the profession list to load, then press Rescan."
        self.EnchantingScan = result
        self.EnchantingRecipes = {}
        self.KnownEnchantingRecipes = {}
        self.MissingEnchantingRecipes = {}
        return result
    end

    result.source = recipeSource
    local seen = {}
    local getSpellName = C_Spell and C_Spell.GetSpellName

    for _, recipeSpellID in ipairs(recipeIDs) do
        local infoOK, recipeInfo = false, nil
        if type(api.GetRecipeInfo) == "function" then
            infoOK, recipeInfo = pcall(api.GetRecipeInfo, recipeSpellID)
        end

        if infoOK and type(recipeInfo) == "table"
            and recipeInfo.isDummyRecipe ~= true
            and recipeInfo.isEnchantingRecipe ~= false then
            local recipeID = tonumber(recipeInfo.recipeID) or tonumber(recipeSpellID)
            local key = tostring(recipeID)

            if not seen[key] then
                seen[key] = true
                local recipeName = tostring(recipeInfo.name or "")
                if recipeName == "" and type(getSpellName) == "function" then
                    local nameOK, spellName = pcall(getSpellName, recipeSpellID)
                    if nameOK then recipeName = tostring(spellName or "") end
                end
                if recipeName == "" then recipeName = "Enchant recipe " .. key end

                local recipe = {
                    key = key,
                    recipeID = recipeID,
                    spellID = tonumber(recipeSpellID),
                    skillLineID = skillLineID,
                    name = recipeName,
                    learned = recipeInfo.learned,
                    disabled = recipeInfo.disabled == true,
                    sourceType = recipeInfo.sourceType,
                }

                table.insert(result.recipes, recipe)
                if recipe.learned == true then
                    table.insert(result.knownRecipes, recipe)
                elseif recipe.learned == false then
                    table.insert(result.missingRecipes, recipe)
                else
                    table.insert(result.unknownRecipes, recipe)
                end
            end
        end
    end

    local sortByName = function(a, b)
        return Lower(a.name) < Lower(b.name)
    end
    table.sort(result.recipes, sortByName)
    table.sort(result.knownRecipes, sortByName)
    table.sort(result.missingRecipes, sortByName)
    table.sort(result.unknownRecipes, sortByName)

    if result.complete then
        result.message = string.format(
            "%d known · %d missing Enchanting recipes detected.",
            #result.knownRecipes,
            #result.missingRecipes
        )
    elseif #result.knownRecipes > 0 then
        result.message = string.format(
            "%d known recipes detected. This client did not expose a complete unlearned-recipe list, so Missing is not conclusive.",
            #result.knownRecipes
        )
    else
        result.message = "Enchanting list loaded, but recipe learned-state data was unavailable."
    end

    self.EnchantingScan = result
    self.EnchantingRecipes = result.recipes
    self.KnownEnchantingRecipes = result.knownRecipes
    self.MissingEnchantingRecipes = result.missingRecipes
    return result
end

function ns:ScanSpellbook()
    local result = {
        available = false,
        total = 0,
        relevantSpells = {},
        knownCatalog = {
            food = {},
            water = {},
            portals = {},
        },
        counts = {
            food = 0,
            water = 0,
            portals = 0,
        },
        message = "Waiting for the player spellbook.",
    }

    local api = C_SpellBook
    local playerBank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player
    local spellItemType = Enum and Enum.SpellBookItemType and Enum.SpellBookItemType.Spell

    if not api
        or type(api.GetNumSpellBookSkillLines) ~= "function"
        or type(api.GetSpellBookSkillLineInfo) ~= "function"
        or type(api.GetSpellBookItemInfo) ~= "function"
        or playerBank == nil
        or spellItemType == nil then
        result.message = "The Forever spellbook API is unavailable in this client."
        self.SpellScan = result
        self:ScanEnchantingRecipes()
        if self.RefreshUI then self:RefreshUI() end
        return result
    end

    local okCount, skillLineCount = pcall(api.GetNumSpellBookSkillLines)
    if not okCount or type(skillLineCount) ~= "number" then
        result.message = "Could not read spellbook skill lines. Try Rescan."
        self.SpellScan = result
        self:ScanEnchantingRecipes()
        if self.RefreshUI then self:RefreshUI() end
        return result
    end

    result.available = true

    for skillLineIndex = 1, skillLineCount do
        local okLine, skillLineInfo = pcall(api.GetSpellBookSkillLineInfo, skillLineIndex)
        if okLine and type(skillLineInfo) == "table" then
            local firstSlot = (tonumber(skillLineInfo.itemIndexOffset) or 0) + 1
            local slotCount = tonumber(skillLineInfo.numSpellBookItems) or 0

            for slotIndex = firstSlot, firstSlot + slotCount - 1 do
                local okItem, spellInfo = pcall(api.GetSpellBookItemInfo, slotIndex, playerBank)
                if okItem and type(spellInfo) == "table" and spellInfo.itemType == spellItemType then
                    local name = tostring(spellInfo.name or "")
                    local nameLower = Lower(name)
                    local subName = tostring(spellInfo.subName or "")
                    local spellID = tonumber(spellInfo.spellID) or tonumber(spellInfo.actionID)

                    result.total = result.total + 1

                    local category
                    if nameLower:find("conjure food", 1, true) then
                        category = "food"
                        result.counts.food = result.counts.food + 1
                        local rank = ParseRank(subName)
                        local catalogKey = rank and FOOD_KEYS_BY_RANK[rank]
                        if catalogKey then
                            result.knownCatalog.food[catalogKey] = true
                        end
                    elseif nameLower:find("conjure water", 1, true) then
                        category = "water"
                        result.counts.water = result.counts.water + 1
                        local rank = ParseRank(subName)
                        local catalogKey = rank and WATER_KEYS_BY_RANK[rank]
                        if catalogKey then
                            result.knownCatalog.water[catalogKey] = true
                        end
                    elseif nameLower:match("^portal:") then
                        category = "portals"
                        result.counts.portals = result.counts.portals + 1
                        local destination = name:match("^[Pp]ortal:%s*(.+)$")
                        local catalogKey = destination and PORTAL_KEYS[NormalizeKey(destination)]
                        if catalogKey then
                            result.knownCatalog.portals[catalogKey] = true
                        end
                    end

                    if category then
                        table.insert(result.relevantSpells, {
                            category = category,
                            name = name,
                            subName = subName,
                            spellID = spellID,
                            skillLine = tostring(skillLineInfo.name or ""),
                        })
                    end
                end
            end
        end
    end

    result.message = string.format(
        "Scanned %d spell(s): %d food, %d water, %d portal(s).",
        result.total,
        result.counts.food,
        result.counts.water,
        result.counts.portals
    )

    self.SpellScan = result
    self:ScanEnchantingRecipes()

    if self.RefreshUI then
        self:RefreshUI()
    end

    return result
end

local scannerEvents = CreateFrame("Frame")
local registeredEvents = {
    "PLAYER_LOGIN",
    "SPELLS_CHANGED",
    "LEARNED_SPELL_IN_SKILL_LINE",
    "NEW_RECIPE_LEARNED",
    "TRADE_SKILL_SHOW",
    "TRADE_SKILL_LIST_UPDATE",
    "TRADE_SKILL_DATA_SOURCE_CHANGED",
}
for _, eventName in ipairs(registeredEvents) do
    pcall(scannerEvents.RegisterEvent, scannerEvents, eventName)
end

local function RefreshEnchantingAfterProfessionUpdate()
    local function Scan()
        if ns.ScanEnchantingRecipes then
            ns:ScanEnchantingRecipes()
            if ns.RefreshUI then ns:RefreshUI() end
        end
    end

    if C_Timer and C_Timer.After then
        C_Timer.After(0.35, Scan)
    else
        Scan()
    end
end

scannerEvents:SetScript("OnEvent", function(self, event)
    if event == "PLAYER_LOGIN" or event == "SPELLS_CHANGED"
        or event == "LEARNED_SPELL_IN_SKILL_LINE" then
        if ns.ScanSpellbook then ns:ScanSpellbook() end
        return
    end

    if event == "TRADE_SKILL_SHOW" or event == "TRADE_SKILL_LIST_UPDATE"
        or event == "TRADE_SKILL_DATA_SOURCE_CHANGED" or event == "NEW_RECIPE_LEARNED" then
        RefreshEnchantingAfterProfessionUpdate()
    end
end)
