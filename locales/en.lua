Locales = Locales or {}

Locales['en'] = {
    ['system'] = {
        ['title'] = 'Redline Used Cars',
        ['no_permission'] = 'You do not have permission for this action.',
        ['invalid_job'] = 'Only %s employees can perform this action.',
    },
    ['deliver'] = {
        ['not_in_vehicle'] = 'You must be inside a vehicle.',
        ['cannot_deliver'] = 'This vehicle cannot be delivered.',
        ['success'] = 'Vehicle [%s] has been delivered to the company.',
    },
    ['auction'] = {
        ['created'] = 'Vehicle [%s] has been listed on auction.',
        ['cancelled'] = 'Auction [%s] has been cancelled.',
        ['bid_success'] = 'Placed bid of $%s on [%s].',
        ['bid_too_low'] = 'Bid must be higher than current highest bid ($%s).',
        ['instant_success'] = 'Purchased [%s] instantly for $%s.',
    },
    ['admin'] = {
        ['returned_owner'] = 'Returned vehicle [%s] to original owner.',
        ['exported'] = 'Exported vehicle [%s] overseas (Gain: $%s).',
        ['price_saved'] = 'Price settings saved for model [%s].',
        ['history_deleted'] = 'Deleted selected history record.',
        ['history_cleared'] = 'Cleared all history records.',
    },
    ['pickup'] = {
        ['no_vehicles'] = 'No vehicles available for pickup.',
        ['claimed'] = 'Claimed vehicle [%s].',
        ['spawn_blocked'] = 'Delivery spawn point is blocked. Please wait a moment.',
    }
}
