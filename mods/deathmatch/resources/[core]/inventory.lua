-- 🎒 3. INVENTORY MODULE (SIMPLE RP)
-- 🎒 INVENTORY (FIXED SAFE CLONE)
Inventory = {}

function Inventory.init(player)
    setElementData(player, "inv", {}, false)
end

function Inventory.get(player)
    local inv = getElementData(player, "inv") or {}
    local copy = {}

    for k,v in pairs(inv) do
        copy[k] = v
    end

    return copy
end

function Inventory.set(player, inv)
    setElementData(player, "inv", inv)
end

function Inventory.add(player, item, amount)
    amount = tonumber(amount) or 1
    local inv = Inventory.get(player)

    inv[item] = (inv[item] or 0) + amount

    Inventory.set(player, inv)
    return true
end

function Inventory.remove(player, item, amount)
    amount = tonumber(amount) or 1
    local inv = Inventory.get(player)

    if not inv[item] or inv[item] < amount then return false end

    inv[item] = inv[item] - amount
    if inv[item] <= 0 then inv[item] = nil end

    Inventory.set(player, inv)
    return true
end

function Inventory.has(player, item, amount)
    amount = tonumber(amount) or 1
    local inv = getElementData(player, "inv") or {}
    return (inv[item] or 0) >= amount
end

-- Export wrappers
function getInventory(p) return Inventory.get(p) end
function addItem(p, i, a) return Inventory.add(p, i, a) end
function removeItem(p, i, a) return Inventory.remove(p, i, a) end
function hasItem(p, i, a) return Inventory.has(p, i, a) end