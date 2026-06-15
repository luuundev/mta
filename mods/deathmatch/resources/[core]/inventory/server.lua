--[[
    Inventory System - Server
    Author: Luuuundev
]]

local MAX_SLOTS = 24
local MAX_WEIGHT = 30.0 -- kg

-- Item database: name, weight (kg), stackable, max_stack, icon (emoji hoặc tên)
local ITEM_DB = {
    bread       = { label = "Bánh Mì",      weight = 0.3,  stackable = true,  max_stack = 10, icon = "🍞", type = "food"    },
    water       = { label = "Nước",          weight = 0.5,  stackable = true,  max_stack = 5,  icon = "💧", type = "drink"   },
    medkit      = { label = "Hộp Thuốc",    weight = 1.0,  stackable = true,  max_stack = 3,  icon = "🩺", type = "medical" },
    bandage     = { label = "Băng Gạc",     weight = 0.2,  stackable = true,  max_stack = 10, icon = "🩹", type = "medical" },
    pistol      = { label = "Súng Lục",     weight = 1.5,  stackable = false, max_stack = 1,  icon = "🔫", type = "weapon"  },
    ammo_pistol = { label = "Đạn Lục",      weight = 0.1,  stackable = true,  max_stack = 50, icon = "🔶", type = "ammo"    },
    phone       = { label = "Điện Thoại",   weight = 0.3,  stackable = false, max_stack = 1,  icon = "📱", type = "misc"    },
    id_card     = { label = "CCCD",          weight = 0.05, stackable = false, max_stack = 1,  icon = "🪪", type = "misc"    },
    money_bag   = { label = "Túi Tiền",     weight = 0.2,  stackable = true,  max_stack = 5,  icon = "💰", type = "misc"    },
    rope        = { label = "Dây Thừng",    weight = 0.5,  stackable = true,  max_stack = 3,  icon = "🪢", type = "tool"    },
}

local playerInventory = {}

-- Tính tổng weight
local function calcWeight(inv)
    local total = 0
    for _, slot in ipairs(inv) do
        if slot.id ~= "" then
            local item = ITEM_DB[slot.id]
            if item then
                total = total + (item.weight * slot.amount)
            end
        end
    end
    return math.floor(total * 10) / 10
end

-- Tạo inventory rỗng với MAX_SLOTS slot
local function createEmptyInventory()
    local inv = {}
    for i = 1, MAX_SLOTS do
        inv[i] = { id = "", amount = 0, slot = i }
    end
    return inv
end

-- Thêm item vào inventory
local function addItem(inv, itemId, amount)
    local item = ITEM_DB[itemId]
    if not item then return false, "Item không tồn tại" end

    local needed = amount

    -- Stack vào ô đã có item cùng loại
    if item.stackable then
        for _, slot in ipairs(inv) do
            if slot.id == itemId and slot.amount < item.max_stack then
                local canAdd = math.min(item.max_stack - slot.amount, needed)
                slot.amount = slot.amount + canAdd
                needed = needed - canAdd
                if needed <= 0 then return true end
            end
        end
    end

    -- Tìm ô trống
    for _, slot in ipairs(inv) do
        if slot.id == "" then
            local take = math.min(item.max_stack, needed)
            slot.id = itemId
            slot.amount = take
            needed = needed - take
            if needed <= 0 then return true end
        end
    end

    if needed > 0 then
        return false, "Túi đồ đầy!"
    end
    return true
end

-- Sync inventory tới client
local function syncInventory(player)
    local inv = playerInventory[player]
    if not inv then return end
    local weight = calcWeight(inv)
    triggerClientEvent(player, "inv:sync", player, inv, weight, MAX_WEIGHT, ITEM_DB)
end

-- ============ EVENT HANDLERS ============

addEventHandler("onPlayerJoin", root, function()
    playerInventory[source] = createEmptyInventory()

    -- Thêm đồ mẫu khi vào game
    addItem(playerInventory[source], "bread", 2)
    addItem(playerInventory[source], "water", 3)
    addItem(playerInventory[source], "medkit", 1)
    addItem(playerInventory[source], "bandage", 5)
    addItem(playerInventory[source], "id_card", 1)
    addItem(playerInventory[source], "phone", 1)
    addItem(playerInventory[source], "ammo_pistol", 20)

    syncInventory(source)
end)

addEventHandler("onPlayerQuit", root, function()
    playerInventory[source] = nil
end)

-- Client yêu cầu dùng item
addEvent("inv:useItem", true)
addEventHandler("inv:useItem", root, function(slotIndex)
    local inv = playerInventory[source]
    if not inv then return end

    local slot = inv[slotIndex]
    if not slot or slot.id == "" then return end

    local item = ITEM_DB[slot.id]
    if not item then return end

    -- Xử lý theo loại
    if item.type == "food" then
        -- Ăn: tăng HP
        local hp = getElementHealth(source)
        setElementHealth(source, math.min(100, hp + 15))
        outputChatBox("[INVENTORY] Bạn đã ăn " .. item.label .. ". HP +15", source, 0, 200, 0)
        slot.amount = slot.amount - 1
        if slot.amount <= 0 then
            slot.id = ""
            slot.amount = 0
        end

    elseif item.type == "drink" then
        local hp = getElementHealth(source)
        setElementHealth(source, math.min(100, hp + 10))
        outputChatBox("[INVENTORY] Bạn đã uống " .. item.label .. ". HP +10", source, 0, 150, 255)
        slot.amount = slot.amount - 1
        if slot.amount <= 0 then
            slot.id = ""
            slot.amount = 0
        end

    elseif item.type == "medical" then
        local hp = getElementHealth(source)
        setElementHealth(source, math.min(100, hp + 25))
        outputChatBox("[INVENTORY] Dùng " .. item.label .. ". HP +25", source, 255, 100, 100)
        slot.amount = slot.amount - 1
        if slot.amount <= 0 then
            slot.id = ""
            slot.amount = 0
        end

    else
        outputChatBox("[INVENTORY] Không thể dùng " .. item.label .. " theo cách này.", source, 200, 200, 0)
        return
    end

    syncInventory(source)
end)

-- Client yêu cầu bỏ item
addEvent("inv:dropItem", true)
addEventHandler("inv:dropItem", root, function(slotIndex, amount)
    local inv = playerInventory[source]
    if not inv then return end

    local slot = inv[slotIndex]
    if not slot or slot.id == "" then return end

    local item = ITEM_DB[slot.id]
    local dropAmt = math.min(amount or 1, slot.amount)

    outputChatBox("[INVENTORY] Bạn đã bỏ " .. dropAmt .. "x " .. item.label, source, 255, 100, 0)

    slot.amount = slot.amount - dropAmt
    if slot.amount <= 0 then
        slot.id = ""
        slot.amount = 0
    end

    syncInventory(source)
end)

-- Client kéo item từ slot A sang slot B
addEvent("inv:moveItem", true)
addEventHandler("inv:moveItem", root, function(fromSlot, toSlot)
    local inv = playerInventory[source]
    if not inv then return end

    if fromSlot == toSlot then return end
    if fromSlot < 1 or fromSlot > MAX_SLOTS then return end
    if toSlot < 1 or toSlot > MAX_SLOTS then return end

    local from = inv[fromSlot]
    local to   = inv[toSlot]

    -- Nếu cùng item và stackable → merge
    if to.id == from.id and from.id ~= "" then
        local item = ITEM_DB[from.id]
        if item and item.stackable then
            local canAdd = math.min(item.max_stack - to.amount, from.amount)
            to.amount  = to.amount + canAdd
            from.amount = from.amount - canAdd
            if from.amount <= 0 then
                from.id = ""
                from.amount = 0
            end
            syncInventory(source)
            return
        end
    end

    -- Swap
    local tmpId     = to.id
    local tmpAmount = to.amount
    to.id     = from.id
    to.amount = from.amount
    from.id     = tmpId
    from.amount = tmpAmount

    syncInventory(source)
end)

-- Admin: thêm item cho player (dùng /giveitem [id] [itemId] [amount])
addCommandHandler("giveitem", function(player, _, targetId, itemId, amountStr)
    if not isObjectInACLGroup("user." .. getAccountName(getPlayerAccount(player)), aclGetGroup("Admin")) then
        outputChatBox("Bạn không có quyền.", player, 255, 0, 0)
        return
    end

    local target = getPlayerFromName(targetId) or getElementsByType("player")[tonumber(targetId)]
    if not target then
        outputChatBox("Không tìm thấy player.", player, 255, 0, 0)
        return
    end

    local amount = tonumber(amountStr) or 1
    if not ITEM_DB[itemId] then
        outputChatBox("Item không tồn tại: " .. tostring(itemId), player, 255, 0, 0)
        return
    end

    local ok, err = addItem(playerInventory[target], itemId, amount)
    if ok then
        syncInventory(target)
        outputChatBox("[ADMIN] Đã cho " .. getPlayerName(target) .. " " .. amount .. "x " .. itemId, player, 0, 255, 0)
    else
        outputChatBox("[ADMIN] Lỗi: " .. (err or "unknown"), player, 255, 0, 0)
    end
end)
