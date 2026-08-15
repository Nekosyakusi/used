NSUC = NSUC or {}

function Round(value, nearest)
    nearest = nearest or 1
    if nearest == 0 then return value end
    return math.floor((value / nearest) + 0.5) * nearest
end

function Trim(s)
    return (s:gsub('^%s+', ''):gsub('%s+$', ''))
end

function GeneratePlate(format, seed)
    format = format or Config.PlateFormat or '1AA111AA'
    local letters = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'
    local numbers = '0123456789'
    local seedIdx = 1
    local seedStr = seed or ''
    local out = {}
    for i = 1, #format do
        local c = format:sub(i, i)
        if c == '1' then
            if seedStr:len() >= seedIdx then
                out[#out+1] = seedStr:sub(seedIdx, seedIdx)
                seedIdx = seedIdx + 1
            else
                out[#out+1] = numbers:sub(math.random(1, #numbers), math.random(1, #numbers))
            end
        elseif c == 'A' then
            if seedStr:len() >= seedIdx then
                out[#out+1] = seedStr:sub(seedIdx, seedIdx):upper()
                seedIdx = seedIdx + 1
            else
                out[#out+1] = letters:sub(math.random(1, #letters), math.random(1, #letters))
            end
        else
            out[#out+1] = c
        end
    end
    return table.concat(out)
end

function FormatMoney(n)
    if not n then return '$0' end
    local s = tostring(math.floor(n + 0.5))
    local pos
    while true do
        s, pos = s:gsub('^(%d+)(%d%d%d)', '%1,%2')
        if pos == 0 then break end
    end
    return '$' .. s
end

function GetStatusLabel(status)
    local map = Locale.ui.status
    if map and map[status] then return map[status] end
    return status or 'unknown'
end

function TimeRemainingMs(endEpochMs)
    return math.max(0, endEpochMs - os.time() * 1000)
end

function FormatTimeRemaining(ms)
    if ms <= 0 then return '終了' end
    local totalSec = math.floor(ms / 1000)
    local days = math.floor(totalSec / 86400)
    totalSec = totalSec % 86400
    local hours = math.floor(totalSec / 3600)
    totalSec = totalSec % 3600
    local mins = math.floor(totalSec / 60)
    if days > 0 then
        return ('%d日 %d時間'):format(days, hours)
    end
    if hours > 0 then
        return ('%d時間 %d分'):format(hours, mins)
    end
    return ('%d分'):format(mins)
end

NSUC.Util = {
    Round = Round,
    Trim = Trim,
    GeneratePlate = GeneratePlate,
    FormatMoney = FormatMoney,
    GetStatusLabel = GetStatusLabel,
    FormatTimeRemaining = FormatTimeRemaining,
    TimeRemainingMs = TimeRemainingMs,
}
