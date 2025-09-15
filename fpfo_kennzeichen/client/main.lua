ESX = exports['es_extended']:getSharedObject()

local function notify(msg)
    if lib and lib.notify then
        lib.notify({ description = msg })
    else
        ESX.ShowNotification(msg)
    end
end

local function doProgress(duration, label)
    if lib and lib.progressCircle then
        lib.progressCircle({
            duration = duration,
            anim = {
                dict = 'amb@medic@standing@kneel@idle_a',
                clip = 'idle_a'
            },
            useWhileDead = false,
            canCancel = false,
            disable = { move = true, car = true, combat = true },
        })
    else
        return
    end
end

local function getClosestVehicleSafe()
    local ped = PlayerPedId()
    local coords = GetEntityCoords(ped)
    local okVeh = nil
    local success, veh = pcall(function()
        return GetClosestVehicle(coords, 3.0, 0, 70)
    end)
    if success and veh and veh ~= 0 then
        okVeh = veh
    end

    if not okVeh or okVeh == 0 then
        local status, v = pcall(function() return ESX.Game.GetClosestVehicle() end)
        if status and v and v ~= 0 then
            local dist = #(coords - GetEntityCoords(v))
            if dist <= 5.0 then
                okVeh = v
            end
        end
    end

    return okVeh
end

local function trim(s)
    if not s then return s end
    s = tostring(s)
    return s:match('^%s*(.-)%s*$')
end

function useKennzeichen(data, slot)
    --print('[fpfo_kennzeichen][client] useKennzeichen aufgerufen') -- Debug
    local playerPed = PlayerPedId()

    local vehicle = getClosestVehicleSafe()
    if not vehicle or vehicle == 0 then
        notify(Config.text.notnearvehicle or 'Du musst neben deinem Fahrzeug stehen.')
        --print('[fpfo_kennzeichen][client] Kein Fahrzeug in Reichweite gefunden')
        return false
    end

    local plate = trim(GetVehicleNumberPlateText(vehicle) or '')
    --print(('[fpfo_kennzeichen][client] Gefundenes Fahrzeug: entity=%s plate="%s"'):format(tostring(vehicle),tostring(plate)))

    ESX.UI.Menu.Open('dialog', GetCurrentResourceName(), 'plate_input', {
        title = Config.text.title or 'Wunschkennzeichen'
    }, function(data2, menu)
        local input = tostring(data2.value or '')
        menu.close()

        if not input or input == '' then
            notify(Config.text.invalid or 'Ungültiges Kennzeichen')
            return
        end

        input = trim(input)
        input = string.upper(input)

        if #input > Config.maxLength then
            notify(string.format(Config.text.invalid or 'Ungültig', Config.maxLength))
            --print('[fpfo_kennzeichen][client] Eingabe zu lang: ' .. tostring(input))
            return
        end
        if Config.allowedPattern and not string.match(input, Config.allowedPattern) then
            notify(string.format(Config.text.invalid or 'Ungültig', Config.maxLength))
            --print('[fpfo_kennzeichen][client] Eingabe passt nicht zum Pattern: ' .. tostring(input))
            return
        end

        --print('[fpfo_kennzeichen][client] Starte Animation und Progress für: ' .. tostring(input))
        doProgress(Config.useDuration or 5000, 'Kennzeichen anbringen')

        SetVehicleNumberPlateText(vehicle, input)

        -- Debug vor dem Servercall
        --print(('[fpfo_kennzeichen][client] Rufe Server-Callback: oldPlate="%s", newPlate="%s"'):format(tostring(plate),tostring(input)))

        if ESX and ESX.TriggerServerCallback then
            ESX.TriggerServerCallback('fpfo_kennzeichen:serverCheckAndUpdate', function(accepted)
                --print('[fpfo_kennzeichen][client] Callback erhalten accepted=' .. tostring(accepted))
                if accepted then
                    TriggerServerEvent('fpfo_kennzeichen:removeItem')
                    notify(Config.text.success or 'Kennzeichen gesetzt.')
                else
                    SetVehicleNumberPlateText(vehicle, plate)
                    notify(Config.text.notowner or 'Dieses Fahrzeug gehört nicht dir oder DB Update fehlgeschlagen.')
                end
            end, plate, input)
        else
            --print('[fpfo_kennzeichen][client] ESX.TriggerServerCallback fehlt! TriggerEvent schicken statt Callback.')
            TriggerServerEvent('fpfo_kennzeichen:requestUpdate', plate, input)
        end
    end, function(data2, menu)
        menu.close()
    end)

    return true
end

exports('useKennzeichen', function(data, slot)
    return useKennzeichen(data, slot)
end)