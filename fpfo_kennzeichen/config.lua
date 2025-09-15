Config = {}

Config.itemName = 'kennzeichen'

Config.vehiclesTable = 'owned_vehicles'
Config.plateColumn = 'plate'
Config.ownerColumn = 'owner'


Config.maxLength = 8
Config.allowedPattern = '^[A-Z0-9 ]+$' -- Großbuchstaben, Zahlen und Leerzeichen erlaubt


Config.useDuration = 5000


Config.text = {
    title = 'Wunschkennzeichen',
    prompt = 'Gib das neue Kennzeichen ein:',
    invalid = 'Ungültiges Kennzeichen (nur A-Z, 0-9, Leerzeichen). Max %s Zeichen.',
    notnearvehicle = 'Du musst neben deinem Fahrzeug stehen.',
    notowner = 'Dieses Fahrzeug gehört nicht dir.',
    success = 'Kennzeichen erfolgreich angebracht.',
    dberror = 'Datenbankfehler. Bitte Admin kontaktieren.'
}