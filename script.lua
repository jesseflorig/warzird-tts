-- Object Names and GUIDs
local BoardGUID = "60175a"
local MapTileName = "Wilds Tile"
local MapSupplyGUID = "dc4128"
local Prop1CardName = "Prophecy 1 Card"
local Prop2CardName = "Prophecy 2 Card"
local Prop3CardName = "Prophecy 3 Card"
local Prop1SupplyGUID = "1549e8"
local Prop2SupplyGUID = "24ea5d"
local Prop3SupplyGUID = "504901"

--State Variables
local mapBuilt = true       -- Track if Map is built
local prophecyBuilt = true  -- Track if Prophecy deck is built
local includeHost = true    -- Used for dealing spells

function onLoad()
    local buttonY = 0.7
    local buttonLeft = -7.3
    local buttonTop = 6
    local buttonTopOffset = 0.6
    local buttonWidth = 850
    local buttonHeight = 280
    local buttonVisibility = "Host"

    self.createButton({
        click_function = "onBuildMap",
        function_owner = self,
        label          = "Reset Map",
        position       = {buttonLeft, buttonY, buttonTop},
        width          = buttonWidth,
        height         = buttonHeight,
        visiblitity    = buttonVisibility
    })
    self.createButton({
        click_function = "onBuildProphecyDeck",
        function_owner = self,
        label          = "Reset Prophecies",
        position       = {buttonLeft, buttonY, buttonTop + buttonTopOffset},
        width          = buttonWidth,
        height         = buttonHeight,
        visiblitity    = buttonVisibility
    })
    self.createButton({
        click_function = "onDealSpells",
        function_owner = self,
        label          = "Deal Spells",
        position       = {buttonLeft, buttonY, buttonTop + (buttonTopOffset * 2)},
        width          = buttonWidth,
        height         = buttonHeight,
        visiblitity    = buttonVisibility
    })
    self.createButton({
        id             = "toggleHost",
        click_function = "onToggleHost",
        function_owner = self,
        label          = "Include Host",
        color          = "Green",
        position       = {buttonLeft, buttonY, buttonTop + (buttonTopOffset * 3)},
        width          = buttonWidth,
        height         = buttonHeight,
        visiblitity    = buttonVisibility
    })
end

-- Utility Functions

function collectObjsToBag(objName, bagGUID)
    local bag = getObjectFromGUID(bagGUID)

    for _, obj in ipairs(getAllObjects()) do
        if obj.tag == "Deck" then
            for _, card in ipairs(obj.getObjects()) do
                if card.name == objName then
                    local takenCard = obj.takeObject({ guid = card.guid })
                    takenCard.setLock(false)
                    bag.putObject(takenCard)
                end
            end
        elseif obj.getName() == objName and obj ~= bag then
            obj.setLock(false)
            bag.putObject(obj)
        end
    end
end

function dealObjsToSnapPoints(bagGUID, snapObjectGUID, snapIndices, rot, lock)
    local bag = getObjectFromGUID(bagGUID)
    local snapObject = getObjectFromGUID(snapObjectGUID)
    local snapPoints = snapObject.getSnapPoints()

    for _, index in ipairs(snapIndices) do
        local snap = snapPoints[index]
        if snap then
            local worldPos = snapObject.positionToWorld(snap.position)
            worldPos.y = worldPos.y + 0.1
            bag.takeObject({
                position = worldPos,
                rotation = rot,
                smooth   = true,
                callback_function = function(obj)
                    obj.setLock(lock ~= nil and lock or false)
                end
            })
        end
    end
end

function buildProphecyDeck(cardCounts, supplyGUIDs)
    local sequence = {}

    for i = #cardCounts, 1, -1 do
        for j = 1, cardCounts[i] do
            local capturedI = i
            table.insert(sequence, function()
                if supplyGUIDs[capturedI] then
                    dealObjsToSnapPoints(supplyGUIDs[capturedI], BoardGUID, {9}, {0, 90, 180})
                end
            end)
        end
    end

    local index = 1
    Wait.time(function()
        if sequence[index] then
            sequence[index]()
            index = index + 1
        end
    end, 0.5, #sequence)
end

-- Button Functions

function onBuildMap()
    if mapBuilt then -- Reset Map
        collectObjsToBag(MapTileName, MapSupplyGUID)
    else -- Build Map
        dealObjsToSnapPoints(MapSupplyGUID,BoardGUID,{2, 3, 4, 5, 6, 7}, {0, 180, 0}, true)
    end
    mapBuilt = not mapBuilt
    self.editButton({
        index  = 0,
        label  = mapBuilt and "Reset Map" or "Build Map",
    })
end

function onBuildProphecyDeck()
    if prophecyBuilt then --Reset deck
        collectObjsToBag(Prop1CardName, Prop1SupplyGUID)
        collectObjsToBag(Prop2CardName, Prop2SupplyGUID)
        collectObjsToBag(Prop3CardName, Prop3SupplyGUID)
    else -- Build deck
        buildProphecyDeck({3,2,1}, {
            Prop1SupplyGUID,
            Prop2SupplyGUID,
            Prop3SupplyGUID
        })
    end
    prophecyBuilt = not prophecyBuilt
    self.editButton({
        index  = 1,
        label  = prophecyBuilt and "Reset Prophecies" or "Build Prophecies",
    })
end

function onDealSpells()
    printToAll("Dealing spells...")
    local spellDeck = getObjectFromGUID("63aaf0")
    local players = Player.getPlayers()

    for _, player in ipairs(players) do
        if player.seated then
            if player.host and not includeHost then
                -- Skip dealing
            else
                spellDeck.deal(1, player.color)
            end
        end
    end
end

function onToggleHost()
    includeHost = not includeHost
    self.editButton({
        index  = 3,
        color  = includeHost and "Green" or "White",
        label  = includeHost and "Include Host" or "Exclude Host",
    })
end
