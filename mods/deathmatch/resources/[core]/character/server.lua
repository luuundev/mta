function getDB()
    local mysql = getResourceFromName("mysql")

    if mysql and getResourceState(mysql) == "running" then
        return exports.mysql:getConnection()
    end

    return false
end


addEventHandler("onResourceStart", resourceRoot, function()

    local db = getDB()
    if not db then return end

    dbExec(db, [[
        CREATE TABLE IF NOT EXISTS characters (
            id INT AUTO_INCREMENT PRIMARY KEY,
            account_id INT NOT NULL UNIQUE,
            char_name VARCHAR(64),

            pos_x FLOAT DEFAULT 1715.28,
            pos_y FLOAT DEFAULT 1299.01,
            pos_z FLOAT DEFAULT 10.8279,
            pos_rot FLOAT DEFAULT 271.935,

            health FLOAT DEFAULT 100,
            armor FLOAT DEFAULT 0,
            playtime INT DEFAULT 0,
            last_login DATETIME NULL,

            skin INT DEFAULT 0,
            cash INT DEFAULT 5000,

            interior INT DEFAULT 0,
            dimension INT DEFAULT 0
        )
    ]])

    outputDebugString("[CHARACTER] System loaded.")
end)


function loadPlayerCharacter(player, accountID, charName)

    local db = getDB()
    if not db then return false end

    setElementFrozen(player, true)
    fadeCamera(player, false)
    setElementData(player, "loading:character", true)

    dbQuery(function(qh)

        local result = dbPoll(qh, -1)
        if not result then return end

        -- CREATE IF NOT EXISTS
        if #result == 0 then
            dbExec(db,
                "INSERT INTO characters (account_id, char_name, last_login) VALUES (?, ?, NOW())",
                accountID, charName
            )

            result = dbPoll(dbQuery(db,
                "SELECT * FROM characters WHERE account_id=? LIMIT 1",
                accountID
            ), -1)
        end

        local char = result[1]
        if not char then return end

        setElementData(player, "char:id", char.id)
        setElementData(player, "account:id", accountID)
        setElementData(player, "char:playtime", char.playtime or 0)

        setElementData(player, "char:data", char)

        spawnPlayer(player,
            char.pos_x, char.pos_y, char.pos_z,
            char.pos_rot,
            char.skin,
            char.interior,
            char.dimension
        )

        setElementHealth(player, char.health or 100)
        setPedArmor(player, char.armor or 0)

        exports.money:setMoney(player, char.cash or 5000)

        dbExec(db, "UPDATE characters SET last_login=NOW() WHERE id=?", char.id)

        setCameraTarget(player, player)
        fadeCamera(player, true)

        setElementFrozen(player, false)
        setElementData(player, "loading:character", false)

        outputDebugString("[CHARACTER] Loaded: "..getPlayerName(player))

    end, db, "SELECT * FROM characters WHERE account_id=? LIMIT 1", accountID)

    return true
end


function saveCharacter(player)

    local accountID = getElementData(player, "account:id")
    if not accountID then return end

    local db = getDB()
    if not db then return end

    local x,y,z = getElementPosition(player)
    local _,_,rot = getElementRotation(player)

    dbExec(db, [[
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
        WHERE account_id=?
    ]],
        x,y,z,
        rot,
        getElementModel(player),
        exports.money:getMoney(player) or 0,
        getElementHealth(player),
        getPedArmor(player),
        getElementData(player, "char:playtime") or 0,
        getElementInterior(player),
        getElementDimension(player),
        accountID
    )

    outputDebugString("[CHARACTER] Saved: "..getPlayerName(player))
end


addEventHandler("onPlayerQuit", root, function()
    saveCharacter(source)
end)


addEventHandler("onResourceStop", resourceRoot, function()
    for _, player in ipairs(getElementsByType("player")) do
        saveCharacter(player)
    end
end)


setTimer(function()
    for _, player in ipairs(getElementsByType("player")) do

        if not getElementData(player, "loading:character") then
            local playtime = getElementData(player, "char:playtime") or 0
            setElementData(player, "char:playtime", playtime + 1)
        end

    end
end, 60000, 0)