ESX = exports['es_extended']:getSharedObject()

local placing = false
local previewObject = 0
local currentHeading = 0.0
local currentZOffset = 0.0
local currentProp = nil
local blockingObjects = {}
local placedProps = {}
local moveSpeed = 0.1
local rotationSpeed = 2.0

local showArrow = false
local selectedProp = nil

-- Menu RageUI
local mainMenu = RageUI.CreateMenu("", "Sélectionne un prop")
local manageMenu = RageUI.CreateSubMenu(mainMenu, "", "Gestion des props")
local mainOpen = false

mainMenu.Closed = function()
    mainOpen = false
    showArrow = false
    selectedProp = nil
end

-- Commande /props
RegisterCommand("props", function()
    local player = ESX.GetPlayerData()
    if not player.job or not isJobAllowed(player.job.name) then
        ESX.ShowNotification("~r~Vous n'avez pas la permission d'utiliser cette commande.")
        return
    end
    OpenPropsMenu()
end)

function isJobAllowed(jobName)
    for _, job in ipairs(CONFIG.ALLOWED_JOBS) do
        if jobName == job then return true end
    end
    return false
end

-- Ouvre le menu principal
function OpenPropsMenu()
    if mainOpen then
        RageUI.Visible(mainMenu, false)
        mainOpen = false
        showArrow = false
        selectedProp = nil
        return
    end

    mainOpen = true
    RageUI.Visible(mainMenu, true)

    CreateThread(function()
        while mainOpen do
            RageUI.IsVisible(mainMenu, function()
                RageUI.Separator("~b~Liste des props à placer")
                for i, prop in ipairs(CONFIG.PROPS) do
                    RageUI.Button(prop.label, "Appuie sur [E] pour placer ce prop", {}, true, {
                        onSelected = function()
                            StartPlacing(prop)
                        end
                    })
                end

                RageUI.Separator("~y~Gestion des props placés")
                RageUI.Button("Gestion des props", "Voir les props placés", {}, true, {}, manageMenu)
            end)

            RageUI.IsVisible(manageMenu, function()
                RageUI.Separator("~g~Props placés")
                if #placedProps == 0 then
                    RageUI.Separator("~y~Aucun prop placé")
                    showArrow = false
                    selectedProp = nil
                else
                    for i, obj in ipairs(placedProps) do
                        if DoesEntityExist(obj) then
                            RageUI.Button("Prop #" .. i, "Supprimer ce prop", {}, true, {
                                onActive = function()
                                    selectedProp = obj
                                    showArrow = true
                                end,
                                onSelected = function()
                                    DeleteEntity(obj)
                                    table.remove(placedProps, i)
                                    ESX.ShowNotification("~r~Prop supprimé !")
                                    showArrow = false
                                    selectedProp = nil
                                end
                            })
                        end
                    end
                end
            end, function()
                -- Quand on quitte le sous-menu, on cache la flèche
                showArrow = false
                selectedProp = nil
            end)

            Wait(0)
        end
    end)
end

-- Prévisualisation du prop au sol
function StartPlacing(prop)
    placing = true
    currentProp = prop
    currentHeading = GetEntityHeading(PlayerPedId())
    currentZOffset = 0.0

    local ped = PlayerPedId()
    local pos = GetEntityCoords(ped)
    local forward = GetEntityForwardVector(ped)
    local spawnPos = pos + forward * (CONFIG.PREVIEW_DISTANCE or 2.0)

    local model = GetHashKey(prop.model)
    RequestModel(model)
    while not HasModelLoaded(model) do Wait(10) end

    previewObject = CreateObject(model, spawnPos.x, spawnPos.y, spawnPos.z + 5.0, false, false, false)
    SetEntityAlpha(previewObject, 180, false)
    SetEntityCollision(previewObject, false, true)

    CreateThread(function()
        while placing do
            Wait(0)

            -- Désactiver toutes les touches Entrée et validation
            DisableControlAction(0, 18, true)  -- Entrée
            DisableControlAction(0, 201, true) -- Entrée alternative
            DisableControlAction(0, 176, true) -- Enter / A manette
            DisableControlAction(0, 191, true) -- Enter / Z manette

            local pedPos = GetEntityCoords(PlayerPedId())
            local forward = GetEntityForwardVector(PlayerPedId())
            local targetPos = pedPos + forward * (CONFIG.PREVIEW_DISTANCE or 2.0)

            -- Calculer Z du sol
            local groundZ = targetPos.z
            local _, z = GetGroundZFor_3dCoord(targetPos.x, targetPos.y, targetPos.z + 5.0, 0)
            if z then groundZ = z end

            SetEntityCoordsNoOffset(previewObject, targetPos.x, targetPos.y, groundZ + currentZOffset, true, true, true)
            SetEntityHeading(previewObject, currentHeading)

            -- Rotation
            if IsControlPressed(0, 174) then currentHeading = (currentHeading - CONFIG.HEADING_STEP) % 360 end
            if IsControlPressed(0, 175) then currentHeading = (currentHeading + CONFIG.HEADING_STEP) % 360 end

            -- Déplacement avant/arrière
            local objPos = GetEntityCoords(previewObject)
            local forwardVector = GetEntityForwardVector(previewObject)
            if IsControlPressed(0, 172) then
                SetEntityCoordsNoOffset(previewObject, objPos.x + forwardVector.x * moveSpeed, objPos.y + forwardVector.y * moveSpeed, objPos.z, true, true, true)
            end
            if IsControlPressed(0, 173) then
                SetEntityCoordsNoOffset(previewObject, objPos.x - forwardVector.x * moveSpeed, objPos.y - forwardVector.y * moveSpeed, objPos.z, true, true, true)
            end

            -- Monter / descendre
            if IsControlJustPressed(0, 32) then currentZOffset = math.min(currentZOffset + CONFIG.Z_STEP, CONFIG.MAX_Z) end
            if IsControlJustPressed(0, 8) then currentZOffset = math.max(currentZOffset - CONFIG.Z_STEP, CONFIG.MIN_Z) end

            -- Placer le prop avec E uniquement
            if IsControlJustPressed(0, 38) then
                PlaceProp(previewObject, currentProp)
                previewObject = 0
                currentProp = nil
                placing = false
            end

            -- Annuler placement avec Backspace
            if IsControlJustPressed(0, 177) then
                DeleteEntity(previewObject)
                previewObject = 0
                currentProp = nil
                placing = false
                ESX.ShowNotification("~r~Placement annulé")
            end
        end
    end)
end

-- Placement final + collision activée
function PlaceProp(obj, prop)
    local coords = GetEntityCoords(obj)
    local heading = GetEntityHeading(obj)

    DeleteEntity(obj)

    local model = GetHashKey(prop.model)
    RequestModel(model)
    while not HasModelLoaded(model) do Wait(10) end

    local newObj = CreateObject(model, coords.x, coords.y, coords.z, true, true, false)
    SetEntityHeading(newObj, heading)
    PlaceObjectOnGroundProperly(newObj)
    FreezeEntityPosition(newObj, true)
    SetEntityCollision(newObj, true, true)
    SetEntityAsMissionEntity(newObj, true, true)

    table.insert(placedProps, newObj)

    -- Despawn Peds et véhicules autour
    DespawnEntitiesAround(coords.x, coords.y, coords.z, 3.0)

    -- Navmesh blocking
    if prop.isBarrier and prop.navmeshSize then
        local s = prop.navmeshSize
        local blockId = AddNavmeshBlockingObject(coords.x, coords.y, coords.z, s[1], s[2], s[3], heading, false, 7)
        if blockId and blockId ~= 0 then
            table.insert(blockingObjects, blockId)
        end
    end

    ESX.ShowNotification("~g~Prop placé avec succès !")
end

-- Thread pour flèche sur prop sélectionné dans le menu de suppression
CreateThread(function()
    while true do
        Wait(0)
        if showArrow and selectedProp and DoesEntityExist(selectedProp) then
            local pos = GetEntityCoords(selectedProp)
            DrawMarker(6, pos.x, pos.y, pos.z + 1.0, 0, 0, 0, 0, 0, 0, 0.5, 0.5, 0.5, 255, 0, 0, 200, false, true, 2, false, nil, nil, false)
        end
    end
end)

-- Despawn Peds et véhicules
function DespawnEntitiesAround(x, y, z, radius)
    local peds = GetGamePool("CPed")
    for i = 1, #peds do
        local ped = peds[i]
        if not IsPedAPlayer(ped) then
            local pedPos = GetEntityCoords(ped)
            if #(vector3(x, y, z) - pedPos) <= radius then
                if IsPedInAnyVehicle(ped, false) then
                    local veh = GetVehiclePedIsIn(ped, false)
                    if DoesEntityExist(veh) then DeleteEntity(veh) end
                end
                DeleteEntity(ped)
            end
        end
    end

    local vehicles = GetGamePool("CVehicle")
    for i = 1, #vehicles do
        local veh = vehicles[i]
        if DoesEntityExist(veh) then
            local vehPos = GetEntityCoords(veh)
            local driver = GetPedInVehicleSeat(veh, -1)
            if driver == 0 or not IsPedAPlayer(driver) then
                if #(vector3(x, y, z) - vehPos) <= radius then
                    DeleteEntity(veh)
                end
            end
        end
    end
end

-- Natives navmesh
function AddNavmeshBlockingObject(x, y, z, width, length, height, heading, permanent, flags)
    return Citizen.InvokeNative(0xFCD5C8E06E502F5A, x, y, z, width, length, height, heading, permanent, flags)
end
function RemoveNavmeshBlockingObject(id)
    return Citizen.InvokeNative(0x46399A7895957C0E, id)
end

-- Nettoyage navmesh à l’arrêt de la ressource
AddEventHandler("onResourceStop", function(resource)
    if resource ~= GetCurrentResourceName() then return end
    for _, id in ipairs(blockingObjects) do
        RemoveNavmeshBlockingObject(id)
    end
end)
