ESX = exports['es_extended']:getSharedObject()

local MySQL = MySQL

local function getIdentifier(source)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return nil end
    return xPlayer.identifier
end


local function safeQuery(query, params)
    local ok, res = pcall(function()
        if MySQL.query and MySQL.query.await then
            return MySQL.query.await(query, params)
        else
            return MySQL.query(query, params)
        end
    end)
    if not ok then
        --print('[fpfo_kennzeichen] safeQuery Fehler:', res)
        return nil
    end
    return res
end

local function safeUpdate(query, params)
    local ok, res = pcall(function()
        if MySQL.update and MySQL.update.await then
            return MySQL.update.await(query, params)
        elseif MySQL.execute and MySQL.execute.await then
            return MySQL.execute.await(query, params)
        else
            return MySQL.execute(query, params)
        end
    end)
    if not ok then
        --print('[fpfo_kennzeichen] safeUpdate Fehler:', res)
        return nil, res
    end
    return res
end

local function isPlateOwnedBy(plate, identifier)
    --print(('[fpfo_kennzeichen] DEBUG -> isPlateOwnedBy aufgerufen | identifier=%s | plate="%s"'):format(tostring(identifier), tostring(plate)))

    local query = string.format("SELECT vehicle, %s FROM %s WHERE %s = ?", Config.plateColumn, Config.vehiclesTable,
        Config.ownerColumn)
    local result = safeQuery(query, { identifier })

    if not result then
        --print('[fpfo_kennzeichen] DEBUG -> safeQuery returned nil')
        return false
    end

    --print(('[fpfo_kennzeichen] DEBUG -> SQL rows found: %s'):format(#result))

    for i, row in ipairs(result) do
        --print(('[fpfo_kennzeichen] DEBUG -> Row %d raw plate-column: %s'):format(i, tostring(row[Config.plateColumn])))

        if row.vehicle then
            local ok, vehicleData = pcall(function() return json.decode(row.vehicle or '{}') end)
            if ok and vehicleData then
                --print(('[fpfo_kennzeichen] DEBUG -> Row %d vehicle.json plate: %s'):format(i, tostring(vehicleData.plate)))
                if tostring(vehicleData.plate) == tostring(plate) then
                    --print('[fpfo_kennzeichen] DEBUG -> Match: vehicle JSON plate matched')
                    return true
                end
            else
                --print(('[fpfo_kennzeichen] DEBUG -> Row %d vehicle JSON decode failed or empty'):format(i))
            end
        end

        if row[Config.plateColumn] and tostring(row[Config.plateColumn]) == tostring(plate) then
            --print('[fpfo_kennzeichen] DEBUG -> Match: plate column matched')
            return true
        end
    end

    --print('[fpfo_kennzeichen] DEBUG -> Kein Match gefunden für identifier/plate')
    return false
end

local function updatePlateInDB(oldPlate, newPlate, identifier)
    local selQuery = string.format("SELECT vehicle FROM %s WHERE %s = ? AND %s = ? LIMIT 1", Config.vehiclesTable,
        Config.ownerColumn, Config.plateColumn)
    local selResult = safeQuery(selQuery, { identifier, oldPlate })

    if selResult and selResult[1] and selResult[1].vehicle then
        local ok, vehicleData = pcall(function() return json.decode(selResult[1].vehicle or '{}') end)
        if ok and vehicleData then
            vehicleData.plate = newPlate

            local updateQuery = string.format("UPDATE %s SET %s = ?, vehicle = ? WHERE %s = ? AND %s = ?",
                Config.vehiclesTable, Config.plateColumn, Config.ownerColumn, Config.plateColumn)
            local res, err = safeUpdate(updateQuery, { newPlate, json.encode(vehicleData), identifier, oldPlate })
            if res then
                if type(res) == "table" and res.affectedRows then
                    return res.affectedRows > 0
                end
                if type(res) == "number" then
                    return res > 0
                end
                if res == true then
                    return true
                end
            else
                --print('[fpfo_kennzeichen] updatePlateInDB: Update mit vehicle fehlgeschlagen, versuche plate-only.')
            end
        end
    end

    local fallbackQuery = string.format("UPDATE %s SET %s = ? WHERE %s = ? AND %s = ?", Config.vehiclesTable,
        Config.plateColumn, Config.ownerColumn, Config.plateColumn)
    local res2, err2 = safeUpdate(fallbackQuery, { newPlate, identifier, oldPlate })
    if res2 then
        if type(res2) == "table" and res2.affectedRows then
            return res2.affectedRows > 0
        end
        if type(res2) == "number" then
            return res2 > 0
        end
        if res2 == true then
            return true
        end
    else
        --print('[fpfo_kennzeichen] updatePlateInDB Fallback fehlgeschlagen:', err2)
    end

    return false
end

function useKennzeichen(source, plate, newPlate)
    source = tonumber(source)
    if not source or not plate or not newPlate then return false end
    local identifier = getIdentifier(source)
    if not identifier then return false end

    if not isPlateOwnedBy(plate, identifier) then
        TriggerClientEvent('fpfo_kennzeichen:notify', source, Config.text.notowner)
        return false
    end

    local ok, err = pcall(function()
        local success = updatePlateInDB(plate, newPlate, identifier)
        if success then
            TriggerClientEvent('fpfo_kennzeichen:notify', source, Config.text.success)
            return true
        else
            TriggerClientEvent('fpfo_kennzeichen:notify', source, Config.text.dberror)
            return false
        end
    end)
    if not ok then
        --print('[fpfo_kennzeichen] DB-Fehler:', err)
        TriggerClientEvent('fpfo_kennzeichen:notify', source, Config.text.dberror)
        return false
    end
end

RegisterNetEvent('fpfo_kennzeichen:removeItem', function()
    local src = source
    local ok, err = pcall(function()
        exports.ox_inventory:RemoveItem(src, Config.itemName, 1)
    end)
    if not ok then
        print('[fpfo_kennzeichen] Fehler beim Entfernen des Items:', err)
    end
end)

ESX.RegisterServerCallback('fpfo_kennzeichen:serverCheckAndUpdate', function(source, cb, oldPlate, newPlate)
    local identifier = getIdentifier(source)
    if not identifier then
        cb(false)
        return
    end

    if not isPlateOwnedBy(oldPlate, identifier) then
        TriggerClientEvent('fpfo_kennzeichen:notify', source, Config.text.notowner)
        cb(false)
        return
    end

    local success = updatePlateInDB(oldPlate, newPlate, identifier)
    if success then
        TriggerClientEvent('fpfo_kennzeichen:notify', source, Config.text.success)
        cb(true)
    else
        TriggerClientEvent('fpfo_kennzeichen:notify', source, Config.text.dberror)
        cb(false)
    end
end)