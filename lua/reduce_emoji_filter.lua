-- 降低 Emoji 候选项的位置（默认固定降频到第 6 位，即第二页首位之后开始显示）
-- 原理：置于 simplifier@emoji 之后、simplifier@traditionalize 之前，
-- 识别由 OpenCC emoji 滤镜生成的 ShadowCandidate，在排满前 idx-1 个正常候选词后再输出 Emoji。

local M = {}

function M.init(env)
    local config = env.engine.schema.config
    env.name_space = env.name_space:gsub("^*", "")
    -- 默认从第 6 位（第二页第 1 个位置，对应 page_size: 5）开始显示 Emoji
    env.idx = config:get_int(env.name_space .. "/idx") or 6
end

function M.func(input, env)
    local idx = env.idx or 6
    if idx <= 1 then
        for cand in input:iter() do
            yield(cand)
        end
        return
    end

    local emoji_cands = {}
    local normal_count = 0
    local target_normal = idx - 1

    for cand in input:iter() do
        -- 识别由 simplifier@emoji 转换派生出的 Emoji / 符号候选项
        if cand:get_dynamic_type() == "Shadow" and cand.text ~= cand:get_genuine().text then
            table.insert(emoji_cands, cand)
        else
            normal_count = normal_count + 1
            yield(cand)
            if normal_count >= target_normal then
                break
            end
        end
    end

    -- 在第 env.idx 位（默认第 6 位，即第二页首位）依次输出暂存的 Emoji
    for _, ec in ipairs(emoji_cands) do
        yield(ec)
    end

    -- 继续输出后续剩余候选项
    for cand in input:iter() do
        yield(cand)
    end
end

return M
