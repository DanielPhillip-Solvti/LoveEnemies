-- Boss tuning. Everything a fight needs lives here, separate from drawing, so
-- artwork can be swapped in later without touching the fight.
-- `moves` is the mix each round draws from in shuffled order. The first entry is
-- the signature attack, the one the player can turn against it; list an attack
-- twice to see it more often. `heatTime` is how long into the chase home it takes
-- to reach full speed. Pauses vary by 30% either way.
-- Distances are pixels, times are seconds, speeds are pixels per second.
return {
    charger = {
        name = "The Charger",
        size = 56,
        prowlSpeed = 110,
        prowlDistance = 230,   -- keeps about this far from the player while sizing them up
        retreatSpeed = 330,
        limpSpeed = 90,
        laneHeight = 110,      -- only charges a player within this height of its own centre
        overshoot = 220,       -- runs this far past its target, so stay near a wall to make it crash
        maxCharge = 900,
        lungeRun = 130,        -- how far a false start goes
        lungeBoost = 1.25,     -- the charge after a false start is this much faster
        windupScale = { stomp = 1.25, pounce = 0.8 }, -- slower and quicker tells than a charge
        stompGap = 0.95,       -- seconds between stomps; `beats` is how many
        gore = { stalkSpeed = 260, stalkTime = 2.2, startRange = 105, windup = 0.70, reach = 120, height = 230, damage = 26, knockback = 420 },
        pounce = { vy = 560, range = 520, lead = 0.8 }, -- about 1s in the air
        wave = { speed = 340, reach = 460, height = 26, damage = 14, knockback = 220 }, -- ground shockwaves; jump them
        minCrashRun = 80,      -- a shorter run-up than this is a harmless bump
        brakeDistance = 90,
        brakeTime = 0.45,
        dizzyTime = 2.2,
        lairRest = 6.0,        -- time in the lair before it recovers from being worn out
        charge = { damage = 30, knockback = 420 },
        crash = { radius = 84, damage = 12, knockback = 260 }, -- shock around a crash; jump it
        -- brakes: stops before walls unless spooked by a bark or excited by the toy
        -- double: one or two more charges follow the first; only the first can brake
        rounds = {
            { puff = 3, prowlTime = 1.1, windup = 0.85, speed = 430, beats = 2, moves = { "charge", "charge", "stomp", "gore" } },
            { puff = 4, prowlTime = 0.8, windup = 0.78, speed = 470, brakes = true, beats = 2, moves = { "charge", "charge", "stomp", "gore", "pounce", "lunge" } },
            { puff = 5, prowlTime = 0.55, windup = 0.7, speed = 510, brakes = true, double = true, secondWindup = 0.60, beats = 3, moves = { "charge", "charge", "stomp", "gore", "pounce", "lunge" } },
        },
        enraged = { runSpeed = 330, fetchSpeed = 200, chargeRange = 420, windup = 0.60, speed = 460, dizzyTime = 1.6, rest = 0.5, heatTime = 12, moves = { "charge", "pounce", "stomp" } },
    },

    leaper = {
        name = "The Leaper",
        size = 64,
        prowlSpeed = 90,
        retreatSpeed = 330,
        limpSpeed = 90,
        laneHeight = 420,      -- ledges are no refuge
        -- vy sets height and air time: 1.1s, 0.6s and 1.4s. radius is the slam's reach.
        -- follows: the marker tracks the player until it starts to fall.
        leaps = {
            leap = { vy = 640, radius = 140 },
            skip = { vy = 340, radius = 60, hops = 3, range = 175 },
            high = { vy = 790, radius = 100, waves = true, follows = true },
        },
        tongue = { reach = 460, height = 30, damage = 18, pull = 260 },
        windupScale = { tongue = 0.8, high = 0.9 }, -- compared with a plain leap
        wave = { speed = 340, reach = 320, height = 26, damage = 14, knockback = 220 }, -- ground shockwaves; jump them
        maxLeap = 620,
        startleReach = 160,    -- a mid-leap bark drops it on a spring this close to its landing spot
        shove = 130,           -- otherwise the bark just moves the landing spot this far
        hearing = 320,         -- extra bark range while it is in the air, so a tap is enough
        brakeTime = 0.55,
        dizzyTime = 2.2,
        lairRest = 6.0,
        charge = { damage = 26, knockback = 380 },              -- hit by its body
        slam = { damage = 24, knockback = 300 },  -- ground shock where it lands
        crash = { radius = 84, damage = 12, knockback = 260 },
        -- avoids: lands short of an armed spring unless shoved or excited by the toy
        rounds = {
            { puff = 3, prowlTime = 1.0, windup = 0.8, moves = { "leap", "leap", "skip", "tongue" } },
            { puff = 4, prowlTime = 0.75, windup = 0.74, moves = { "leap", "leap", "skip", "high", "tongue" } },
            { puff = 5, prowlTime = 0.5, windup = 0.68, avoids = true, double = true, secondWindup = 0.60, moves = { "leap", "leap", "skip", "high", "tongue" } },
        },
        enraged = { runSpeed = 320, fetchSpeed = 200, chargeRange = 480, windup = 0.60, lead = 0.7, dizzyTime = 1.6, rest = 0.4, heatTime = 12, moves = { "leap", "skip", "tongue" } },
    },
    burrower = {
        name = "The Burrower",
        size = 52,
        tunnelSpeed = 420,
        wave = { speed = 340, reach = 380, height = 26, damage = 14, knockback = 220 }, -- ground shockwaves; jump them
        retreatSpeed = 520,
        limpSpeed = 90,
        laneHeight = 150,
        brakeTime = 1.1,       -- how long it stays up after an eruption
        dizzyTime = 2.2,
        lairRest = 6.0,
        charge = { radius = 92, ambushRadius = 70, height = 200, damage = 28, knockback = 360 }, -- the eruption: too tall to jump
        ambushScale = 0.95,    -- wind-up compared with a hole; `strikes` is how many in a row
        ambushPause = 0.25,
        rocks = { each = 5, spacing = 96, size = 14, delay = 0.75, fall = 0.35, from = 420, damage = 16, knockback = 160 },
        crash = { radius = 0, damage = 0, knockback = 0 },
        -- feints: rumbles at up to two holes before settling on one
        rounds = {
            { puff = 3, prowlTime = 1.0, windup = 0.95, strikes = 2, moves = { "hole", "hole", "ambush", "rocks" } },
            { puff = 4, prowlTime = 0.75, windup = 0.88, feints = true, strikes = 3, moves = { "hole", "hole", "ambush", "quake", "rocks" } },
            { puff = 5, prowlTime = 0.5, windup = 0.8, double = true, secondWindup = 0.80, strikes = 3, moves = { "hole", "hole", "ambush", "quake", "rocks" } },
        },
        enraged = { runSpeed = 460, fetchSpeed = 260, chargeRange = 40, windup = 0.65, dizzyTime = 1.6, rest = 0.3, heatTime = 10, moves = { "ambush", "ambush", "quake" } },
    },
    swooper = {
        name = "The Swooper",
        size = 52,
        prowlSpeed = 240,
        prowlDistance = 300,
        hoverHeight = 270,
        dropSpeed = 900,
        feathers = { count = 5, gap = 0.2, speed = 380, damage = 9 },
        loopHeight = 100,      -- the high pass clears a standing player and catches a jumping one
        limpHeight = 90,
        retreatSpeed = 360,
        limpSpeed = 100,
        laneBefore = 220,      -- lane length before and after the target
        laneAfter = 260,
        brakeTime = 0.6,
        dizzyTime = 2.2,
        lairRest = 6.0,
        charge = { damage = 26, knockback = 380 },
        crash = { radius = 0, damage = 0, knockback = 0 },
        -- looks: will not pick a lane that already has a creature in it
        rounds = {
            { puff = 3, prowlTime = 1.5, windup = 0.9, speed = 520, moves = { "swoop", "swoop", "drop", "loop" } },
            { puff = 3, prowlTime = 1.15, windup = 0.84, speed = 560, looks = true, moves = { "swoop", "swoop", "swoop", "drop", "feathers", "loop" } },
            { puff = 4, prowlTime = 0.85, windup = 0.78, speed = 600, looks = true, double = true, secondWindup = 0.65, moves = { "swoop", "swoop", "swoop", "drop", "feathers", "loop" } },
        },
        enraged = { runSpeed = 340, fetchSpeed = 220, chargeRange = 420, overshoot = 420, windup = 0.60, speed = 560, dizzyTime = 1.6, rest = 0.6, heatTime = 12, moves = { "swoop", "drop", "loop" } },
    },
}
