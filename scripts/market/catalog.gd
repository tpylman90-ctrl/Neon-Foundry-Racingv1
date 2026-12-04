extends RefCounted

# All amounts are fictional, earned in-game credits. No external checkout.
const PLACES := {
    "craft": {"name":"Talon Motors","hint":"SHOWROOM / FOUNDRY AVENUE","short":"C","position":Vector2(0,211),"color":Color("#efad6d")},
    "upgrade": {"name":"Forge Dynamics","hint":"TUNING / WEST FOUNDRY","short":"U","position":Vector2(-165,257),"color":Color("#8ce0db")},
    "paint": {"name":"Prism Finish","hint":"PAINT / NEON EXCHANGE","short":"P","position":Vector2(0,439),"color":Color("#e6a5dc")},
    "decor": {"name":"Bay & Beam","hint":"GARAGE GOODS / CANAL ROAD","short":"D","position":Vector2(170,591),"color":Color("#bbd9ab")},
    "courier": {"name":"Ion Courier","hint":"SERVICE COURT / PRESS ROW","short":"★","position":Vector2(0,140),"color":Color("#f6d694")},
}
const DELIVERY := [Vector2(0,172),Vector2(0,239),Vector2(0,332),Vector2(0,409)]
const DELIVERY_NAMES := ["Foundry junction","Exchange approach","Transit platform","Exchange depot"]
const REWARD := 650
const DELIVERY_SECONDS := 105.0
const ITEMS := {
    "yardbird":{"kind":"craft","name":"Yardbird 01","description":"Your original open-cockpit starter.","price":0},
    "kite":{"kind":"craft","name":"Kite S2","description":"Low swept body, twin exhausts and a contrasting ivory deck stripe.","price":420},
    "drive":{"kind":"upgrade","name":"Flux drive","description":"Each stage adds 9% top speed and 13% acceleration.","price":220},
    "stability":{"kind":"upgrade","name":"Vector stabilizers","description":"Each stage adds 7.5% steering response.","price":190},
    "factory":{"kind":"paint","name":"Factory finish","description":"Restore the current craft’s original livery.","price":0},
    "petrol":{"kind":"paint","name":"Petrol metallic","description":"Deep teal with fine metallic highlights.","price":75,"color":Color("#286e76")},
    "ivory":{"kind":"paint","name":"Ivory enamel","description":"Warm white paint for a vintage works livery.","price":95,"color":Color("#dbc7a5")},
    "orchid":{"kind":"paint","name":"Orchid pearl","description":"Deep purple with a glossy clearcoat.","price":110,"color":Color("#9b4b88")},
    "toolwall":{"kind":"decor","name":"Copper tool wall","description":"Slatted wall, drill stand and a furnished workbench.","price":125,"slot":"wall"},
    "banner":{"kind":"decor","name":"Neon Foundry sign","description":"Lit graphic panel for the workbench wall.","price":105,"slot":"wall"},
    "pad":{"kind":"decor","name":"Ion parking lights","description":"Cyan illuminated rails framing the garage display pad.","price":145,"slot":"pad"},
    "plinth":{"kind":"decor","name":"Workshop display plinth","description":"A lit trophy pedestal for the lounge corner.","price":165,"slot":"corner"},
}
const STOCK := {
    "craft":["yardbird","kite"],"upgrade":["drive","stability"],"paint":["factory","petrol","ivory","orchid"],
    "decor":["toolwall","banner","pad","plinth"],"garage":["toolwall","banner","pad","plinth"],
}
