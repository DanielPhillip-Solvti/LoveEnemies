local Archetypes = require("src.archetypes")
local Collision = require("src.collision")

local Actor = {}
Actor.__index = Actor

Actor.GRAVITY = 1150

local nextActorId = 1

function Actor.resetIds()
    nextActorId = 1
end

local function approach(current, target, maxDelta)
    if current < target then
        return math.min(current + maxDelta, target)
    elseif current > target then
        return math.max(current - maxDelta, target)
    end
    return target
end

function Actor.new(archetypeDef, x, y, team, stats)
    local self = setmetatable({}, Actor)
    self.id = nextActorId
    nextActorId = nextActorId + 1

    self.stats = stats
    self.team = team or "enemy"
    self.x = x
    self.y = y
    self.vx = 0
    self.vy = 0
    self.facing = (team == "player") and 1 or -1
    self.aimX = x + self.facing * 40
    self.aimY = y

    self.onGround = false
    self.onCeiling = false
    self.onWallLeft = false
    self.onWallRight = false

    self.coyoteTimer = 0
    self.wallCoyoteTimer = 0
    self.lastWallDir = 0
    self.wallJumpLockTimer = 0
    self.hopTimer = 0
    self.dropThroughTimer = 0
    self.standingPlatform = nil
    self.standingOnOneWay = false
    self.attackCooldown = 0
    self.hitFlashTimer = 0
    self.hazardCooldown = 0
    self.bounceCooldown = 0
    self.inWater = false
    self.waterBuoyancy = 0
    self.alive = true
    self.guard = false
    self.captured = false
    self.capturedNet = nil

    self:setArchetype(archetypeDef, true)
    return self
end

function Actor:setArchetype(archetypeDef, resetHp)
    local hpRatio = (self.maxHp and self.maxHp > 0) and (self.hp / self.maxHp) or 1.0
    self.archetype = archetypeDef

    -- Clone movement/attack so per-actor stat overrides never mutate the shared archetypes
    self.movement = {}
    for k, v in pairs(Archetypes.MOVEMENT[archetypeDef.movement]) do
        self.movement[k] = v
    end
    self.attack = {}
    for k, v in pairs(Archetypes.ATTACK[archetypeDef.attack]) do
        self.attack[k] = v
    end

    local maxHp = archetypeDef.maxHp or 100
    local st = self.stats
    if st then
        if st.maxHp then maxHp = st.maxHp end
        if st.moveSpeed then self.movement.moveSpeed = st.moveSpeed end
        if st.damage then self.attack.damage = st.damage end
        if st.cooldown then self.attack.cooldown = st.cooldown end
        if st.projectileSpeed then self.attack.projectileSpeed = st.projectileSpeed end
    end

    self.size = archetypeDef.size or 22
    self.halfW = self.size * 0.5
    self.halfH = self.size * 0.5
    self.maxHp = maxHp
    if resetHp then
        self.hp = self.maxHp
    else
        self.hp = math.max(1, math.floor(self.maxHp * hpRatio + 0.5))
    end

    self.airJumpsLeft = self.movement.maxAirJumps or 0
    self.wallJumpLockTimer = 0
    self.hopTimer = 0
end

function Actor:update(dt, intent, tilemap, combat, platforms)
    if not self.alive then
        return
    end
    if self.captured then
        self.vx = 0
        self.vy = 0
        return
    end

    local mv = self.movement
    local atk = self.attack
    local moveX = intent.moveX or 0
    local moveY = intent.moveY or 0
    local jumpPressed = intent.jumpPressed or false
    local jumpHeld = intent.jumpHeld or false
    local dropPressed = intent.dropPressed or false
    local attackPressed = intent.attackPressed or false

    if math.abs(moveX) > 0.05 then
        self.facing = (moveX > 0) and 1 or -1
    end
    self.aimX = intent.aimX or (self.x + self.facing * 50)
    self.aimY = intent.aimY or self.y

    -- Timers
    if self.attackCooldown > 0 then
        self.attackCooldown = math.max(0, self.attackCooldown - dt)
    end
    if self.hitFlashTimer > 0 then
        self.hitFlashTimer = math.max(0, self.hitFlashTimer - dt)
    end
    if self.hazardCooldown > 0 then
        self.hazardCooldown = math.max(0, self.hazardCooldown - dt)
    end
    if self.bounceCooldown > 0 then
        self.bounceCooldown = math.max(0, self.bounceCooldown - dt)
    end
    if self.wallJumpLockTimer > 0 then
        self.wallJumpLockTimer = math.max(0, self.wallJumpLockTimer - dt)
    end
    if self.hopTimer > 0 then
        self.hopTimer = math.max(0, self.hopTimer - dt)
    end
    if self.dropThroughTimer > 0 then
        self.dropThroughTimer = math.max(0, self.dropThroughTimer - dt)
    end

    -- Allow grounded non-flyers to drop through one-way & moving platforms
    if dropPressed and not mv.canFly and self.onGround and self.standingOnOneWay then
        self.dropThroughTimer = 0.22
        self.onGround = false
        self.coyoteTimer = 0
        self.standingPlatform = nil
        self.standingOnOneWay = false
    end

    -- Carry rider along moving (gliding / swinging) platform delta
    if self.standingPlatform and self.onGround and not mv.canFly and self.dropThroughTimer <= 0 then
        local plat = self.standingPlatform
        self.x = self.x + plat.dx
        self.y = self.y + plat.dy
        Collision.clampToTilemap(self, tilemap)
    end

    -- Refresh coyote & air jump state from previous frame's collision sensors
    if self.onGround then
        self.coyoteTimer = 0.10
        self.airJumpsLeft = mv.maxAirJumps or 0
        self.wallCoyoteTimer = 0
    else
        self.coyoteTimer = math.max(0, self.coyoteTimer - dt)
    end

    if (self.onWallLeft or self.onWallRight) and not self.onGround then
        self.wallCoyoteTimer = 0.10
        self.lastWallDir = self.onWallLeft and -1 or 1
    else
        self.wallCoyoteTimer = math.max(0, self.wallCoyoteTimer - dt)
    end

    -- Movement execution by archetype
    local speedMul = self.speedMul or 1
    if mv.canFly then
        local len = math.sqrt(moveX * moveX + moveY * moveY)
        local ix, iy = moveX, moveY
        if len > 1.0 then
            ix, iy = moveX / len, moveY / len
        end
        local targetVx = ix * mv.moveSpeed * speedMul
        local targetVy = iy * mv.moveSpeed * speedMul
        if len > 0.05 then
            self.vx = approach(self.vx, targetVx, mv.flyAccel * dt)
            self.vy = approach(self.vy, targetVy, mv.flyAccel * dt)
        else
            local damp = math.exp(-mv.flyDrag * dt)
            self.vx = self.vx * damp
            self.vy = self.vy * damp
        end
        if self.inWater then
            local drag = math.exp(-2.0 * dt)
            self.vx = self.vx * drag
            self.vy = self.vy * drag
            self.vy = self.vy - (self.waterBuoyancy or 700) * 0.25 * dt
        end
    else
        -- Horizontal movement
        if self.onGround then
            if mv.canWalk then
                local targetVx = moveX * mv.moveSpeed * speedMul
                self.vx = approach(self.vx, targetVx, mv.groundAccel * dt)
            elseif mv.canHop then
                -- Jumping archetype: hops on ground instead of continuous walking
                if math.abs(moveX) > 0.15 and self.hopTimer <= 0 and not jumpPressed then
                    self.vx = (moveX > 0 and 1 or -1) * mv.hopVx * speedMul
                    self.vy = -mv.hopVy
                    self.onGround = false
                    self.coyoteTimer = 0
                    self.hopTimer = mv.hopCooldown
                else
                    self.vx = approach(self.vx, 0, mv.groundAccel * dt)
                end
            end
        else
            local accel = mv.airAccel
            if self.wallJumpLockTimer > 0 then
                accel = accel * 0.25
            end
            local targetVx = moveX * mv.moveSpeed * speedMul
            self.vx = approach(self.vx, targetVx, accel * dt)
        end

        -- Jump / Wall Jump / Double Jump
        if jumpPressed and mv.canJump then
            if self.onGround or self.coyoteTimer > 0 then
                self.vy = -mv.jumpVy
                self.onGround = false
                self.coyoteTimer = 0
                if mv.canHop and math.abs(moveX) > 0.1 then
                    self.vx = (moveX > 0 and 1 or -1) * mv.moveSpeed * speedMul
                end
            elseif mv.canWallJump and (self.onWallLeft or self.onWallRight or self.wallCoyoteTimer > 0) then
                local wallDir = self.onWallLeft and -1 or (self.onWallRight and 1 or self.lastWallDir)
                self.vx = -wallDir * mv.wallJumpVx
                self.vy = -mv.wallJumpVy
                self.facing = -wallDir
                self.wallJumpLockTimer = 0.13
                self.wallCoyoteTimer = 0
                -- Wall jump refreshes air double-jump for fluid vertical climbing
                self.airJumpsLeft = mv.maxAirJumps or 0
            elseif mv.canDoubleJump and self.airJumpsLeft > 0 then
                self.vy = -mv.airJumpVy
                self.airJumpsLeft = self.airJumpsLeft - 1
                if math.abs(moveX) > 0.1 then
                    self.vx = (moveX > 0 and 1 or -1) * mv.moveSpeed * 0.92 * speedMul
                end
            end
        end

        -- Gravity & variable jump / wall slide
        local gravScale = mv.gravityScale or 1
        if self.inWater then
            gravScale = gravScale * 0.25
        end
        local grav = Actor.GRAVITY * gravScale
        if self.vy < 0 and not jumpHeld and mv.canJump and not self.inWater then
            grav = grav * 1.65
        end
        self.vy = self.vy + grav * dt

        if self.inWater then
            self.vy = self.vy - (self.waterBuoyancy or 700) * 0.9 * dt
            if jumpHeld then
                self.vy = self.vy - 900 * dt
            end
            local drag = math.exp(-2.4 * dt)
            self.vx = self.vx * drag
            self.vy = self.vy * drag
            if self.vy > 190 then self.vy = 190 end
            if self.vy < -320 then self.vy = -320 end
        end
        self.vy = math.min(self.vy, 780)

        -- Wall slide clamp
        if mv.canWallJump and not self.onGround and not self.inWater and self.vy > 0 then
            local pressingWall = (self.onWallLeft and moveX < -0.1) or (self.onWallRight and moveX > 0.1)
            local touchingWall = self.onWallLeft or self.onWallRight
            if pressingWall or (touchingWall and self.vy > mv.wallSlideSpeed) then
                local slideCap = pressingWall and mv.wallSlideSpeed or (mv.wallSlideSpeed * 1.35)
                if self.vy > slideCap then
                    self.vy = slideCap
                end
            end
        end
    end

    -- Resolve tilemap & dynamic platform collisions
    Collision.resolveTilemap(self, tilemap, dt, platforms)

    -- Handle attacks
    if attackPressed and self.attackCooldown <= 0 then
        self.attackCooldown = atk.cooldown
        if atk.id == "ranged" then
            combat:spawnProjectile(self, self.aimX, self.aimY)
        elseif atk.id == "melee" then
            combat:spawnMeleeSwing(self, self.aimX, self.aimY)
        end
    end
end

function Actor:draw(showDebugState)
    if not self.alive or self.burrowed then
        return
    end

    local mv = self.movement
    local atk = self.attack
    local r, g, b
    if self.hitFlashTimer > 0 then
        r, g, b = 1.0, 1.0, 1.0
    elseif self.team == "player" then
        r, g, b = 0.22, 0.84, 0.98
    else
        local ec = self.archetype.enemyColor
        r, g, b = ec[1], ec[2], ec[3]
    end

    -- 1. Main body primitive (square or circle, no animation)
    if mv.shape == "circle" then
        love.graphics.setColor(r, g, b, 1.0)
        love.graphics.circle("fill", self.x, self.y, self.halfW)
        love.graphics.setColor(0.95, 0.98, 1.0, 0.9)
        love.graphics.circle("line", self.x, self.y, self.halfW)
        -- Inner ring distinguishes flyer
        love.graphics.setColor(0.08, 0.10, 0.14, 0.75)
        love.graphics.circle("line", self.x, self.y, self.halfW * 0.55)
        if self.guard then
            love.graphics.setColor(1.0, 0.80, 0.35, 0.95)
            love.graphics.setLineWidth(2)
            love.graphics.circle("line", self.x, self.y, self.halfW + 3)
            love.graphics.setLineWidth(1)
        end
    else
        local x0 = self.x - self.halfW
        local y0 = self.y - self.halfH
        love.graphics.setColor(r, g, b, 1.0)
        love.graphics.rectangle("fill", x0, y0, self.size, self.size)
        love.graphics.setColor(0.95, 0.98, 1.0, 0.9)
        love.graphics.rectangle("line", x0, y0, self.size, self.size)
        if self.guard then
            love.graphics.setColor(1.0, 0.80, 0.35, 0.95)
            love.graphics.setLineWidth(2)
            love.graphics.rectangle("line", x0 - 3, y0 - 3, self.size + 6, self.size + 6)
            love.graphics.setLineWidth(1)
        end

        -- Inner primitive differentiates walk vs jump vs walk_jump cleanly
        love.graphics.setColor(0.08, 0.10, 0.14, 0.78)
        if mv.id == "jump" then
            local inset = 5
            love.graphics.rectangle("line", x0 + inset, y0 + inset, self.size - inset * 2, self.size - inset * 2)
        elseif mv.id == "walk_jump" then
            local inset = 6
            love.graphics.rectangle("fill", x0 + inset, y0 + inset, self.size - inset * 2, self.size - inset * 2)
        end
    end

    -- 2. Attack archetype primitive on aim vector (circle for ranged, square for melee)
    local dx = self.aimX - self.x
    local dy = self.aimY - self.y
    local len = math.sqrt(dx * dx + dy * dy)
    local nx = (len > 0.001) and (dx / len) or self.facing
    local ny = (len > 0.001) and (dy / len) or 0
    local indX = self.x + nx * (self.halfW + 4)
    local indY = self.y + ny * (self.halfH + 4)

    if atk.id == "ranged" then
        love.graphics.setColor(1.0, 0.95, 0.45, 1.0)
        love.graphics.circle("fill", indX, indY, 3.5)
    else
        love.graphics.setColor(1.0, 0.42, 0.35, 1.0)
        love.graphics.rectangle("fill", indX - 3, indY - 3, 6, 6)
    end

    -- 3. Double-jump availability pip (small circle beside actor if air jump available)
    if mv.canDoubleJump and self.airJumpsLeft > 0 then
        love.graphics.setColor(0.65, 0.95, 1.0, 0.9)
        love.graphics.circle("fill", self.x, self.y - self.halfH - 9, 2.5)
    end

    -- 4. Simple primitive HP bar above actor (bosses show puff instead)
    local barW = self.size + 4
    local barH = 4
    local bx = self.x - barW * 0.5
    local by = self.y - self.halfH - 6
    if self.boss then
        self.boss:drawPips()
    else
        local ratio = self.hp / self.maxHp
        love.graphics.setColor(0.08, 0.09, 0.12, 0.85)
        love.graphics.rectangle("fill", bx, by, barW, barH)
        if self.team == "player" then
            love.graphics.setColor(0.22, 0.92, 0.65, 1.0)
        else
            love.graphics.setColor(0.95, 0.34, 0.30, 1.0)
        end
        love.graphics.rectangle("fill", bx, by, barW * ratio, barH)
    end

    -- 5. Enemy AI state indicator (colored dot or debug label)
    if self.team == "enemy" and self.ai then
        local st = self.ai.state
        if st == "CHASE" then
            love.graphics.setColor(1.0, 0.28, 0.28, 1.0)
        elseif st == "VANTAGE" then
            love.graphics.setColor(0.82, 0.44, 1.0, 1.0)
        elseif st == "EVADE" then
            love.graphics.setColor(1.0, 0.88, 0.25, 1.0)
        elseif st == "PATROL" then
            love.graphics.setColor(0.30, 0.95, 0.75, 1.0)
        elseif st == "RETURN" then
            love.graphics.setColor(1.0, 0.62, 0.22, 1.0)
        elseif st == "KEEP_AWAY" then
            love.graphics.setColor(1.0, 0.55, 0.85, 1.0)
        elseif st == "STEAL" then
            love.graphics.setColor(1.0, 0.80, 0.45, 1.0)
        elseif st == "INVESTIGATE" then
            love.graphics.setColor(1.0, 0.58, 0.86, 1.0)
        else
            love.graphics.setColor(0.7, 0.7, 0.7, 1.0)
        end
        love.graphics.circle("fill", self.x - barW * 0.5 - 5, by + 2, 3)

        if showDebugState then
            love.graphics.setColor(1, 1, 1, 0.92)
            love.graphics.print(self.captured and "CAUGHT" or st, self.x - 18, by - 14)
        end
    end
end

return Actor
