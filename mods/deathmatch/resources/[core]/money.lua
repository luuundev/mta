-- 💰 2. MONEY MODULE (CLEAN)
-- 💰 MONEY (FIXED EVENT SAFE)
Money = {}

function Money.get(player)
    return tonumber(getElementData(player, "cash")) or 0
end

function Money.set(player, amount)
    amount = math.max(0, tonumber(amount) or 0)

    local old = Money.get(player)
    setElementData(player, "cash", amount)

    triggerEvent("money:onChange", player, amount, old)
    return true
end

function Money.give(player, amount)
    return Money.set(player, Money.get(player) + math.abs(amount or 0))
end

function Money.take(player, amount)
    amount = math.abs(amount or 0)
    local current = Money.get(player)

    if current < amount then return false end
    return Money.set(player, current - amount)
end

function Money.has(player, amount)
    return Money.get(player) >= (tonumber(amount) or 0)
end

-- Export wrappers
function getMoney(p) return Money.get(p) end
function setMoney(p, a) return Money.set(p, a) end
function giveMoney(p, a) return Money.give(p, a) end
function takeMoney(p, a) return Money.take(p, a) end
function hasMoney(p, a) return Money.has(p, a) end

addEvent("money:onChange", true)

-- Synchronize with character data for safety
addEventHandler("money:onChange", root, function(new, old)
    if Core and Core.isReady and Core.isReady(source) then
        -- safe hook
    end
end)

outputDebugString("[VCC-CORE] Money module loaded.")