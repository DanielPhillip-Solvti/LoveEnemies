-- Boss tuning. Everything a fight needs lives here, separate from drawing, so
-- artwork can be swapped in later without touching the fight.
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
        minCrashRun = 80,      -- a shorter run-up than this is a harmless bump
        brakeDistance = 90,
        brakeTime = 0.45,
        dizzyTime = 2.2,
        lairRest = 6.0,        -- time in the lair before it recovers from being worn out
        charge = { damage = 30, knockback = 420 },
        crash = { radius = 84, damage = 12, knockback = 260 }, -- shock around a crash; jump it
        -- brakes: stops before walls unless spooked by a bark or excited by the toy
        -- double: a second charge follows the first; only the second fails to brake
        rounds = {
            { puff = 2, prowlTime = 1.1, windup = 0.85, speed = 430 },
            { puff = 3, prowlTime = 1.0, windup = 0.80, speed = 460, brakes = true },
            { puff = 3, prowlTime = 0.9, windup = 0.75, speed = 480, brakes = true, double = true, secondWindup = 0.60 },
        },
        enraged = { runSpeed = 330, fetchSpeed = 200, chargeRange = 420, windup = 0.60, speed = 460, dizzyTime = 1.6, rest = 0.5 },
    },

    leaper = {
        name = "The Leaper",
        size = 64,
        prowlSpeed = 90,
        retreatSpeed = 330,
        limpSpeed = 90,
        laneHeight = 420,      -- ledges are no refuge
        leapVy = 640,          -- about 1.1s in the air, 178px high
        maxLeap = 620,
        startleReach = 160,    -- a mid-leap bark drops it on a spring this close to its landing spot
        shove = 130,           -- otherwise the bark just moves the landing spot this far
        hearing = 320,         -- extra bark range while it is in the air, so a tap is enough
        brakeTime = 0.55,
        dizzyTime = 2.2,
        lairRest = 6.0,
        charge = { damage = 26, knockback = 380 },              -- hit by its body
        slam = { radius = 140, damage = 24, knockback = 300 },  -- ground shock where it lands
        crash = { radius = 84, damage = 12, knockback = 260 },
        -- avoids: lands short of an armed spring unless shoved or excited by the toy
        rounds = {
            { puff = 2, prowlTime = 1.0, windup = 0.80 },
            { puff = 3, prowlTime = 0.9, windup = 0.75 },
            { puff = 3, prowlTime = 0.9, windup = 0.75, avoids = true, double = true, secondWindup = 0.60 },
        },
        enraged = { runSpeed = 320, fetchSpeed = 200, chargeRange = 480, windup = 0.60, lead = 0.7, dizzyTime = 1.6, rest = 0.4 },
    },
    burrower = {
        name = "The Burrower",
        size = 52,
        tunnelSpeed = 420,
        retreatSpeed = 520,
        limpSpeed = 90,
        laneHeight = 150,
        brakeTime = 1.1,       -- how long it stays up after an eruption
        dizzyTime = 2.2,
        lairRest = 6.0,
        charge = { radius = 92, height = 110, damage = 28, knockback = 360 }, -- the eruption
        crash = { radius = 0, damage = 0, knockback = 0 },
        -- feints: rumbles at one hole, then bolts for another
        rounds = {
            { puff = 2, prowlTime = 1.0, windup = 0.95 },
            { puff = 3, prowlTime = 0.9, windup = 0.90, feints = true },
            { puff = 3, prowlTime = 0.9, windup = 0.90, double = true, secondWindup = 0.80 },
        },
        enraged = { runSpeed = 460, fetchSpeed = 260, chargeRange = 40, windup = 0.65, dizzyTime = 1.6, rest = 0.3 },
    },
    swooper = {
        name = "The Swooper",
        size = 52,
        prowlSpeed = 240,
        prowlDistance = 300,
        hoverHeight = 270,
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
            { puff = 2, prowlTime = 1.5, windup = 0.90, speed = 520 },
            { puff = 3, prowlTime = 1.4, windup = 0.90, speed = 540, looks = true },
            { puff = 3, prowlTime = 1.3, windup = 0.85, speed = 560, looks = true, double = true, secondWindup = 0.65 },
        },
        enraged = { runSpeed = 340, fetchSpeed = 220, chargeRange = 420, overshoot = 420, windup = 0.60, speed = 560, dizzyTime = 1.6, rest = 0.6 },
    },
}
