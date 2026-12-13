-- 日期时间，可在方案中配置触发关键字。
-- 同时支持作为 lua_translator（/rq、date 等置顶触发）和 lua_filter（打“日期/时间/星期”时固定在第 5 位显示）

local convert_num = require("convert_ar_num_to_zh").convert
local convert_digits = require("convert_ar_num_to_zh").digits

-- 提高权重的原因：因为在方案中设置了大于 1 的 initial_quality，导致产出的候选项在所有词语的最后。
local function yield_cand(seg, text)
    local cand = Candidate('', seg.start, seg._end, text, '')
    cand.quality = 100
    yield(cand)
end

local M = {}

-- 月份名称表
local month_names_short = { "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec" }
local month_names_long = { "January", "February", "March", "April", "May", "June", "July", "August", "September",
    "October", "November", "December" }

-- 生成日期候选项文本列表
local function get_date_texts()
    local current_time = os.time()
    return {
        os.date('%Y-%m-%d', current_time),
        os.date('%Y年%m月%d日', current_time):gsub('年0', '年'):gsub('月0', '月'),
        os.date('%Y/%m/%d', current_time),
        os.date('%Y.%m.%d', current_time),
        os.date('%Y%m%d', current_time),
    }
end

-- 生成时间候选项文本列表
local function get_time_texts()
    local current_time = os.time()
    local hour = tonumber(os.date("%H", current_time))
    local period_name
    if hour >= 5 and hour < 11 then
        period_name = "早上"
    elseif hour >= 11 and hour < 13 then
        period_name = "中午"
    elseif hour >= 13 and hour < 18 then
        period_name = "下午"
    elseif hour >= 18 and hour < 24 then
        period_name = "晚上"
    else
        period_name = "凌晨"
    end
    return {
        os.date('%H:%M', current_time),
        os.date('%H:%M:%S', current_time),
        period_name .. " " .. os.date("%I:%M", current_time),
        os.date("%I:%M %p", current_time),
    }
end

-- 生成星期候选项文本列表
local function get_week_texts()
    local current_time = os.time()
    local week_tab = { '日', '一', '二', '三', '四', '五', '六' }
    local text = week_tab[tonumber(os.date('%w', current_time) + 1)]
    return {
        '星期' .. text,
        '礼拜' .. text,
        '周' .. text,
    }
end

function M.init(env)
    local config = env.engine.schema.config
    env.name_space = env.name_space:gsub('^*', '')
    env.date = config:get_string(env.name_space .. '/date') or 'rq'
    env.time = config:get_string(env.name_space .. '/time') or 'sj'
    env.week = config:get_string(env.name_space .. '/week') or 'xq'
    env.datetime = config:get_string(env.name_space .. '/datetime') or 'dt'
    env.timestamp = config:get_string(env.name_space .. '/timestamp') or 'ts'
    env.date_zh = config:get_string(env.name_space .. '/datezh') or 'rqzh'
    env.date_en = config:get_string(env.name_space .. '/dateen') or 'rqen'
    env.idx = config:get_int(env.name_space .. '/idx') or 5
end

-- 同时兼容 lua_translator (input: string, seg: Segment, env) 与 lua_filter (input: Translation, env)
function M.func(input, seg, env)
    -- 1. 作为 lua_filter 调用时：input 是 Translation 对象（没有第三参数 env，seg 实际是 env）
    if type(input) ~= "string" then
        local filter_env = seg
        local code = filter_env.engine.context.input
        local target_texts = nil

        -- 兼容全拼与双拼：
        -- 日期：riqi（全拼 & 双拼均为 riqi）
        -- 时间：shijian（全拼）、uijm（微软/自然码/小鹤双拼）
        -- 星期：xingqi（全拼）、x;qi（微软双拼）、xyqi（自然码）、xkqi（小鹤）
        if code == "riqi" then
            target_texts = get_date_texts()
        elseif code == "shijian" or code == "uijm" then
            target_texts = get_time_texts()
        elseif code == "xingqi" or code == "x;qi" or code == "xyqi" or code == "xkqi" then
            target_texts = get_week_texts()
        end

        if not target_texts then
            for cand in input:iter() do
                yield(cand)
            end
            return
        end

        local target_idx = filter_env.idx or 5
        local count = 0
        local inserted = false
        local first_cand = nil

        for cand in input:iter() do
            count = count + 1
            if not first_cand then first_cand = cand end
            if count == target_idx and not inserted then
                for _, t in ipairs(target_texts) do
                    local c = Candidate("date", cand.start, cand._end, t, "")
                    yield(c)
                end
                inserted = true
            end
            yield(cand)
        end

        -- 如果总候选词不足 4 个，则追加在末尾
        if not inserted and first_cand then
            for _, t in ipairs(target_texts) do
                local c = Candidate("date", first_cand.start, first_cand._end, t, "")
                yield(c)
            end
        end
        return
    end

    -- 2. 作为 lua_translator 调用时：处理 /rq、date 等直接置顶触发
    if (input == env.date or input == '/rq' or input == '/date') then
        local current_time = os.time()
        yield_cand(seg, os.date('%Y-%m-%d', current_time))
        yield_cand(seg, os.date('%Y/%m/%d', current_time))
        yield_cand(seg, os.date('%Y.%m.%d', current_time))
        yield_cand(seg, os.date('%Y%m%d', current_time))
        yield_cand(seg, os.date('%Y年%m月%d日', current_time):gsub('年0', '年'):gsub('月0', '月'))

        -- 时间
    elseif (input == env.time or input == '/sj' or input == '/time') then
        for _, t in ipairs(get_time_texts()) do
            yield_cand(seg, t)
        end

        -- 星期
    elseif (input == env.week or input == '/xq' or input == '/week') then
        for _, t in ipairs(get_week_texts()) do
            yield_cand(seg, t)
        end

        -- ISO 8601/RFC 3339 的时间格式
    elseif (input == env.datetime or input == '/dt' or input == '/datetime') then
        local current_time = os.time()
        local tz = os.date("%z", current_time)
        local iso_tz = (tz == "+0000" or tz == "-0000")
            and "Z"
            or tz:gsub("(%d%d)$", ":%1")

        yield_cand(seg, os.date('%Y-%m-%dT%H:%M:%S', current_time) .. iso_tz)
        yield_cand(seg, os.date('%Y-%m-%d %H:%M:%S', current_time))
        yield_cand(seg, os.date('%Y%m%d%H%M%S', current_time))

        -- 时间戳（十位数，到秒，示例 1650861664）
    elseif (input == env.timestamp or input == '/ts' or input == '/timestamp') then
        local current_time = os.time()
        yield_cand(seg, string.format('%d', current_time))

        -- 中文日期
    elseif (input == env.date_zh or input == '/rqzh' or input == '/datezh') then
        local current_time = os.time()
        local year_0 = convert_digits(tonumber(os.date('%Y', current_time)), true)
        local year_zero = convert_digits(tonumber(os.date('%Y', current_time)), false)
        local month = convert_num(tonumber(os.date('%m', current_time)))
        local day = convert_num(tonumber(os.date('%d', current_time)))

        yield_cand(seg, string.format('%s年%s月%s日', year_0, month, day))
        yield_cand(seg, string.format('%s年%s月%s日', year_zero, month, day))
        yield_cand(seg, os.date('%Y年%m月%d日', current_time):gsub('年0', '年'):gsub('月0', '月'))

        -- 英文日期
    elseif (input == env.date_en or input == '/rqen' or input == '/dateen') then
        local current_time = os.time()
        local day = tonumber(os.date("%d", current_time))
        local month = tonumber(os.date("%m", current_time))
        local year = os.date("%Y", current_time)

        yield_cand(seg, string.format("%d %s %s", day, month_names_long[month], year))  -- en_UK
        yield_cand(seg, string.format("%s %d, %s", month_names_long[month], day, year)) -- en_US
    end
end

return M
