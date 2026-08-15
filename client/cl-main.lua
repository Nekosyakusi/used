local QBCore = exports['qb-core']:GetCoreObject()

local SpawnedNPCs = {}
local ActiveBlips = {}
local DisplayedVehicles = {}
local IsUIOpen = false

local function DebugLog(...)
    if Config.Debug then
        print('^6[NS-UsedCarDealer:CLIENT]^7', ...)
    end
end

-- =============================================================
--  1. NUI 制御関数
-- =============================================================

function CloseAllUI()
    DebugLog('Closing all UI and disabling NUI focus')
    IsUIOpen = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
end

function OpenAuctionUI()
    DebugLog('OpenAuctionUI started. Setting NUI Focus true...')
    IsUIOpen = true
    SetNuiFocus(true, true)
    
    -- 先にUIを開いてローディング/初期表示
    SendNUIMessage({
        action = 'openAuctionView',
        auctions = {}
    })

    -- サーバーからオークションデータを取得して反映
    CreateThread(function()
        DebugLog('Requesting ns-usedcardealer:server:get-active-auctions...')
        local auctions = lib.callback.await('ns-usedcardealer:server:get-active-auctions', false) or {}
        DebugLog('Received active auctions count:', #auctions)
        SendNUIMessage({
            action = 'openAuctionView',
            auctions = auctions
        })
    end)
end

function OpenAuctionDetailModal(auctionData)
    if not auctionData then 
        DebugLog('OpenAuctionDetailModal: auctionData is nil')
        return 
    end
    DebugLog('OpenAuctionDetailModal for vehicle:', auctionData.plate)
    IsUIOpen = true
    SetNuiFocus(true, true)
    SendNUIMessage({
        action = 'openAuctionDetail',
        auction = auctionData
    })
end

function OpenListingUI()
    DebugLog('OpenListingUI started. Setting NUI Focus true...')
    IsUIOpen = true
    SetNuiFocus(true, true)

    SendNUIMessage({
        action = 'openListingView',
        vehicles = {},
        activeAuctions = {},
        config = {
            minDays = Config.Auction.MinDays,
            maxDays = Config.Auction.MaxDays,
            defaultDays = Config.Auction.DefaultDays
        }
    })

    CreateThread(function()
        DebugLog('Requesting company stored vehicles and active auctions...')
        local companyVehicles = lib.callback.await('ns-usedcardealer:server:get-company-stored-vehicles', false) or {}
        local activeAuctions = lib.callback.await('ns-usedcardealer:server:get-active-auctions', false) or {}
        DebugLog('Received company vehicles:', #companyVehicles, 'auctions:', #activeAuctions)

        SendNUIMessage({
            action = 'openListingView',
            vehicles = companyVehicles,
            activeAuctions = activeAuctions,
            config = {
                minDays = Config.Auction.MinDays,
                maxDays = Config.Auction.MaxDays,
                defaultDays = Config.Auction.DefaultDays
            }
        })
    end)
end

function OpenPickupUI()
    DebugLog('OpenPickupUI started. Requesting pickup vehicles...')
    CreateThread(function()
        local pickupVehicles = lib.callback.await('ns-usedcardealer:server:get-pickup-vehicles', false) or {}
        DebugLog('Received pickup vehicles count:', #pickupVehicles)
        if #pickupVehicles == 0 then
            lib.notify({ title = 'Redline 中古車', description = '受け取り可能な車両はありません。', type = 'info' })
            return
        end

        IsUIOpen = true
        SetNuiFocus(true, true)
        SendNUIMessage({
            action = 'openPickupView',
            vehicles = pickupVehicles
        })
    end)
end

function OpenAdminUI()
    DebugLog('OpenAdminUI started. Checking player job...')
    local pData = QBCore.Functions.GetPlayerData()
    if not pData or not pData.job or pData.job.name ~= Config.Job.Name then
        DebugLog('Permission denied: Player job is not', Config.Job.Name)
        lib.notify({ title = '権限エラー', description = 'アクセス権限がありません。', type = 'error' })
        return
    end

    IsUIOpen = true
    SetNuiFocus(true, true)
    SendNUIMessage({
        action = 'openAdminView',
        auctions = {},
        vehicles = {},
        prices = {},
        histories = { sales = {}, exports = {} },
        maxSlots = Config.DisplayLocations and #Config.DisplayLocations or 4,
        jobGrade = pData.job.grade and pData.job.grade.level or 0
    })

    CreateThread(function()
        DebugLog('Requesting admin data from server...')
        local activeAuctions = lib.callback.await('ns-usedcardealer:server:get-active-auctions', false) or {}
        local companyVehicles = lib.callback.await('ns-usedcardealer:server:get-company-stored-vehicles', false) or {}
        local prices = lib.callback.await('ns-usedcardealer:server:get-dealership-vehicles-prices', false) or {}
        local histories = lib.callback.await('ns-usedcardealer:server:get-histories', false) or { sales = {}, exports = {} }

        DebugLog('Received admin data: auctions=', #activeAuctions, 'vehicles=', #companyVehicles, 'prices=', #prices)

        SendNUIMessage({
            action = 'openAdminView',
            auctions = activeAuctions,
            vehicles = companyVehicles,
            prices = prices,
            histories = histories,
            maxSlots = Config.DisplayLocations and #Config.DisplayLocations or 4,
            jobGrade = pData.job.grade and pData.job.grade.level or 0
        })
    end)
end

-- =============================================================
--  2. NUI コールバック
-- =============================================================

RegisterNUICallback('closeUI', function(_, cb)
    DebugLog('NUI Callback: closeUI')
    CloseAllUI()
    cb('ok')
end)

RegisterNUICallback('placeBid', function(data, cb)
    DebugLog('NUI Callback: placeBid', json.encode(data))
    local res = lib.callback.await('ns-usedcardealer:server:place-bid', false, data)
    cb(res)
end)

RegisterNUICallback('instantBuy', function(data, cb)
    DebugLog('NUI Callback: instantBuy', json.encode(data))
    local res = lib.callback.await('ns-usedcardealer:server:instant-buy', false, data)
    cb(res)
end)

RegisterNUICallback('createAuction', function(data, cb)
    DebugLog('NUI Callback: createAuction', json.encode(data))
    local res = lib.callback.await('ns-usedcardealer:server:create-auction', false, data)
    cb(res)
end)

RegisterNUICallback('cancelAuction', function(data, cb)
    DebugLog('NUI Callback: cancelAuction', json.encode(data))
    local res = lib.callback.await('ns-usedcardealer:server:cancel-auction', false, data)
    cb(res)
end)

RegisterNUICallback('setVehicleDisplay', function(data, cb)
    DebugLog('NUI Callback: setVehicleDisplay', json.encode(data))
    local res = lib.callback.await('ns-usedcardealer:server:set-vehicle-display', false, data)
    cb(res)
end)

RegisterNUICallback('removeVehicleDisplay', function(data, cb)
    DebugLog('NUI Callback: removeVehicleDisplay', json.encode(data))
    local res = lib.callback.await('ns-usedcardealer:server:remove-vehicle-display', false, data)
    cb(res)
end)

RegisterNUICallback('adminReturnVehicle', function(data, cb)
    DebugLog('NUI Callback: adminReturnVehicle', json.encode(data))
    local res = lib.callback.await('ns-usedcardealer:server:admin-return-vehicle', false, data)
    cb(res)
end)

RegisterNUICallback('adminExportVehicle', function(data, cb)
    DebugLog('NUI Callback: adminExportVehicle', json.encode(data))
    local res = lib.callback.await('ns-usedcardealer:server:admin-export-vehicle', false, data)
    cb(res)
end)

RegisterNUICallback('saveVehiclePrice', function(data, cb)
    DebugLog('NUI Callback: saveVehiclePrice', json.encode(data))
    local res = lib.callback.await('ns-usedcardealer:server:save-vehicle-price', false, data)
    cb(res)
end)

RegisterNUICallback('getHistories', function(_, cb)
    DebugLog('NUI Callback: getHistories')
    local res = lib.callback.await('ns-usedcardealer:server:get-histories', false) or { sales = {}, exports = {} }
    cb(res)
end)

RegisterNUICallback('deleteHistoryItem', function(data, cb)
    DebugLog('NUI Callback: deleteHistoryItem', json.encode(data))
    local res = lib.callback.await('ns-usedcardealer:server:delete-history-item', false, data)
    cb(res)
end)

RegisterNUICallback('clearAllHistories', function(data, cb)
    DebugLog('NUI Callback: clearAllHistories', json.encode(data))
    local res = lib.callback.await('ns-usedcardealer:server:clear-all-histories', false, data)
    cb(res)
end)

RegisterNUICallback('claimVehicle', function(data, cb)
    DebugLog('NUI Callback: claimVehicle', json.encode(data))
    local res = lib.callback.await('ns-usedcardealer:server:get-pickup-vehicle-info', false, data)
    if res and res.success and res.vehicleData then
        local spawnSuccess, spawnMsg, vehEntity = SpawnClaimedVehicle(res.vehicleData)
        if spawnSuccess then
            lib.callback.await('ns-usedcardealer:server:confirm-pickup-vehicle', false, data)
            CloseAllUI()
            lib.notify({ title = 'Redline 中古車', description = '車両を受け取りました。', type = 'success' })
            cb({ success = true })
        else
            local stored = lib.callback.await('ns-usedcardealer:server:store-pickup-vehicle', false, data)
            if stored and stored.success then
                CloseAllUI()
                lib.notify({ title = 'Redline 中古車', description = stored.message, type = 'success' })
                cb({ success = true, message = stored.message })
            else
                lib.notify({ title = 'Redline 中古車', description = spawnMsg, type = 'error' })
                cb({ success = false, message = spawnMsg })
            end
        end
    else
        cb(res)
    end
end)

-- イベントハンドラー
RegisterNetEvent('ns-usedcardealer:client:open-auction-ui', OpenAuctionUI)
RegisterNetEvent('ns-usedcardealer:client:open-listing-ui', OpenListingUI)
RegisterNetEvent('ns-usedcardealer:client:open-pickup-ui', OpenPickupUI)
RegisterNetEvent('ns-usedcardealer:client:open-admin-ui', OpenAdminUI)
RegisterNetEvent('ns-usedcardealer:client:close-ui', CloseAllUI)

-- =============================================================
--  3. デバッグ用直接コマンド
-- =============================================================

RegisterCommand('uc_auction', function()
    DebugLog('Command /uc_auction triggered')
    OpenAuctionUI()
end, false)

RegisterCommand('uc_listing', function()
    DebugLog('Command /uc_listing triggered')
    OpenListingUI()
end, false)

RegisterCommand('uc_admin', function()
    DebugLog('Command /uc_admin triggered')
    OpenAdminUI()
end, false)

RegisterCommand('uc_pickup', function()
    DebugLog('Command /uc_pickup triggered')
    OpenPickupUI()
end, false)

-- =============================================================
--  4. 車両展示システム (Display Vehicles & ox_target)
-- =============================================================

local function ClearAllDisplayVehicles()
    for slotId, entity in pairs(DisplayedVehicles) do
        if DoesEntityExist(entity) then
            DebugLog('Deleting display vehicle at slot:', slotId)
            if GetResourceState('ox_target') == 'started' then
                exports.ox_target:removeLocalEntity(entity, 'usedcar_display_inspect')
            end
            DeleteEntity(entity)
        end
    end
    DisplayedVehicles = {}
end

local function SpawnDisplayVehicles()
    ClearAllDisplayVehicles()
    DebugLog('Spawning display vehicles from server...')

    CreateThread(function()
        local displays = lib.callback.await('ns-usedcardealer:server:get-displayed-vehicles', false) or {}
        DebugLog('Fetched display vehicles count:', #displays)

        for _, d in ipairs(displays) do
            local slotCoords = Config.DisplayLocations and Config.DisplayLocations[d.slot_id]
            if slotCoords and d.model then
                DebugLog('Spawning display vehicle at slot', d.slot_id, 'model:', d.model)
                local modelHash = type(d.model) == 'number' and d.model or GetHashKey(d.model)
                RequestModel(modelHash)
                local timeout = 0
                while not HasModelLoaded(modelHash) and timeout < 80 do
                    Wait(50)
                    timeout = timeout + 1
                end

                if HasModelLoaded(modelHash) then
                    local veh = CreateVehicle(modelHash, slotCoords.x, slotCoords.y, slotCoords.z, slotCoords.w, false, false)
                    SetModelAsNoLongerNeeded(modelHash)

                    SetEntityAsMissionEntity(veh, true, true)
                    SetVehicleDoorsLocked(veh, 2)
                    FreezeEntityPosition(veh, true)
                    SetEntityInvincible(veh, true)
                    SetVehicleEngineOn(veh, false, true, true)
                    SetVehicleNumberPlateText(veh, d.plate)

                    if d.mods and next(d.mods) ~= nil then
                        QBCore.Functions.SetVehicleProperties(veh, d.mods)
                    end

                    if GetResourceState('ox_target') == 'started' then
                        exports.ox_target:addLocalEntity(veh, {
                            {
                                name = 'usedcar_display_inspect',
                                icon = 'fas fa-gavel',
                                label = ('オークション情報を見る [%s]'):format(d.name or d.plate),
                                distance = 3.0,
                                onSelect = function()
                                    DebugLog('ox_target selected on display vehicle:', d.plate)
                                    OpenAuctionDetailModal(d)
                                end
                            }
                        })
                    end

                    DisplayedVehicles[d.slot_id] = veh
                end
            end
        end
    end)
end

RegisterNetEvent('ns-usedcardealer:client:sync-displays', function()
    DebugLog('Received ns-usedcardealer:client:sync-displays event')
    SpawnDisplayVehicles()
end)

-- =============================================================
--  5. NPC & Blip & ox_target 初期化
-- =============================================================

local function CreateBlips()
    local b = Config.Locations.AuctionNPC.blip
    if b and b.enabled then
        local coords = Config.Locations.AuctionNPC.coords
        local blip = AddBlipForCoord(coords.x, coords.y, coords.z)
        SetBlipSprite(blip, b.id or 523)
        SetBlipColour(blip, b.color or 5)
        SetBlipScale(blip, b.scale or 0.7)
        SetBlipAsShortRange(blip, true)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentString(b.label or 'Redline 中古車オークション')
        EndTextCommandSetBlipName(blip)
        ActiveBlips[#ActiveBlips+1] = blip
        DebugLog('Blip created at:', coords)
    end
end

local function SpawnPed(data)
    local modelHash = GetHashKey(data.model)
    RequestModel(modelHash)
    local timeout = 0
    while not HasModelLoaded(modelHash) and timeout < 100 do
        Wait(50)
        timeout = timeout + 1
    end

    if not HasModelLoaded(modelHash) then 
        DebugLog('Failed to load ped model:', data.model)
        return nil 
    end

    local ped = CreatePed(0, modelHash, data.coords.x, data.coords.y, data.coords.z - 1.0, data.coords.w, false, false)
    SetEntityAsMissionEntity(ped, true, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    FreezeEntityPosition(ped, true)
    SetEntityInvincible(ped, true)

    if data.scenario then
        TaskStartScenarioInPlace(ped, data.scenario, 0, true)
    end

    SetModelAsNoLongerNeeded(modelHash)
    SpawnedNPCs[#SpawnedNPCs+1] = ped
    DebugLog('Spawned NPC ped at:', data.coords)
    return ped
end

local function SetupNPCsAndTargets()
    DebugLog('Setting up NPCs and ox_target zones...')
    -- 1. オークション閲覧 NPC
    local auctionPed = SpawnPed(Config.Locations.AuctionNPC)
    if auctionPed and GetResourceState('ox_target') == 'started' then
        exports.ox_target:addLocalEntity(auctionPed, {
            {
                name = 'usedcar_auction_npc',
                icon = Config.Locations.AuctionNPC.target.icon or 'fas fa-gavel',
                label = Config.Locations.AuctionNPC.target.label or 'オークションを見る',
                distance = Config.Locations.AuctionNPC.target.distance or 2.5,
                onSelect = function()
                    DebugLog('ox_target selected: usedcar_auction_npc')
                    OpenAuctionUI()
                end
            }
        })
    end

    -- 2. 車両受取場所 NPC
    local pickupPed = SpawnPed(Config.Locations.PickupNPC)
    if pickupPed and GetResourceState('ox_target') == 'started' then
        exports.ox_target:addLocalEntity(pickupPed, {
            {
                name = 'usedcar_pickup_npc',
                icon = Config.Locations.PickupNPC.target.icon or 'fas fa-key',
                label = Config.Locations.PickupNPC.target.label or '落札・保管車両を受け取る',
                distance = Config.Locations.PickupNPC.target.distance or 2.5,
                onSelect = function()
                    DebugLog('ox_target selected: usedcar_pickup_npc')
                    OpenPickupUI()
                end
            }
        })
    end

    -- 3. 出品端末 (ox_target)
    if GetResourceState('ox_target') == 'started' then
        exports.ox_target:addBoxZone({
            coords = Config.Locations.ListingTerminal.coords,
            size = vec3(1.5, 1.5, 2.0),
            rotation = 0,
            options = {
                {
                    name = 'usedcar_listing_terminal',
                    icon = Config.Locations.ListingTerminal.target.icon or 'fas fa-car-side',
                    label = Config.Locations.ListingTerminal.target.label or '車両を出品する',
                    distance = Config.Locations.ListingTerminal.target.distance or 2.0,
                    groups = Config.Job.Name,
                    onSelect = function()
                        DebugLog('ox_target selected: usedcar_listing_terminal')
                        OpenListingUI()
                    end
                }
            }
        })

        -- 4. 管理者端末 (ox_target)
        exports.ox_target:addBoxZone({
            coords = Config.Locations.AdminTerminal.coords,
            size = vec3(1.5, 1.5, 2.0),
            rotation = 0,
            options = {
                {
                    name = 'usedcar_admin_terminal',
                    icon = Config.Locations.AdminTerminal.target.icon or 'fas fa-cogs',
                    label = Config.Locations.AdminTerminal.target.label or '中古車ディーラー管理画面',
                    distance = Config.Locations.AdminTerminal.target.distance or 2.0,
                    groups = Config.Job.Name,
                    onSelect = function()
                        DebugLog('ox_target selected: usedcar_admin_terminal')
                        OpenAdminUI()
                    end
                }
            }
        })
    end
end

-- =============================================================
--  6. 納車スポット & Eキー検出スレッド
-- =============================================================

CreateThread(function()
    DebugLog('Starting client main thread initialization...')
    CreateBlips()
    SetupNPCsAndTargets()
    SpawnDisplayVehicles()

    local bringCoords = Config.Locations.BringInPoint.coords
    local bringRadius = Config.Locations.BringInPoint.radius or 5.0

    local auctionCoords = vector3(Config.Locations.AuctionNPC.coords.x, Config.Locations.AuctionNPC.coords.y, Config.Locations.AuctionNPC.coords.z)
    local pickupCoords = vector3(Config.Locations.PickupNPC.coords.x, Config.Locations.PickupNPC.coords.y, Config.Locations.PickupNPC.coords.z)

    while true do
        local sleep = 1000
        local playerPed = PlayerPedId()
        local pCoords = GetEntityCoords(playerPed)

        if IsPedInAnyVehicle(playerPed, false) then
            local dist = #(pCoords - bringCoords)
            if dist < (bringRadius + 5.0) then
                sleep = 0
                if Config.Locations.BringInPoint.marker and Config.Locations.BringInPoint.marker.enabled then
                    local m = Config.Locations.BringInPoint.marker
                    DrawMarker(m.id, bringCoords.x, bringCoords.y, bringCoords.z - 0.9, 0, 0, 0, 0, 0, 0, m.size.x, m.size.y, m.size.z, m.color.r, m.color.g, m.color.b, m.color.a, false, false, 2, false, nil, nil, false)
                end

                if dist < bringRadius then
                    lib.showTextUI(Config.Locations.BringInPoint.prompt or '[E] 会社に納車する')
                    if IsControlJustPressed(0, 38) then
                        lib.hideTextUI()
                        DebugLog('E-Key pressed inside delivery zone')
                        ProcessVehicleDelivery()
                    end
                else
                    lib.hideTextUI()
                end
            end
        else
            local distAuction = #(pCoords - auctionCoords)
            local distPickup = #(pCoords - pickupCoords)

            if distAuction < 2.5 then
                sleep = 0
                lib.showTextUI(Config.Locations.AuctionNPC.prompt or '[E] オークションを見る')
                if IsControlJustPressed(0, 38) then
                    lib.hideTextUI()
                    DebugLog('E-Key pressed near Auction NPC')
                    OpenAuctionUI()
                end
            elseif distPickup < 2.5 then
                sleep = 0
                lib.showTextUI(Config.Locations.PickupNPC.prompt or '[E] 車両を受け取る')
                if IsControlJustPressed(0, 38) then
                    lib.hideTextUI()
                    DebugLog('E-Key pressed near Pickup NPC')
                    OpenPickupUI()
                end
            else
                if distAuction > 3.0 and distPickup > 3.0 then
                    lib.hideTextUI()
                end
            end
        end

        Wait(sleep)
    end
end)

function ProcessVehicleDelivery()
    local playerPed = PlayerPedId()
    local veh = GetVehiclePedIsIn(playerPed, false)
    if not veh or veh == 0 or GetPedInVehicleSeat(veh, -1) ~= playerPed then
        lib.notify({ title = 'Redline 中古車', description = '運転席に乗車している必要があります。', type = 'error' })
        return
    end

    local plate = GetVehicleNumberPlateText(veh)
    local modelHash = GetEntityModel(veh)
    local modelName = GetDisplayNameFromVehicleModel(modelHash)
    local labelName = GetLabelText(modelName)
    if labelName == 'NULL' then labelName = modelName end

    local vehicleClass = GetVehicleClass(veh)
    local classNames = {
        [0] = 'Compacts', [1] = 'Sedans', [2] = 'SUVs', [3] = 'Coupes',
        [4] = 'Muscle', [5] = 'Sports Classics', [6] = 'Sports', [7] = 'Super',
        [8] = 'Motorcycles', [9] = 'Off-road', [10] = 'Industrial', [11] = 'Utility',
        [12] = 'Vans', [13] = 'Cycles', [14] = 'Boats', [15] = 'Helicopters',
        [16] = 'Planes', [17] = 'Service', [18] = 'Emergency', [19] = 'Military',
        [20] = 'Commercial', [21] = 'Trains'
    }
    local className = classNames[vehicleClass] or 'Compacts'

    local props = QBCore.Functions.GetVehicleProperties(veh)
    DebugLog('Starting delivery progress bar for plate:', plate, 'model:', modelName)

    if lib.progressCircle({
        duration = 3000,
        position = 'bottom',
        label = '車両を会社に納車中...',
        useWhileDead = false,
        canCancel = true,
        disable = { car = true, move = true }
    }) then
        DebugLog('Progress bar finished, calling server deliver-vehicle callback...')
        local res = lib.callback.await('ns-usedcardealer:server:deliver-vehicle', false, {
            plate = plate,
            model = string.lower(modelName),
            name = labelName,
            className = className,
            props = props
        })
        DebugLog('Server deliver-vehicle response:', json.encode(res))

        if res and res.success then
            TaskLeaveVehicle(playerPed, veh, 0)
            Wait(1500)
            QBCore.Functions.DeleteVehicle(veh)
            lib.notify({ title = 'Redline 中古車', description = res.message, type = 'success' })
        else
            lib.notify({ title = 'Redline 中古車', description = (res and res.message) or '納車に失敗しました。', type = 'error' })
        end
    end
end

AddEventHandler('onResourceStop', function(resourceName)
    if GetCurrentResourceName() ~= resourceName then return end
    DebugLog('Resource stopping, cleaning up entities...')
    ClearAllDisplayVehicles()
    for _, ped in ipairs(SpawnedNPCs) do
        if DoesEntityExist(ped) then DeleteEntity(ped) end
    end
    for _, blip in ipairs(ActiveBlips) do
        if DoesBlipExist(blip) then RemoveBlip(blip) end
    end
end)
