Config = {}

-- デバッグモード (true にするとクライアント・サーバーの全ログが出力されます)
Config.Debug = true

Config.Locale = 'ja'
Config.Framework = 'QBCore'
Config.Notifications = 'okokNotify' -- 'okokNotify' or 'ox_lib'
Config.FuelSystem = 'ox_fuel'       -- 'ox_fuel' or 'LegacyFuel' or 'cdn-fuel'

-- ジョブ・役職設定
Config.Job = {
    Name = 'redline',
    Label = 'Energy RedLine',
    SocietyAccount = 'society_redline',
    Permissions = {
        [0] = { CanDeliver = true, CanList = false, CanCancelAuction = false, CanReturnVehicle = false, CanExport = false, CanManagePrice = false, CanManageHistory = false, CanDisplay = false },
        [1] = { CanDeliver = true, CanList = true,  CanCancelAuction = false, CanReturnVehicle = false, CanExport = false, CanManagePrice = false, CanManageHistory = false, CanDisplay = true  },
        [2] = { CanDeliver = true, CanList = true,  CanCancelAuction = true,  CanReturnVehicle = true,  CanExport = true,  CanManagePrice = false, CanManageHistory = true,  CanDisplay = true  },
        [3] = { CanDeliver = true, CanList = true,  CanCancelAuction = true,  CanReturnVehicle = true,  CanExport = true,  CanManagePrice = true,  CanManageHistory = true,  CanDisplay = true  },
        [4] = { CanDeliver = true, CanList = true,  CanCancelAuction = true,  CanReturnVehicle = true,  CanExport = true,  CanManagePrice = true,  CanManageHistory = true,  CanDisplay = true  },
    }
}

-- 価格計算設定
Config.Pricing = {
    NewVehicleTable = 'dealership_vehicles', -- jg-dealerships のテーブル
    DefaultDiscountPercent = 20,             -- jg-dealerships価格から引く割引率(%)
    MinBidRate = 0.70,                       -- 最低入札額のデフォルト比率 (70%)
    InstantBuyRate = 0.90,                   -- 即決価格のデフォルト比率 (90%)
    RoundToNearest = 1000,                   -- 切り捨て/丸め単位
}

-- オークション設定
Config.Auction = {
    MinDays = 1,
    MaxDays = 14,
    DefaultDays = 3,
    CheckIntervalMs = 60000, -- 期限切れオークションの自動チェック間隔 (1分)
}

-- 位置・座標設定 (ox_target & Eキー対応)
Config.Locations = {
    -- 1. 納車スポット (Jobメンバーが車両に乗ってEキーで納車)
    BringInPoint = {
        coords = vector3(1141.73, -776.95, 57.6),
        radius = 5.0,
        prompt = '[E] 会社に納車する',
        marker = {
            enabled = true,
            id = 1,
            color = { r = 255, g = 180, b = 0, a = 160 },
            size = { x = 6.0, y = 6.0, z = 0.8 }
        }
    },

    -- 2. 出品端末 (Jobメンバーが ox_target で出品UIを開く)
    ListingTerminal = {
        coords = vector3(1140.04, -786.43, 57.6),
        target = {
            icon = 'fas fa-car-side',
            label = '車両を出品する',
            distance = 2.0
        }
    },

    -- 3. 管理者端末 (管理者が ox_target で管理者ホームUIを開く)
    AdminTerminal = {
        coords = vector3(1135.73, -781.46, 57.6),
        target = {
            icon = 'fas fa-cogs',
            label = '中古車ディーラー管理画面',
            distance = 2.0
        }
    },

    -- 4. オークション閲覧NPC (一般プレイヤーがEキーまたはox_targetでオークションUIを開く)
    AuctionNPC = {
        model = 'g_m_y_famdnf_01',
        coords = vector4(1158.06, -776.01, 57.6, 10.84),
        scenario = 'WORLD_HUMAN_CLIPBOARD',
        prompt = '[E] オークションを見る',
        blip = {
            enabled = true,
            id = 523,
            color = 5,
            scale = 0.7,
            label = 'Redline 中古車オークション'
        },
        target = {
            icon = 'fas fa-gavel',
            label = 'オークションを見る',
            distance = 2.5
        }
    },

    -- 5. 車両受取場所NPC (落札者や返却された元所有者がEキーで話しかけ車両受取・スポーン)
    PickupNPC = {
        model = 's_m_m_autoshop_01',
        coords = vector4(1130.41, -776.58, 57.61, 352.49),
        scenario = 'WORLD_HUMAN_STAND_MOBILE',
        prompt = '[E] 車両を受け取る',
        target = {
            icon = 'fas fa-key',
            label = '落札・保管車両を受け取る',
            distance = 2.5
        }
    },

    -- 6. 受取時 車両スポーン座標 (先頭から順に空いている場所を探して使用)
    DeliverySpawnPoint = vector4(1138.54, -768.75, 57.61, 339.5),
    DeliverySpawnPointsAlt = {
        vector4(1141.60, -765.20, 57.61, 339.5),
        vector4(1144.60, -761.70, 57.61, 339.5),
    },
}

-- 納車設定 (Jobメンバーが会社に車両を受け取った時の扱い)
Config.Delivery = {
    -- true: player_vehicles の所有者を会社名義へ変更 (元所有者のガレージから出せなくなる)
    -- false: player_vehicles から行を削除する
    TransferToCompany = true,
    CompanyCitizenId = 'redline_company', -- 会社名義として使う citizenid
    CompanyGarage = 'usedcar_lot',        -- 会社保管中の garage_id
}

-- 受取設定
Config.Pickup = {
    -- スポーン場所が全て塞がっている場合に車両を預けるガレージ
    FallbackGarage = 'Legion Square',
    SpawnClearRadius = 2.5,
}

-- 車両展示スロットの座標リスト (展示スロット1〜4)
Config.DisplayLocations = {
    [1] = vector4(1147.50, -781.20, 57.60, 340.0),
    [2] = vector4(1151.00, -779.80, 57.60, 340.0),
    [3] = vector4(1154.50, -778.40, 57.60, 340.0),
    [4] = vector4(1158.00, -777.00, 57.60, 340.0),
}

-- LBphone SMS 設定
Config.SMS = {
    FromNumber = 'REDLINE-CAR',
    FallbackToNotify = true,
    Templates = {
        BidSuccess = function(plate, amount)
            return ('【Redline中古車】入札を受け付けました。\n車両: %s\n入札金額: $%s\n※オークション終了までお待ちください。'):format(plate, lib.math.groupdigits(amount))
        end,
        Outbid = function(plate, newAmount)
            return ('【Redline中古車】あなたの入札額が他者によって上回られました。\n車両: %s\n最新最高額: $%s\n再度入札をご検討ください。'):format(plate, lib.math.groupdigits(newAmount))
        end,
        AuctionWon = function(plate, amount)
            return ('【Redline中古車】オークション落札おめでとうございます！\n車両: %s\n落札金額: $%s\n受取NPCにて車両をお受け取りください。'):format(plate, lib.math.groupdigits(amount))
        end,
        AuctionWonInvoice = function(plate, amount)
            return ('【Redline中古車】オークション落札のお知らせ\n車両: %s\n落札金額: $%s\n銀行残高不足のため請求書を発行いたしました。お支払い後に車両をお受け取りいただけます。'):format(plate, lib.math.groupdigits(amount))
        end,
        OwnerSold = function(plate, amount)
            return ('【Redline中古車】出品車両が落札されました。\n車両: %s\n落札金額: $%s\nご利用ありがとうございました。'):format(plate, lib.math.groupdigits(amount))
        end,
        DebitNotification = function(plate, amount)
            return ('【Redline中古車】落札代金の出金が完了しました。\n車両: %s\n出金額: $%s'):format(plate, lib.math.groupdigits(amount))
        end,
        ExpiredNoBid = function(plate, minPrice)
            return ('【Redline中古車】出品期間が終了しましたが、入札がありませんでした。\n車両: %s\n会社より最低金額 $%s がお客様の口座へ送金されました。'):format(plate, lib.math.groupdigits(minPrice))
        end,
        AuctionCancelledBidder = function(plate)
            return ('【Redline中古車】入札されていたオークションが管理者によりキャンセルされました。\n対象車両: %s'):format(plate)
        end,
        AuctionCancelledOwner = function(plate)
            return ('【Redline中古車】出品中のオークションがキャンセルされました。\n対象車両: %s'):format(plate)
        end,
        ReturnedToOwner = function(plate)
            return ('【Redline中古車】お預かりしていた車両が返却されました。\n車両: %s\n受取NPCにて車両をお受け取りください。'):format(plate)
        end,
    }
}
