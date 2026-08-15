local QBCore = exports['qb-core']:GetCoreObject()

-- =============================================================
--  車両スポーン & プロパティ適用処理
-- =============================================================

local function IsSpawnPointFree(coords, radius)
    return not IsPositionOccupied(coords.x, coords.y, coords.z, radius, false, true, true, false, false, 0, false)
end

function FindFreeSpawnPoint()
    local radius = (Config.Pickup and Config.Pickup.SpawnClearRadius) or 2.5
    local candidates = { Config.Locations.DeliverySpawnPoint }
    for _, coords in ipairs(Config.Locations.DeliverySpawnPointsAlt or {}) do
        candidates[#candidates+1] = coords
    end
    for _, coords in ipairs(candidates) do
        if IsSpawnPointFree(coords, radius) then return coords end
    end
    return nil
end

function SpawnClaimedVehicle(vehInfo)
    if not vehInfo or not vehInfo.model then return false, '車両データが無効です。' end

    local spawnCoords = FindFreeSpawnPoint()
    if not spawnCoords then
        return false, '車両の受け取り場所が塞がっています。'
    end

    local modelHash = type(vehInfo.model) == 'number' and vehInfo.model or GetHashKey(vehInfo.model)

    RequestModel(modelHash)
    local timeout = 0
    while not HasModelLoaded(modelHash) and timeout < 100 do
        Wait(50)
        timeout = timeout + 1
    end

    if not HasModelLoaded(modelHash) then
        return false, '車両モデルの読み込みに失敗しました。'
    end

    local veh = CreateVehicle(modelHash, spawnCoords.x, spawnCoords.y, spawnCoords.z, spawnCoords.w, true, false)
    SetModelAsNoLongerNeeded(modelHash)

    if not DoesEntityExist(veh) then
        return false, '車両のスポーンに失敗しました。'
    end

    local netId = NetworkGetNetworkIdFromEntity(veh)
    SetNetworkIdCanMigrate(netId, true)
    SetEntityAsMissionEntity(veh, true, true)

    -- プロパティの適用
    local props = vehInfo.mods
    if type(props) == 'string' then
        props = json.decode(props) or {}
    end

    if props and next(props) ~= nil then
        QBCore.Functions.SetVehicleProperties(veh, props)
    end

    -- ナンバープレートのセット
    if vehInfo.plate then
        SetVehicleNumberPlateText(veh, vehInfo.plate)
    end

    -- 燃料設定
    if Config.FuelSystem == 'ox_fuel' and GetResourceState('ox_fuel') == 'started' then
        Entity(veh).state.fuel = 100
    elseif GetResourceState('LegacyFuel') == 'started' then
        exports['LegacyFuel']:SetFuel(veh, 100.0)
    end

    -- 鍵の付与
    TriggerEvent('vehiclekeys:client:SetOwner', vehInfo.plate or GetVehicleNumberPlateText(veh))

    SetVehicleEngineOn(veh, true, true, false)
    return true, '車両を受け取りました。', veh
end
