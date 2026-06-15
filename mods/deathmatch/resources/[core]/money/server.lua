-- =========================
-- MONEY SYSTEM (CLEAN)
-- =========================

function getMoney(player)
    if not isElement(player) then return 0 end
    return tonumber(getElementData(player, "cash")) or 0
end

function setMoney(player, amount)
    if not isElement(player) then return false end

    amount = math.max(0, tonumber(amount) or 0)

    local old = getMoney(player)

    setElementData(player, "cash", amount)

    triggerEvent("money:onMoneyChange", player, amount, old)

    return true
end

function giveMoney(player, amount)
    if not isElement(player) then return false end

    amount = math.abs(tonumber(amount) or 0)
    if amount == 0 then return false end

    local current = getMoney(player)
    return setMoney(player, current + amount)
end

function takeMoney(player, amount)
    if not isElement(player) then return false end

    amount = math.abs(tonumber(amount) or 0)
    if amount == 0 then return false end

    local current = getMoney(player)

    if current < amount then
        return false
    end

    return setMoney(player, current - amount)
end

function hasMoney(player, amount)
    if not isElement(player) then return false end
    return getMoney(player) >= (tonumber(amount) or 0)
end

-- =========================
-- EVENT
-- =========================
addEvent("money:onMoneyChange", true)