-- =============================================================
--  NS-UsedCarDealer Database Setup
-- =============================================================

CREATE TABLE IF NOT EXISTS `usedcar_vehicles` (
    `id` INT(11) NOT NULL AUTO_INCREMENT,
    `plate` VARCHAR(20) NOT NULL,
    `vin` VARCHAR(50) DEFAULT NULL,
    `model` VARCHAR(50) NOT NULL,
    `name` VARCHAR(100) NOT NULL,
    `class_name` VARCHAR(50) NOT NULL DEFAULT 'Compacts',
    `original_owner_citizenid` VARCHAR(50) NOT NULL,
    `original_owner_name` VARCHAR(100) DEFAULT NULL,
    `current_owner` VARCHAR(50) NOT NULL DEFAULT 'company',
    `seller_type` ENUM('player_owned', 'company_owned') NOT NULL DEFAULT 'company_owned',
    `stored_garage` VARCHAR(100) DEFAULT 'usedcar_lot',
    `mods` LONGTEXT DEFAULT NULL,
    `performance` LONGTEXT DEFAULT NULL COMMENT 'JSON: engine, brakes, suspension, transmission, armour, turbo',
    `base_price` INT(11) NOT NULL DEFAULT 0,
    `status` ENUM('company_stored', 'on_auction', 'sold', 'exported', 'returned', 'pending_pickup') NOT NULL DEFAULT 'company_stored',
    `image_url` LONGTEXT DEFAULT NULL,
    `delivered_by` VARCHAR(50) DEFAULT NULL,
    `delivered_at` DATETIME DEFAULT CURRENT_TIMESTAMP,
    `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    UNIQUE KEY `uk_plate` (`plate`),
    KEY `idx_status` (`status`),
    KEY `idx_orig_owner` (`original_owner_citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `usedcar_auctions` (
    `id` INT(11) NOT NULL AUTO_INCREMENT,
    `vehicle_id` INT(11) NOT NULL,
    `plate` VARCHAR(20) NOT NULL,
    `min_price` INT(11) NOT NULL DEFAULT 0,
    `instant_price` INT(11) NOT NULL DEFAULT 0,
    `current_bid` INT(11) NOT NULL DEFAULT 0,
    `highest_bidder_citizenid` VARCHAR(50) DEFAULT NULL,
    `highest_bidder_name` VARCHAR(100) DEFAULT NULL,
    `highest_bidder_phone` VARCHAR(30) DEFAULT NULL,
    `duration_days` INT(11) NOT NULL DEFAULT 3,
    `start_time` DATETIME DEFAULT CURRENT_TIMESTAMP,
    `end_time` DATETIME NOT NULL,
    `status` ENUM('active', 'sold_instant', 'sold_bid', 'expired_nobid', 'cancelled') NOT NULL DEFAULT 'active',
    `image_url` LONGTEXT DEFAULT NULL,
    `created_by` VARCHAR(50) DEFAULT NULL,
    `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    KEY `idx_vehicle_id` (`vehicle_id`),
    KEY `idx_plate` (`plate`),
    KEY `idx_status` (`status`),
    KEY `idx_end_time` (`end_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `usedcar_bids` (
    `id` INT(11) NOT NULL AUTO_INCREMENT,
    `auction_id` INT(11) NOT NULL,
    `plate` VARCHAR(20) NOT NULL,
    `bidder_citizenid` VARCHAR(50) NOT NULL,
    `bidder_name` VARCHAR(100) NOT NULL,
    `bidder_phone` VARCHAR(30) DEFAULT NULL,
    `bid_amount` INT(11) NOT NULL,
    `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    KEY `idx_auction_id` (`auction_id`),
    KEY `idx_bidder` (`bidder_citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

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
    `sale_type` ENUM('bid_win', 'instant_buy') NOT NULL DEFAULT 'bid_win',
    `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    KEY `idx_plate` (`plate`),
    KEY `idx_buyer` (`buyer_citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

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
    PRIMARY KEY (`id`),
    KEY `idx_plate` (`plate`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `usedcar_price_settings` (
    `model` VARCHAR(50) NOT NULL,
    `custom_price` INT(11) NOT NULL DEFAULT 0,
    `updated_by` VARCHAR(50) DEFAULT NULL,
    `updated_at` DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`model`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `usedcar_pickup_queue` (
    `id` INT(11) NOT NULL AUTO_INCREMENT,
    `plate` VARCHAR(20) NOT NULL,
    `recipient_citizenid` VARCHAR(50) NOT NULL,
    `recipient_name` VARCHAR(100) DEFAULT NULL,
    `reason` ENUM('auction_won', 'instant_won', 'returned_to_owner') NOT NULL DEFAULT 'auction_won',
    `vehicle_data` LONGTEXT NOT NULL,
    `is_claimed` TINYINT(1) NOT NULL DEFAULT 0,
    `claimed_at` DATETIME DEFAULT NULL,
    `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    KEY `idx_recipient` (`recipient_citizenid`, `is_claimed`),
    KEY `idx_plate` (`plate`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
