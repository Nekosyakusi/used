local QBCore = exports['qb-core']:GetCoreObject()

local function DebugLog(...)
    if Config.Debug then
        print('^6[NS-UsedCarDealer:SERVER]^7', ...)
    end
end

-- =============================================================
--  2. DB初期化 & 自動マイグレーション
-- =============================================================

local function CheckAndAddColumn(tableName, columnName, columnDef)
    local check = MySQL.query.await([[
        SELECT COUNT(*) AS count 
        FROM information_schema.COLUMNS 
        WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = ? AND COLUMN_NAME = ?
    ]], { tableName, columnName })

    if check and check[1] and tonumber(check[1].count) == 0 then
        pcall(function()
            MySQL.query.await(('ALTER TABLE `%s` ADD COLUMN `%s` %s'):format(tableName, columnName, columnDef))
            DebugLog(('Added missing column: %s.%s'):format(tableName, columnName))
        end)
    end
end

CreateThread(function()
    Wait(500)
    DebugLog('Starting database verification...')
    local createQueries = {
        [[
            CREATE TABLE IF NOT EXISTS `usedcar_vehicles` (
                `id` INT(11) NOT NULL AUTO_INCREMENT,
                `plate` VARCHAR(20) NOT NULL,
                `vin` VARCHAR(50) DEFAULT NULL,
                `model` VARCHAR(50) NOT NULL DEFAULT '',
                `name` VARCHAR(100) NOT NULL DEFAULT '',
                `class_name` VARCHAR(50) NOT NULL DEFAULT 'Compacts',
                `original_owner_citizenid` VARCHAR(50) NOT NULL DEFAULT '',
                `original_owner_name` VARCHAR(100) DEFAULT NULL,
                `current_owner` VARCHAR(50) NOT NULL DEFAULT 'company',
                `seller_type` ENUM('player_owned', 'company_owned') NOT NULL DEFAULT 'company_owned',
                `stored_garage` VARCHAR(100) DEFAULT 'usedcar_lot',
                `mods` LONGTEXT DEFAULT NULL,
                `performance` LONGTEXT DEFAULT NULL,
                `base_price` INT(11) NOT NULL DEFAULT 0,
                `status` VARCHAR(50) NOT NULL DEFAULT 'company_stored',
                `image_url` LONGTEXT DEFAULT NULL,
                `delivered_by` VARCHAR(50) DEFAULT NULL,
                `delivered_at` DATETIME DEFAULT CURRENT_TIMESTAMP,
                `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP,
                PRIMARY KEY (`id`),
                UNIQUE KEY `uk_plate` (`plate`)
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
        ]],
        [[
            CREATE TABLE IF NOT EXISTS `usedcar_auctions` (
                `id` INT(11) NOT NULL AUTO_INCREMENT,
                `vehicle_id` INT(11) NOT NULL DEFAULT 0,
                `plate` VARCHAR(20) NOT NULL DEFAULT '',
                `min_price` INT(11) NOT NULL DEFAULT 0,
                `instant_price` INT(11) NOT NULL DEFAULT 0,
                `current_bid` INT(11) NOT NULL DEFAULT 0,
                `highest_bidder_citizenid` VARCHAR(50) DEFAULT NULL,
                `highest_bidder_name` VARCHAR(100) DEFAULT NULL,
                `highest_bidder_phone` VARCHAR(30) DEFAULT NULL,
                `duration_days` INT(11) NOT NULL DEFAULT 3,
                `start_time` DATETIME DEFAULT CURRENT_TIMESTAMP,
                `end_time` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
                `status` VARCHAR(50) NOT NULL DEFAULT 'active',
                `image_url` LONGTEXT DEFAULT NULL,
                `created_by` VARCHAR(50) DEFAULT NULL,
                `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP,
                PRIMARY KEY (`id`)
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
        ]],
        [[
            CREATE TABLE IF NOT EXISTS `usedcar_bids` (
                `id` INT(11) NOT NULL AUTO_INCREMENT,
                `auction_id` INT(11) NOT NULL,
                `plate` VARCHAR(20) NOT NULL,
                `bidder_citizenid` VARCHAR(50) NOT NULL,
                `bidder_name` VARCHAR(100) NOT NULL,
                `bidder_phone` VARCHAR(30) DEFAULT NULL,
                `bid_amount` INT(11) NOT NULL,
                `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP,
                PRIMARY KEY (`id`)
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
        ]],
        [[
            CREATE TABLE IF NOT EXISTS `usedcar_displays` (
                `slot_id` INT(11) NOT NULL,
                `auction_id` INT(11) NOT NULL,
                `vehicle_id` INT(11) NOT NULL,
                `plate` VARCHAR(20) NOT NULL,
                `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP,
                PRIMARY KEY (`slot_id`),
                UNIQUE KEY `uk_disp_plate` (`plate`)
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
        ]],
        [[
            CREATE TABLE IF NOT EXISTS `usedcar_sales` (
                `id` INT(11) NOT NULL AUTO_INCREMENT,
                `auction_id` INT(11) DEFAULT NULL,
                `vehicle_id` INT(11) DEFAULT NULL,
                `plate` VARCHAR(20) NOT NULL,
                `model` VARCHAR(50) NOT NULL,
                `name` VARCHAR(100) NOT NULL,
                `seller_citizenid` VARCHAR(50) DEFAULT NULL,
                `buyer_citizenid` VARCHAR(50) DEFAULT NULL,
                `sale_price` INT(11) NOT NULL DEFAULT 0,
                `sale_type` VARCHAR(50) NOT NULL DEFAULT 'bid_win',
                `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP,
                PRIMARY KEY (`id`)
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
        ]],
        [[
            CREATE TABLE IF NOT EXISTS `usedcar_exports` (
                `id` INT(11) NOT NULL AUTO_INCREMENT,
                `vehicle_id` INT(11) DEFAULT NULL,
                `plate` VARCHAR(20) NOT NULL,
                `model` VARCHAR(50) NOT NULL,
                `name` VARCHAR(100) NOT NULL,
                `export_price` INT(11) NOT NULL DEFAULT 0,
                `exported_by_citizenid` VARCHAR(50) DEFAULT NULL,
                `exported_by_name` VARCHAR(100) DEFAULT NULL,
                `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP,
                PRIMARY KEY (`id`)
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
        ]],
        [[
            CREATE TABLE IF NOT EXISTS `usedcar_price_settings` (
                `model` VARCHAR(50) NOT NULL,
                `custom_price` INT(11) NOT NULL DEFAULT 0,
                `updated_by` VARCHAR(50) DEFAULT NULL,
                `updated_at` DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
                PRIMARY KEY (`model`)
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
        ]],
        [[
            CREATE TABLE IF NOT EXISTS `usedcar_pickup_queue` (
                `id` INT(11) NOT NULL AUTO_INCREMENT,
                `plate` VARCHAR(20) NOT NULL,
                `recipient_citizenid` VARCHAR(50) NOT NULL,
                `recipient_name` VARCHAR(100) DEFAULT NULL,
                `reason` VARCHAR(50) NOT NULL DEFAULT 'auction_won',
                `vehicle_data` LONGTEXT NOT NULL,
                `is_claimed` TINYINT(1) NOT NULL DEFAULT 0,
                `claimed_at` DATETIME DEFAULT NULL,
                `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP,
                PRIMARY KEY (`id`),
                UNIQUE KEY `uk_pickup_plate` (`plate`)
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
        ]]
    }

    for _, query in ipairs(createQueries) do
        MySQL.query.await(query)
    end

    CheckAndAddColumn('usedcar_vehicles', 'model', 'VARCHAR(50) NOT NULL DEFAULT \'\'')
    CheckAndAddColumn('usedcar_vehicles', 'name', 'VARCHAR(100) NOT NULL DEFAULT \'\'')
    CheckAndAddColumn('usedcar_vehicles', 'class_name', 'VARCHAR(50) NOT NULL DEFAULT \'Compacts\'')
    CheckAndAddColumn('usedcar_vehicles', 'original_owner_citizenid', 'VARCHAR(50) NOT NULL DEFAULT \'\'')
    CheckAndAddColumn('usedcar_vehicles', 'original_owner_name', 'VARCHAR(100) DEFAULT NULL')
    CheckAndAddColumn('usedcar_vehicles', 'current_owner', 'VARCHAR(50) NOT NULL DEFAULT \'company\'')
    CheckAndAddColumn('usedcar_vehicles', 'seller_type', 'VARCHAR(50) NOT NULL DEFAULT \'company_owned\'')
    CheckAndAddColumn('usedcar_vehicles', 'stored_garage', 'VARCHAR(100) DEFAULT \'usedcar_lot\'')
    CheckAndAddColumn('usedcar_vehicles', 'mods', 'LONGTEXT DEFAULT NULL')
    CheckAndAddColumn('usedcar_vehicles', 'performance', 'LONGTEXT DEFAULT NULL')
    CheckAndAddColumn('usedcar_vehicles', 'base_price', 'INT(11) NOT NULL DEFAULT 0')
    CheckAndAddColumn('usedcar_vehicles', 'status', 'VARCHAR(50) NOT NULL DEFAULT \'company_stored\'')
    CheckAndAddColumn('usedcar_vehicles', 'image_url', 'LONGTEXT DEFAULT NULL')
    CheckAndAddColumn('usedcar_vehicles', 'delivered_by', 'VARCHAR(50) DEFAULT NULL')
    CheckAndAddColumn('usedcar_vehicles', 'delivered_at', 'DATETIME DEFAULT CURRENT_TIMESTAMP')

    CheckAndAddColumn('usedcar_auctions', 'vehicle_id', 'INT(11) NOT NULL DEFAULT 0')
    CheckAndAddColumn('usedcar_auctions', 'plate', 'VARCHAR(20) NOT NULL DEFAULT \'\'')
    CheckAndAddColumn('usedcar_auctions', 'min_price', 'INT(11) NOT NULL DEFAULT 0')
    CheckAndAddColumn('usedcar_auctions', 'instant_price', 'INT(11) NOT NULL DEFAULT 0')
    CheckAndAddColumn('usedcar_auctions', 'current_bid', 'INT(11) NOT NULL DEFAULT 0')
    CheckAndAddColumn('usedcar_auctions', 'highest_bidder_citizenid', 'VARCHAR(50) DEFAULT NULL')
    CheckAndAddColumn('usedcar_auctions', 'highest_bidder_name', 'VARCHAR(100) DEFAULT NULL')
    CheckAndAddColumn('usedcar_auctions', 'highest_bidder_phone', 'VARCHAR(30) DEFAULT NULL')
    CheckAndAddColumn('usedcar_auctions', 'duration_days', 'INT(11) NOT NULL DEFAULT 3')
    CheckAndAddColumn('usedcar_auctions', 'start_time', 'DATETIME DEFAULT CURRENT_TIMESTAMP')
    CheckAndAddColumn('usedcar_auctions', 'end_time', 'DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP')
    CheckAndAddColumn('usedcar_auctions', 'status', 'VARCHAR(50) NOT NULL DEFAULT \'active\'')
    CheckAndAddColumn('usedcar_auctions', 'image_url', 'LONGTEXT DEFAULT NULL')
    CheckAndAddColumn('usedcar_auctions', 'created_by', 'VARCHAR(50) DEFAULT NULL')

    print('^2[NS-UsedCarDealer]^7 Database initialized and verified successfully.')
end)

-- =============================================================
--  ヘルパー関数
-- =============================================================

local function GetPlayerJob(src)
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return nil, 0 end
    local job = Player.PlayerData.job
    return job.name, (job.grade and job.grade.level or 0)
end

local function HasJobPermission(src, permType)
    local jobName, grade = GetPlayerJob(src)
    DebugLog('Permission check src:', src, 'job:', jobName, 'grade:', grade, 'need perm:', permType)
    if jobName ~= Config.Job.Name then return false end
    local perms = Config.Job.Permissions[grade]
    if not perms then return false end
    return perms[permType] == true
end

-- =============================================================
--  1. 納車フロー
-- =============================================================

lib.callback.register('ns-usedcardealer:server:deliver-vehicle', function(source, data)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return { success = false, message = 'プレイヤー情報が見つかりません。' } end

    if not HasJobPermission(src, 'CanDeliver') then
        return { success = false, message = ('この操作は %s 職のみ実行可能です。'):format(Config.Job.Label or Config.Job.Name) }
    end

    local plate = string.gsub(data.plate or '', '^%s*(.-)%s*$', '%1')
    local model = string.lower(data.model or '')
    local vehName = data.name or model
    local className = data.className or 'Compacts'
    local props = data.props or {}

    DebugLog('Processing vehicle delivery on server for plate:', plate, 'model:', model)

    local pVeh = MySQL.query.await('SELECT * FROM player_vehicles WHERE plate = ? LIMIT 1', { plate })
    local originalOwner = 'unknown'
    local originalOwnerName = '不明'

    if pVeh and pVeh[1] then
        originalOwner = pVeh[1].citizenid
        local ownerPlayer = QBCore.Functions.GetPlayerByCitizenId(originalOwner)
        if ownerPlayer then
            originalOwnerName = ('%s %s'):format(ownerPlayer.PlayerData.charinfo.firstname, ownerPlayer.PlayerData.charinfo.lastname)
        else
            local ownerRow = MySQL.query.await('SELECT charinfo FROM players WHERE citizenid = ? LIMIT 1', { originalOwner })
            if ownerRow and ownerRow[1] and ownerRow[1].charinfo then
                local ci = json.decode(ownerRow[1].charinfo)
                if ci then originalOwnerName = ('%s %s'):format(ci.firstname, ci.lastname) end
            end
        end
    end

    if originalOwner == 'unknown' or not originalOwner or originalOwner == '' then
        return { success = false, message = '持ち主が確認できない車両は納車できません。' }
    end

    local performance = ParseVehiclePerformance(props.mods or props)
    local discountedPrice, dealershipPrice, minBid, instant = GetVehiclePrices(model)

    if Config.Delivery and Config.Delivery.TransferToCompany then
        MySQL.update.await([[
            UPDATE player_vehicles
            SET citizenid = ?, garage_id = ?, in_garage = 1, state = 1
            WHERE plate = ?
        ]], {
            Config.Delivery.CompanyCitizenId or 'redline_company',
            Config.Delivery.CompanyGarage or 'usedcar_lot',
            plate
        })
    else
        MySQL.query.await('DELETE FROM player_vehicles WHERE plate = ?', { plate })
    end

    MySQL.insert.await([[
        INSERT INTO usedcar_vehicles 
        (plate, model, name, class_name, original_owner_citizenid, original_owner_name, current_owner, seller_type, stored_garage, mods, performance, base_price, status, delivered_by)
        VALUES (?, ?, ?, ?, ?, ?, 'company', 'company_owned', 'usedcar_lot', ?, ?, ?, 'company_stored', ?)
        ON DUPLICATE KEY UPDATE
        model = VALUES(model),
        name = VALUES(name),
        class_name = VALUES(class_name),
        original_owner_citizenid = VALUES(original_owner_citizenid),
        original_owner_name = VALUES(original_owner_name),
        current_owner = 'company',
        seller_type = 'company_owned',
        stored_garage = 'usedcar_lot',
        mods = VALUES(mods),
        performance = VALUES(performance),
        base_price = VALUES(base_price),
        status = 'company_stored',
        delivered_by = VALUES(delivered_by),
        delivered_at = NOW()
    ]], {
        plate,
        model,
        vehName,
        className,
        originalOwner,
        originalOwnerName,
        json.encode(props),
        json.encode(performance),
        discountedPrice,
        Player.PlayerData.citizenid
    })

    return {
        success = true,
        message = ('車両 [%s] を会社に納車しました。'):format(plate)
    }
end)

-- =============================================================
--  2. 出品端末 & オークション管理
-- =============================================================

lib.callback.register('ns-usedcardealer:server:get-company-stored-vehicles', function(source)
    DebugLog('Callback: get-company-stored-vehicles')
    local rows = MySQL.query.await([[
        SELECT * FROM usedcar_vehicles 
        WHERE status = 'company_stored' 
        ORDER BY delivered_at DESC
    ]])
    for _, v in ipairs(rows or {}) do
        if v.performance and type(v.performance) == 'string' then
            v.performance = json.decode(v.performance)
        end
    end
    DebugLog('Found company stored vehicles:', #(rows or {}))
    return rows or {}
end)

lib.callback.register('ns-usedcardealer:server:create-auction', function(source, data)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return { success = false, message = 'プレイヤー情報が見つかりません。' } end

    if not HasJobPermission(src, 'CanList') then
        return { success = false, message = '出品する権限がありません。' }
    end

    local vehicleId = tonumber(data.vehicleId)
    local minPrice = tonumber(data.minPrice) or 0
    local instantPrice = tonumber(data.instantPrice) or 0
    local durationDays = tonumber(data.durationDays) or Config.Auction.DefaultDays
    local imageUrl = data.imageUrl or ''

    if durationDays < Config.Auction.MinDays or durationDays > Config.Auction.MaxDays then
        durationDays = Config.Auction.DefaultDays
    end

    local veh = MySQL.query.await('SELECT * FROM usedcar_vehicles WHERE id = ? AND status = \'company_stored\' LIMIT 1', { vehicleId })
    if not veh or not veh[1] then
        return { success = false, message = '指定された車両は出品できません。' }
    end

    local vehicleData = veh[1]
    local plate = vehicleData.plate

    local auctionId = MySQL.insert.await([[
        INSERT INTO usedcar_auctions 
        (vehicle_id, plate, min_price, instant_price, current_bid, duration_days, start_time, end_time, status, image_url, created_by)
        VALUES (?, ?, ?, ?, ?, ?, NOW(), DATE_ADD(NOW(), INTERVAL ? DAY), 'active', ?, ?)
    ]], {
        vehicleId,
        plate,
        minPrice,
        instantPrice,
        minPrice,
        durationDays,
        durationDays,
        imageUrl,
        Player.PlayerData.citizenid
    })

    MySQL.update.await('UPDATE usedcar_vehicles SET status = \'on_auction\', image_url = ? WHERE id = ?', { imageUrl, vehicleId })

    return { success = true, message = ('車両 [%s] をオークションに出品しました。'):format(plate), auctionId = auctionId }
end)

lib.callback.register('ns-usedcardealer:server:cancel-auction', function(source, data)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return { success = false, message = 'プレイヤー情報が見つかりません。' } end

    if not HasJobPermission(src, 'CanCancelAuction') then
        return { success = false, message = 'オークションをキャンセルする権限がありません。' }
    end

    local auctionId = tonumber(data.auctionId)
    local auction = MySQL.query.await('SELECT a.*, v.original_owner_citizenid FROM usedcar_auctions a JOIN usedcar_vehicles v ON v.id = a.vehicle_id WHERE a.id = ? AND a.status = \'active\' LIMIT 1', { auctionId })

    if not auction or not auction[1] then
        return { success = false, message = '対象のオークションが見つかりません。' }
    end

    local aData = auction[1]
    local plate = aData.plate

    MySQL.query.await('DELETE FROM usedcar_displays WHERE auction_id = ?', { auctionId })
    TriggerClientEvent('ns-usedcardealer:client:sync-displays', -1)

    MySQL.update.await('UPDATE usedcar_auctions SET status = \'cancelled\' WHERE id = ?', { auctionId })
    MySQL.update.await('UPDATE usedcar_vehicles SET status = \'company_stored\' WHERE id = ?', { aData.vehicle_id })

    if aData.highest_bidder_citizenid then
        SendLBphoneSMS(aData.highest_bidder_citizenid, Config.SMS.Templates.AuctionCancelledBidder(plate))
    end

    if aData.original_owner_citizenid and aData.original_owner_citizenid ~= 'unknown' then
        SendLBphoneSMS(aData.original_owner_citizenid, Config.SMS.Templates.AuctionCancelledOwner(plate))
    end

    return { success = true, message = ('オークション [%s] をキャンセルしました。'):format(plate) }
end)

-- =============================================================
--  3. 車両展示機能
-- =============================================================

lib.callback.register('ns-usedcardealer:server:get-displayed-vehicles', function(source)
    DebugLog('Callback: get-displayed-vehicles')
    local rows = MySQL.query.await([[
        SELECT 
            d.slot_id,
            d.auction_id,
            d.vehicle_id,
            d.plate,
            a.min_price,
            a.instant_price,
            a.current_bid,
            UNIX_TIMESTAMP(a.end_time) * 1000 AS end_time_ms,
            v.model,
            v.name,
            v.class_name,
            v.mods,
            v.performance,
            v.image_url
        FROM usedcar_displays d
        JOIN usedcar_auctions a ON a.id = d.auction_id
        JOIN usedcar_vehicles v ON v.id = d.vehicle_id
        WHERE a.status = 'active' AND a.end_time > NOW()
    ]])

    for _, r in ipairs(rows or {}) do
        if r.mods and type(r.mods) == 'string' then
            r.mods = json.decode(r.mods)
        end
        if r.performance and type(r.performance) == 'string' then
            r.performance = json.decode(r.performance)
        end
    end
    DebugLog('Found displayed vehicles count:', #(rows or {}))
    return rows or {}
end)

lib.callback.register('ns-usedcardealer:server:set-vehicle-display', function(source, data)
    local src = source
    if not HasJobPermission(src, 'CanDisplay') then
        return { success = false, message = '車両を展示する権限がありません。' }
    end

    local auctionId = tonumber(data.auctionId)
    local slotId = tonumber(data.slotId) or 1

    local auction = MySQL.query.await('SELECT * FROM usedcar_auctions WHERE id = ? AND status = \'active\' LIMIT 1', { auctionId })
    if not auction or not auction[1] then
        return { success = false, message = '対象のオークションが見つかりません。' }
    end

    local aData = auction[1]

    MySQL.insert.await([[
        INSERT INTO usedcar_displays (slot_id, auction_id, vehicle_id, plate)
        VALUES (?, ?, ?, ?)
        ON DUPLICATE KEY UPDATE
        auction_id = VALUES(auction_id),
        vehicle_id = VALUES(vehicle_id),
        plate = VALUES(plate)
    ]], { slotId, auctionId, aData.vehicle_id, aData.plate })

    TriggerClientEvent('ns-usedcardealer:client:sync-displays', -1)
    DebugLog('Set vehicle display plate:', aData.plate, 'at slot:', slotId)

    return { success = true, message = ('車両 [%s] をスロット %d に展示しました。'):format(aData.plate, slotId) }
end)

lib.callback.register('ns-usedcardealer:server:remove-vehicle-display', function(source, data)
    local src = source
    if not HasJobPermission(src, 'CanDisplay') then
        return { success = false, message = '展示を解除する権限がありません。' }
    end

    local slotId = tonumber(data.slotId)
    MySQL.query.await('DELETE FROM usedcar_displays WHERE slot_id = ?', { slotId })
    TriggerClientEvent('ns-usedcardealer:client:sync-displays', -1)
    DebugLog('Removed vehicle display at slot:', slotId)

    return { success = true, message = ('スロット %d の展示を解除しました。'):format(slotId) }
end)

-- =============================================================
--  4. オークション閲覧 & 入札・即決フロー
-- =============================================================

lib.callback.register('ns-usedcardealer:server:get-active-auctions', function(source)
    DebugLog('Callback: get-active-auctions')
    local rows = MySQL.query.await([[
        SELECT 
            a.id AS auction_id,
            a.vehicle_id,
            a.plate,
            a.min_price,
            a.instant_price,
            a.current_bid,
            a.highest_bidder_citizenid,
            a.highest_bidder_name,
            a.duration_days,
            a.start_time,
            a.end_time,
            UNIX_TIMESTAMP(a.end_time) * 1000 AS end_time_ms,
            COALESCE(NULLIF(a.image_url, ''), v.image_url) AS image_url,
            v.model,
            v.name,
            v.class_name,
            v.performance,
            v.base_price,
            (SELECT slot_id FROM usedcar_displays d WHERE d.auction_id = a.id LIMIT 1) AS display_slot
        FROM usedcar_auctions a
        JOIN usedcar_vehicles v ON v.id = a.vehicle_id
        WHERE a.status = 'active' AND a.end_time > NOW()
        ORDER BY a.end_time ASC
    ]])

    for _, r in ipairs(rows or {}) do
        if r.performance and type(r.performance) == 'string' then
            r.performance = json.decode(r.performance)
        end
    end
    DebugLog('Found active auctions count:', #(rows or {}))
    return rows or {}
end)

lib.callback.register('ns-usedcardealer:server:place-bid', function(source, data)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return { success = false, message = 'プレイヤー情報が見つかりません。' } end

    local auctionId = tonumber(data.auctionId)
    local bidAmount = tonumber(data.bidAmount) or 0

    local auction = MySQL.query.await('SELECT * FROM usedcar_auctions WHERE id = ? AND status = \'active\' AND end_time > NOW() LIMIT 1', { auctionId })
    if not auction or not auction[1] then
        return { success = false, message = 'オークションが見つからないか、既に終了しています。' }
    end

    local aData = auction[1]
    local plate = aData.plate
    local minRequired = (aData.current_bid > 0) and (aData.current_bid + 1000) or aData.min_price

    if bidAmount < minRequired then
        return { success = false, message = ('入札金額が低すぎます。$%s 以上で入札してください。'):format(lib.math.groupdigits(minRequired)) }
    end

    local bidderCitizenId = Player.PlayerData.citizenid
    local bidderName = ('%s %s'):format(Player.PlayerData.charinfo.firstname, Player.PlayerData.charinfo.lastname)
    local bidderPhone = Player.PlayerData.charinfo.phone or ''

    local prevBidderCitizenId = aData.highest_bidder_citizenid
    if prevBidderCitizenId and prevBidderCitizenId ~= bidderCitizenId then
        SendLBphoneSMS(prevBidderCitizenId, Config.SMS.Templates.Outbid(plate, bidAmount))
    end

    MySQL.insert.await([[
        INSERT INTO usedcar_bids (auction_id, plate, bidder_citizenid, bidder_name, bidder_phone, bid_amount)
        VALUES (?, ?, ?, ?, ?, ?)
    ]], { auctionId, plate, bidderCitizenId, bidderName, bidderPhone, bidAmount })

    MySQL.update.await([[
        UPDATE usedcar_auctions 
        SET current_bid = ?, highest_bidder_citizenid = ?, highest_bidder_name = ?, highest_bidder_phone = ?
        WHERE id = ?
    ]], { bidAmount, bidderCitizenId, bidderName, bidderPhone, auctionId })

    SendLBphoneSMS(bidderCitizenId, Config.SMS.Templates.BidSuccess(plate, bidAmount))

    return { success = true, message = ('車両 [%s] に $%s で入札しました。'):format(plate, lib.math.groupdigits(bidAmount)) }
end)

lib.callback.register('ns-usedcardealer:server:instant-buy', function(source, data)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return { success = false, message = 'プレイヤー情報が見つかりません。' } end

    local auctionId = tonumber(data.auctionId)
    local auction = MySQL.query.await([[
        SELECT a.*, v.model, v.name, v.original_owner_citizenid, v.mods, v.performance 
        FROM usedcar_auctions a 
        JOIN usedcar_vehicles v ON v.id = a.vehicle_id 
        WHERE a.id = ? AND a.status = 'active' LIMIT 1
    ]], { auctionId })

    if not auction or not auction[1] then
        return { success = false, message = 'オークションが見つからないか、既に終了しています。' }
    end

    local aData = auction[1]
    local plate = aData.plate
    local instantPrice = aData.instant_price
    local buyerCitizenId = Player.PlayerData.citizenid

    if instantPrice <= 0 then
        return { success = false, message = 'この車両には即決価格が設定されていません。' }
    end

    MySQL.query.await('DELETE FROM usedcar_displays WHERE auction_id = ?', { auctionId })
    TriggerClientEvent('ns-usedcardealer:client:sync-displays', -1)

    local debitSuccess = DebitPlayerBankOrInvoice(buyerCitizenId, instantPrice, ('即決落札 [%s]'):format(plate))
    if debitSuccess then
        SendLBphoneSMS(buyerCitizenId, Config.SMS.Templates.DebitNotification(plate, instantPrice))
        SendLBphoneSMS(buyerCitizenId, Config.SMS.Templates.AuctionWon(plate, instantPrice))
    else
        SendLBphoneSMS(buyerCitizenId, Config.SMS.Templates.AuctionWonInvoice(plate, instantPrice))
    end

    if aData.original_owner_citizenid and aData.original_owner_citizenid ~= 'unknown' then
        SendLBphoneSMS(aData.original_owner_citizenid, Config.SMS.Templates.OwnerSold(plate, instantPrice))
    end

    MySQL.update.await('UPDATE usedcar_auctions SET status = \'sold_instant\', current_bid = ?, highest_bidder_citizenid = ? WHERE id = ?', { instantPrice, buyerCitizenId, auctionId })
    MySQL.update.await('UPDATE usedcar_vehicles SET status = \'pending_pickup\', current_owner = ? WHERE id = ?', { buyerCitizenId, aData.vehicle_id })

    MySQL.insert.await([[
        INSERT INTO usedcar_sales (auction_id, vehicle_id, plate, model, name, seller_citizenid, buyer_citizenid, sale_price, sale_type)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, 'instant_buy')
    ]], { auctionId, aData.vehicle_id, plate, aData.model, aData.name, aData.original_owner_citizenid, buyerCitizenId, instantPrice })

    MySQL.insert.await([[
        INSERT INTO usedcar_pickup_queue (plate, recipient_citizenid, recipient_name, reason, vehicle_data)
        VALUES (?, ?, ?, 'instant_won', ?)
        ON DUPLICATE KEY UPDATE
        recipient_citizenid = VALUES(recipient_citizenid),
        recipient_name = VALUES(recipient_name),
        reason = VALUES(reason),
        vehicle_data = VALUES(vehicle_data),
        is_claimed = 0,
        claimed_at = NULL
    ]], {
        plate,
        buyerCitizenId,
        ('%s %s'):format(Player.PlayerData.charinfo.firstname, Player.PlayerData.charinfo.lastname),
        json.encode({
            plate = plate,
            model = aData.model,
            name = aData.name,
            mods = aData.mods,
            performance = aData.performance
        })
    })

    return { success = true, message = ('車両 [%s] を即決落札しました。受取NPCから車両を受け取ってください。'):format(plate) }
end)

-- =============================================================
--  5. 期限切れ自動判定スレッド (60秒ごと)
-- =============================================================

CreateThread(function()
    while true do
        Wait(Config.Auction.CheckIntervalMs or 60000)

        local expiredAuctions = MySQL.query.await([[
            SELECT a.*, v.model, v.name, v.original_owner_citizenid, v.mods, v.performance, v.base_price
            FROM usedcar_auctions a
            JOIN usedcar_vehicles v ON v.id = a.vehicle_id
            WHERE a.status = 'active' AND a.end_time <= NOW()
        ]])

        if expiredAuctions and #expiredAuctions > 0 then
            DebugLog('Checking expired auctions, found:', #expiredAuctions)
        end

        for _, aData in ipairs(expiredAuctions or {}) do
            local auctionId = aData.id
            local plate = aData.plate
            local vehicleId = aData.vehicle_id

            MySQL.query.await('DELETE FROM usedcar_displays WHERE auction_id = ?', { auctionId })
            TriggerClientEvent('ns-usedcardealer:client:sync-displays', -1)

            if aData.highest_bidder_citizenid and aData.current_bid > 0 then
                local winnerCitizenId = aData.highest_bidder_citizenid
                local winAmount = aData.current_bid

                local debitOk = DebitPlayerBankOrInvoice(winnerCitizenId, winAmount, ('オークション落札 [%s]'):format(plate))
                if debitOk then
                    SendLBphoneSMS(winnerCitizenId, Config.SMS.Templates.DebitNotification(plate, winAmount))
                    SendLBphoneSMS(winnerCitizenId, Config.SMS.Templates.AuctionWon(plate, winAmount))
                else
                    SendLBphoneSMS(winnerCitizenId, Config.SMS.Templates.AuctionWonInvoice(plate, winAmount))
                end

                if aData.original_owner_citizenid and aData.original_owner_citizenid ~= 'unknown' then
                    SendLBphoneSMS(aData.original_owner_citizenid, Config.SMS.Templates.OwnerSold(plate, winAmount))
                end

                MySQL.update.await('UPDATE usedcar_auctions SET status = \'sold_bid\' WHERE id = ?', { auctionId })
                MySQL.update.await('UPDATE usedcar_vehicles SET status = \'pending_pickup\', current_owner = ? WHERE id = ?', { winnerCitizenId, vehicleId })

                MySQL.insert.await([[
                    INSERT INTO usedcar_sales (auction_id, vehicle_id, plate, model, name, seller_citizenid, buyer_citizenid, sale_price, sale_type)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, 'bid_win')
                ]], { auctionId, vehicleId, plate, aData.model, aData.name, aData.original_owner_citizenid, winnerCitizenId, winAmount })

                MySQL.insert.await([[
                    INSERT INTO usedcar_pickup_queue (plate, recipient_citizenid, recipient_name, reason, vehicle_data)
                    VALUES (?, ?, ?, 'auction_won', ?)
                    ON DUPLICATE KEY UPDATE
                    recipient_citizenid = VALUES(recipient_citizenid),
                    recipient_name = VALUES(recipient_name),
                    reason = VALUES(reason),
                    vehicle_data = VALUES(vehicle_data),
                    is_claimed = 0,
                    claimed_at = NULL
                ]], {
                    plate,
                    winnerCitizenId,
                    aData.highest_bidder_name or '落札者様',
                    json.encode({
                        plate = plate,
                        model = aData.model,
                        name = aData.name,
                        mods = aData.mods,
                        performance = aData.performance
                    })
                })
            else
                local origOwner = aData.original_owner_citizenid
                local minPrice = aData.min_price or aData.base_price

                if origOwner and origOwner ~= 'unknown' then
                    SendLBphoneSMS(origOwner, Config.SMS.Templates.ExpiredNoBid(plate, minPrice))
                    SendMoneyToPlayerBank(origOwner, minPrice)
                    RemoveSocietyMoney(minPrice)
                end

                MySQL.update.await('UPDATE usedcar_auctions SET status = \'expired_nobid\' WHERE id = ?', { auctionId })
                MySQL.update.await('UPDATE usedcar_vehicles SET status = \'company_stored\' WHERE id = ?', { vehicleId })
            end
        end
    end
end)

-- =============================================================
--  6. 受取・管理者フロー
-- =============================================================

lib.callback.register('ns-usedcardealer:server:get-pickup-vehicles', function(source)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return {} end

    DebugLog('Callback: get-pickup-vehicles for:', Player.PlayerData.citizenid)
    local rows = MySQL.query.await([[
        SELECT * FROM usedcar_pickup_queue 
        WHERE recipient_citizenid = ? AND is_claimed = 0 
        ORDER BY created_at DESC
    ]], { Player.PlayerData.citizenid })

    for _, r in ipairs(rows or {}) do
        if r.vehicle_data and type(r.vehicle_data) == 'string' then
            r.vehicle_data = json.decode(r.vehicle_data)
        end
    end
    DebugLog('Found pickup vehicles count:', #(rows or {}))
    return rows or {}
end)

lib.callback.register('ns-usedcardealer:server:get-pickup-vehicle-info', function(source, data)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return { success = false, message = 'プレイヤー情報が見つかりません。' } end

    local plate = string.gsub(data.plate or '', '^%s*(.-)%s*$', '%1')
    local pickup = MySQL.query.await('SELECT * FROM usedcar_pickup_queue WHERE plate = ? AND recipient_citizenid = ? AND is_claimed = 0 LIMIT 1', { plate, Player.PlayerData.citizenid })

    if not pickup or not pickup[1] then
        return { success = false, message = '受け取り対象の車両が見つかりません。' }
    end

    local pData = pickup[1]
    local vehInfo = json.decode(pData.vehicle_data) or {}

    return {
        success = true,
        vehicleData = vehInfo
    }
end)

local function ClaimPickupVehicle(source, data, storeInGarage)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return { success = false, message = 'プレイヤー情報が見つかりません。' } end

    local plate = string.gsub(data.plate or '', '^%s*(.-)%s*$', '%1')
    local pickup = MySQL.query.await('SELECT * FROM usedcar_pickup_queue WHERE plate = ? AND recipient_citizenid = ? AND is_claimed = 0 LIMIT 1', { plate, Player.PlayerData.citizenid })

    if not pickup or not pickup[1] then
        return { success = false, message = '受け取り対象の車両が見つかりません。' }
    end

    local pData = pickup[1]
    local vehInfo = json.decode(pData.vehicle_data) or {}
    local citizenid = Player.PlayerData.citizenid
    local garage = Config.Pickup and Config.Pickup.FallbackGarage or 'Legion Square'
    local inGarage = storeInGarage and 1 or 0
    local state = storeInGarage and 1 or 0

    MySQL.update.await([[
        INSERT INTO player_vehicles (citizenid, plate, vehicle, mods, in_garage, garage_id, state)
        VALUES (?, ?, ?, ?, ?, ?, ?)
        ON DUPLICATE KEY UPDATE
        citizenid = VALUES(citizenid),
        vehicle = VALUES(vehicle),
        mods = VALUES(mods),
        in_garage = VALUES(in_garage),
        garage_id = VALUES(garage_id),
        state = VALUES(state)
    ]], {
        citizenid,
        plate,
        vehInfo.model or 'adder',
        vehInfo.mods or '{}',
        inGarage,
        garage,
        state
    })

    MySQL.update.await('UPDATE usedcar_pickup_queue SET is_claimed = 1, claimed_at = NOW() WHERE plate = ?', { plate })
    MySQL.update.await('UPDATE usedcar_vehicles SET status = \'sold\', current_owner = ? WHERE plate = ?', { citizenid, plate })
    DebugLog('Claimed pickup vehicle:', plate, 'for citizenid:', citizenid, 'storeInGarage:', tostring(storeInGarage))

    return {
        success = true,
        message = storeInGarage
            and ('受け取り場所が塞がっていたため、車両 [%s] を %s ガレージに保管しました。'):format(plate, garage)
            or ('車両 [%s] を受け取りました。'):format(plate),
        vehicleData = vehInfo
    }
end

lib.callback.register('ns-usedcardealer:server:confirm-pickup-vehicle', function(source, data)
    return ClaimPickupVehicle(source, data, false)
end)

lib.callback.register('ns-usedcardealer:server:store-pickup-vehicle', function(source, data)
    return ClaimPickupVehicle(source, data, true)
end)

lib.callback.register('ns-usedcardealer:server:admin-return-vehicle', function(source, data)
    local src = source
    if not HasJobPermission(src, 'CanReturnVehicle') then
        return { success = false, message = 'この操作を行う権限がありません。' }
    end

    local vehicleId = tonumber(data.vehicleId)
    local veh = MySQL.query.await('SELECT * FROM usedcar_vehicles WHERE id = ? LIMIT 1', { vehicleId })
    if not veh or not veh[1] then
        return { success = false, message = '対象の車両が見つかりません。' }
    end

    local vData = veh[1]
    local plate = vData.plate
    local origOwner = vData.original_owner_citizenid

    if not origOwner or origOwner == 'unknown' then
        return { success = false, message = '元の所有者情報が存在しません。' }
    end

    MySQL.update.await('UPDATE usedcar_vehicles SET status = \'returned\', current_owner = ? WHERE id = ?', { origOwner, vehicleId })

    MySQL.insert.await([[
        INSERT INTO usedcar_pickup_queue (plate, recipient_citizenid, recipient_name, reason, vehicle_data)
        VALUES (?, ?, ?, 'returned_to_owner', ?)
        ON DUPLICATE KEY UPDATE
        recipient_citizenid = VALUES(recipient_citizenid),
        recipient_name = VALUES(recipient_name),
        reason = VALUES(reason),
        vehicle_data = VALUES(vehicle_data),
        is_claimed = 0,
        claimed_at = NULL
    ]], {
        plate,
        origOwner,
        vData.original_owner_name or '元所有者様',
        json.encode({
            plate = plate,
            model = vData.model,
            name = vData.name,
            mods = vData.mods,
            performance = vData.performance
        })
    })

    SendLBphoneSMS(origOwner, Config.SMS.Templates.ReturnedToOwner(plate))

    return { success = true, message = ('車両 [%s] を元の所有者に返却しました。'):format(plate) }
end)

lib.callback.register('ns-usedcardealer:server:admin-export-vehicle', function(source, data)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player or not HasJobPermission(src, 'CanExport') then
        return { success = false, message = 'この操作を行う権限がありません。' }
    end

    local vehicleId = tonumber(data.vehicleId)
    local veh = MySQL.query.await('SELECT * FROM usedcar_vehicles WHERE id = ? AND status = \'company_stored\' LIMIT 1', { vehicleId })
    if not veh or not veh[1] then
        return { success = false, message = '対象の車両が見つかりません。' }
    end

    local vData = veh[1]
    local plate = vData.plate
    local exportPrice = vData.base_price or 50000

    AddSocietyMoney(exportPrice)

    MySQL.update.await('UPDATE usedcar_vehicles SET status = \'exported\' WHERE id = ?', { vehicleId })
    MySQL.query.await('DELETE FROM player_vehicles WHERE plate = ?', { plate })

    MySQL.insert.await([[
        INSERT INTO usedcar_exports (vehicle_id, plate, model, name, export_price, exported_by_citizenid, exported_by_name)
        VALUES (?, ?, ?, ?, ?, ?, ?)
    ]], {
        vehicleId,
        plate,
        vData.model,
        vData.name,
        exportPrice,
        Player.PlayerData.citizenid,
        ('%s %s'):format(Player.PlayerData.charinfo.firstname, Player.PlayerData.charinfo.lastname)
    })

    return { success = true, message = ('車両 [%s] を海外輸出しました ($%s 入金完了)。'):format(plate, lib.math.groupdigits(exportPrice)) }
end)

lib.callback.register('ns-usedcardealer:server:get-dealership-vehicles-prices', function(source)
    local tableName = Config.Pricing.NewVehicleTable or 'dealership_vehicles'
    local discountPercent = Config.Pricing.DefaultDiscountPercent or 20

    local rows = MySQL.query.await(('SELECT spawn_code AS model, brand, model AS name, category, price FROM `%s` ORDER BY category ASC, price DESC'):format(tableName)) or {}
    local overrides = MySQL.query.await('SELECT * FROM usedcar_price_settings') or {}
    local overrideMap = {}
    for _, o in ipairs(overrides) do
        overrideMap[o.model] = o.custom_price
    end

    local list = {}
    for _, r in ipairs(rows) do
        local origPrice = tonumber(r.price) or 0
        local discounted = math.floor(origPrice * (1.0 - (discountPercent / 100)))
        local custom = overrideMap[r.model]

        table.insert(list, {
            model = r.model,
            brand = r.brand or '',
            name = r.name or r.model,
            category = r.category or 'Compacts',
            originalPrice = origPrice,
            discountPercent = discountPercent,
            calculatedPrice = discounted,
            customPrice = custom or discounted,
            isCustom = (custom ~= nil)
        })
    end

    return list
end)

lib.callback.register('ns-usedcardealer:server:save-vehicle-price', function(source, data)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player or not HasJobPermission(src, 'CanManagePrice') then
        return { success = false, message = '価格設定を変更する権限がありません。' }
    end

    local model = string.lower(data.model or '')
    local customPrice = tonumber(data.customPrice) or 0

    if model == '' or customPrice <= 0 then
        return { success = false, message = '有効なモデル名と価格を入力してください。' }
    end

    MySQL.insert.await([[
        INSERT INTO usedcar_price_settings (model, custom_price, updated_by)
        VALUES (?, ?, ?)
        ON DUPLICATE KEY UPDATE
        custom_price = VALUES(custom_price),
        updated_by = VALUES(updated_by)
    ]], { model, customPrice, Player.PlayerData.citizenid })

    return { success = true, message = ('車種 [%s] の価格設定を $%s に保存しました。'):format(model, lib.math.groupdigits(customPrice)) }
end)

lib.callback.register('ns-usedcardealer:server:get-histories', function(source)
    local sales = MySQL.query.await([[
        SELECT s.*, DATE_FORMAT(s.created_at, '%Y-%m-%d %H:%i') AS formatted_date 
        FROM usedcar_sales s 
        ORDER BY s.created_at DESC LIMIT 100
    ]]) or {}

    local exportsList = MySQL.query.await([[
        SELECT e.*, DATE_FORMAT(e.created_at, '%Y-%m-%d %H:%i') AS formatted_date 
        FROM usedcar_exports e 
        ORDER BY e.created_at DESC LIMIT 100
    ]]) or {}

    return {
        sales = sales,
        exports = exportsList
    }
end)

lib.callback.register('ns-usedcardealer:server:delete-history-item', function(source, data)
    local src = source
    if not HasJobPermission(src, 'CanManageHistory') then
        return { success = false, message = '履歴を削除する権限がありません。' }
    end

    local historyType = data.type
    local id = tonumber(data.id)

    if historyType == 'sale' then
        MySQL.query.await('DELETE FROM usedcar_sales WHERE id = ?', { id })
    elseif historyType == 'export' then
        MySQL.query.await('DELETE FROM usedcar_exports WHERE id = ?', { id })
    end

    return { success = true, message = '指定された履歴を削除しました。' }
end)

lib.callback.register('ns-usedcardealer:server:clear-all-histories', function(source, data)
    local src = source
    if not HasJobPermission(src, 'CanManageHistory') then
        return { success = false, message = '履歴を削除する権限がありません。' }
    end

    local historyType = data.type

    if historyType == 'sale' or historyType == 'all' then
        MySQL.query.await('TRUNCATE TABLE usedcar_sales')
    end
    if historyType == 'export' or historyType == 'all' then
        MySQL.query.await('TRUNCATE TABLE usedcar_exports')
    end

    return { success = true, message = '全ての履歴をクリアしました。' }
end)
