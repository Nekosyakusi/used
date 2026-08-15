local QBCore = exports['qb-core']:GetCoreObject()

-- =============================================================
--  1. LBphone SMS & 通知システム
-- =============================================================

function SendNotification(src, title, text, notifyType, duration)
    if not src or src == 0 then return end
    notifyType = notifyType or 'info'
    duration = duration or 5000
    if Config.Notifications == 'okokNotify' and GetResourceState('okokNotify') == 'started' then
        TriggerClientEvent('okokNotify:Alert', src, title, text, duration, notifyType)
    else
        TriggerClientEvent('ox_lib:notify', src, { title = title, description = text, type = notifyType })
    end
end

function SendLBphoneSMS(citizenid, message)
    if not citizenid or not message then return end
    local Player = QBCore.Functions.GetPlayerByCitizenId(citizenid)
    
    if Player then
        local src = Player.PlayerData.source
        local sent = false
        
        if GetResourceState('lb-phone') == 'started' then
            pcall(function()
                local phoneNumber = exports['lb-phone']:GetEquippedPhoneNumber(src)
                if phoneNumber then
                    exports['lb-phone']:SendMessage(Config.SMS.FromNumber or 'REDLINE-CAR', phoneNumber, message)
                    sent = true
                end
            end)
        end

        if not sent and Config.SMS.FallbackToNotify then
            SendNotification(src, 'SMS通知', message, 'info', 8000)
        end
    else
        -- オフラインの場合
        if GetResourceState('lb-phone') == 'started' then
            pcall(function()
                local phoneRow = MySQL.query.await('SELECT phone_number FROM phone_phones WHERE id = ? OR owner_id = ? LIMIT 1', { citizenid, citizenid })
                if phoneRow and phoneRow[1] and phoneRow[1].phone_number then
                    local targetNumber = phoneRow[1].phone_number
                    MySQL.insert.await([[
                        INSERT INTO phone_message_messages (channel_id, sender, content, attachments)
                        SELECT c.id, ?, ?, '[]'
                        FROM phone_message_channels c
                        JOIN phone_message_members m ON m.channel_id = c.id
                        WHERE m.phone_number = ? LIMIT 1
                    ]], { Config.SMS.FromNumber or 'REDLINE-CAR', message, targetNumber })
                end
            end)
        end
    end
end

-- =============================================================
--  2. jg-mechanic パフォーマンスパーツ抽出
--  エンジン、ブレーキ、サスペンション、トランスミッション、アーマー、ターボチャージャー
-- =============================================================

function ParseVehiclePerformance(mods)
    if type(mods) == 'string' then
        local success, decoded = pcall(json.decode, mods)
        if success and type(decoded) == 'table' then
            mods = decoded
        else
            mods = {}
        end
    elseif type(mods) ~= 'table' then
        mods = {}
    end

    local engineLevel = mods.modEngine ~= nil and (mods.modEngine + 1) or 0
    local brakesLevel = mods.modBrakes ~= nil and (mods.modBrakes + 1) or 0
    local suspensionLevel = mods.modSuspension ~= nil and (mods.modSuspension + 1) or 0
    local transmissionLevel = mods.modTransmission ~= nil and (mods.modTransmission + 1) or 0
    local armorLevel = mods.modArmor ~= nil and (mods.modArmor + 1) or 0
    local hasTurbo = (mods.modTurbo == 1 or mods.modTurbo == true)

    return {
        engine = engineLevel,            -- 0: Stock, 1: Lv1, 2: Lv2, 3: Lv3, 4: Lv4
        brakes = brakesLevel,            -- 0: Stock, 1: Street, 2: Sport, 3: Race
        suspension = suspensionLevel,    -- 0: Stock, 1: Lowered, 2: Street, 3: Sport, 4: Competition
        transmission = transmissionLevel,-- 0: Stock, 1: Street, 2: Sport, 3: Race
        armour = armorLevel,             -- 0: None, 1: 20%, 2: 40%, 3: 60%, 4: 80%, 5: 100%
        turbo = hasTurbo                 -- true / false
    }
end

-- =============================================================
--  3. jg-dealerships & 車両価格取得
-- =============================================================

function GetVehiclePrices(model)
    if not model then return 0, 0, 0, 0 end

    -- 1. カスタム価格上書きテーブルをチェック
    local override = MySQL.query.await('SELECT custom_price FROM usedcar_price_settings WHERE model = ? LIMIT 1', { model })
    if override and override[1] and override[1].custom_price then
        local base = tonumber(override[1].custom_price)
        local minBid = math.floor(base * Config.Pricing.MinBidRate)
        local instant = math.floor(base * Config.Pricing.InstantBuyRate)
        return base, base, minBid, instant
    end

    -- 2. jg-dealerships (dealership_vehicles) から価格取得
    local dealershipPrice = 0
    local tableName = Config.Pricing.NewVehicleTable or 'dealership_vehicles'
    local rows = MySQL.query.await(('SELECT price FROM `%s` WHERE spawn_code = ? LIMIT 1'):format(tableName), { model })
    if rows and rows[1] and rows[1].price then
        dealershipPrice = tonumber(rows[1].price) or 0
    end

    -- 3. QBCore.Shared.Vehicles からフォールバック
    if dealershipPrice == 0 and QBCore.Shared.Vehicles and QBCore.Shared.Vehicles[model] then
        dealershipPrice = tonumber(QBCore.Shared.Vehicles[model].price) or 0
    end

    if dealershipPrice == 0 then dealershipPrice = 50000 end

    local discountPercent = Config.Pricing.DefaultDiscountPercent or 20
    local discountedPrice = math.floor(dealershipPrice * (1.0 - (discountPercent / 100)))

    local minBid = math.floor(discountedPrice * Config.Pricing.MinBidRate)
    local instant = math.floor(discountedPrice * Config.Pricing.InstantBuyRate)

    return discountedPrice, dealershipPrice, minBid, instant
end

-- =============================================================
--  4. okokBanking & okokBilling 連携
-- =============================================================

function AddSocietyMoney(amount)
    amount = tonumber(amount) or 0
    if amount <= 0 then return end
    if GetResourceState('okokBanking') == 'started' then
        pcall(function()
            exports['okokBanking']:AddMoney(Config.Job.SocietyAccount, amount)
        end)
    end
end

function RemoveSocietyMoney(amount)
    amount = tonumber(amount) or 0
    if amount <= 0 then return end
    if GetResourceState('okokBanking') == 'started' then
        pcall(function()
            exports['okokBanking']:RemoveMoney(Config.Job.SocietyAccount, amount)
        end)
    end
end

function SendMoneyToPlayerBank(citizenid, amount)
    amount = tonumber(amount) or 0
    if amount <= 0 then return end
    local Player = QBCore.Functions.GetPlayerByCitizenId(citizenid)
    if Player then
        Player.Functions.AddMoney('bank', amount, 'usedcar-payout')
    else
        MySQL.update.await([[
            UPDATE players 
            SET money = JSON_SET(money, '$.bank', JSON_EXTRACT(money, '$.bank') + ?) 
            WHERE citizenid = ?
        ]], { amount, citizenid })
    end
end

function DebitPlayerBankOrInvoice(citizenid, amount, reasonTitle)
    amount = tonumber(amount) or 0
    if amount <= 0 then return true end

    local Player = QBCore.Functions.GetPlayerByCitizenId(citizenid)
    local success = false

    if Player then
        local bank = Player.PlayerData.money.bank or 0
        if bank >= amount then
            Player.Functions.RemoveMoney('bank', amount, reasonTitle or 'usedcar-debit')
            success = true
        end
    else
        local row = MySQL.query.await('SELECT money FROM players WHERE citizenid = ? LIMIT 1', { citizenid })
        if row and row[1] and row[1].money then
            local moneyObj = json.decode(row[1].money)
            local bank = moneyObj and moneyObj.bank or 0
            if bank >= amount then
                MySQL.update.await([[
                    UPDATE players 
                    SET money = JSON_SET(money, '$.bank', JSON_EXTRACT(money, '$.bank') - ?) 
                    WHERE citizenid = ?
                ]], { amount, citizenid })
                success = true
            end
        end
    end

    if not success then
        CreateOkokInvoice(citizenid, amount, reasonTitle)
        return false
    end

    return true
end

function CreateOkokInvoice(citizenid, amount, reasonTitle)
    local title = reasonTitle or 'Redline 中古車代金請求書'
    local Player = QBCore.Functions.GetPlayerByCitizenId(citizenid)
    local targetName = 'お客様'
    if Player then
        targetName = ('%s %s'):format(Player.PlayerData.charinfo.firstname, Player.PlayerData.charinfo.lastname)
    end

    if GetResourceState('okokBilling') == 'started' then
        local refId = ('%06X'):format(math.random(0, 0xFFFFFF)):sub(1, 10)
        local sentDate = os.date('%d/%m/%Y [%X]')
        local limitPayDate = os.date('%d/%m/%Y [%X]', os.time() + (7 * 24 * 60 * 60))

        MySQL.insert.await([[
            INSERT INTO okokBilling (ref_id, receiver_identifier, receiver_name, author_identifier, author_name, society, society_name, item, invoice_value, fees_amount, status, notes, sent_date, limit_pay_date)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 0, 'unpaid', '落札代金お支払い', ?, ?)
        ]], {
            refId,
            citizenid,
            targetName,
            'redline_dealer',
            'Redline Dealership',
            Config.Job.SocietyAccount or 'society_redline',
            Config.Job.Label or 'Energy RedLine',
            title,
            amount,
            sentDate,
            limitPayDate
        })
    end
end
