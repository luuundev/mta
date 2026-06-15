-- 👤 4. CHARACTER CORE
-- 👤 CHARACTER (FIXED)
Character = {}

function Character.load(player, data)
    if not isElement(player) or not data then return false end

    setElementData(player, "char:loaded", false)

    setElementData(player, "char:id", data.id)
    setElementData(player, "account:id", data.account_id)
    setElementData(player, "char:playtime", data.playtime or 0)
    
    -- Spawn logic
    spawnPlayer(player, 
        data.pos_x or 0, data.pos_y or 0, data.pos_z or 3, 
        data.pos_rot or 0, 
        data.skin or 0, 
        data.interior or 0, 
        data.dimension or 0
    )
    setCameraTarget(player, player)
    
    setElementHealth(player, data.health or 100)
    setPedArmor(player, data.armor or 0)

    -- Init modules
    Money.set(player, data.cash or 5000)
    Inventory.init(player)

    setElementData(player, "char:loaded", true)
    outputDebugString("[VCC-CORE] Character loaded for: " .. getPlayerName(player))
    return true
end

function Character.save(player, db)
    local id = getElementData(player, "char:id")
    if not id or not db then return false end

    local x,y,z = getElementPosition(player)
    local _,_,rot = getElementRotation(player)

    return dbExec(db, [[
        UPDATE characters SET
            pos_x=?, 
            pos_y=?, 
            pos_z=?, 
            pos_rot=?, 
            skin=?, 
            cash=?, 
            health=?, 
            armor=?, 
            playtime=?, 
            interior=?, 
            dimension=? 
        WHERE id=?
    ]],
        x, y, z, 
        rot, 
        getElementModel(player), 
        Money.get(player), 
        getElementHealth(player), 
        getPedArmor(player), 
        getElementData(player, "char:playtime") or 0,
        getElementInterior(player),
        getElementDimension(player),
        id
    )
end

-- Export wrappers
function loadCharacter(p, d) return Character.load(p, d) end
function saveCharacter(p, db) return Character.save(p, db) end