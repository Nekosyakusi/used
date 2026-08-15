Locales = Locales or {}

Locales['ja'] = {
    ['system'] = {
        ['title'] = 'Redline 中古車システム',
        ['no_permission'] = 'この操作を行う権限がありません。',
        ['invalid_job'] = 'この操作は %s 職のみ実行可能です。',
    },
    ['deliver'] = {
        ['not_in_vehicle'] = '車両に乗車した状態で実行してください。',
        ['cannot_deliver'] = 'この車両は納車できません。',
        ['success'] = '車両 [%s] を会社に納車しました。',
    },
    ['auction'] = {
        ['created'] = '車両 [%s] をオークションに出品しました。',
        ['cancelled'] = 'オークション [%s] をキャンセルしました。',
        ['bid_success'] = '車両 [%s] に $%s で入札しました。',
        ['bid_too_low'] = '現在の最高額 ($%s) を超える金額を入力してください。',
        ['instant_success'] = '車両 [%s] を即決価格 ($%s) で落札しました。',
    },
    ['admin'] = {
        ['returned_owner'] = '車両 [%s] を元の所有者に返却しました。',
        ['exported'] = '車両 [%s] を海外輸出しました (売却益: $%s)。',
        ['price_saved'] = '車種 [%s] の価格設定を保存しました。',
        ['history_deleted'] = '指定された履歴を削除しました。',
        ['history_cleared'] = '全ての履歴を削除しました。',
    },
    ['pickup'] = {
        ['no_vehicles'] = '現在受け取り可能な車両はありません。',
        ['claimed'] = '車両 [%s] を受け取りました。',
        ['spawn_blocked'] = '車両の受け取り場所が塞がっています。少し待ってから再度お試しください。',
    }
}
