local Collision = require("src.collision")

local Combat = {}
Combat.__index = Combat

function Combat.new()
    local self = setmetatable({}, Combat)
    self.projectiles = {}
    self.meleeSwings = {}
    return self
end

function Combat:clear()
    self.projectiles = {}
    self.meleeSwings = {}
end

function Combat:spawnProjectile(owner, aimX, aimY)
    local atk = owner.attack
    local dx = aimX - owner.x
    local dy = aimY - owner.y
    local len = math.sqrt(dx * dx + dy * dy)
    if len < 0.001 then
        dx = owner.facing
        dy = 0
        len = 1
    end
    local nx, ny = dx / len, dy / len
    local spawnDist = owner.halfW + 6

    self.projectiles[#self.projectiles + 1] = {
        owner = owner,
        team = owner.team,
        x = owner.x + nx * spawnDist,
        y = owner.y + ny * spawnDist,
        vx = nx * atk.projectileSpeed,
        vy = ny * atk.projectileSpeed,
        radius = atk.projectileRadius,
        damage = atk.damage,
        knockback = atk.knockback,
        life = atk.projectileLife,
        color = (owner.team == "player") and { 0.35, 0.95, 1.0 } or { 1.0, 0.45, 0.25 },
        alive = true,
    }
end

function Combat:spawnMeleeSwing(owner, aimX, aimY)
    local atk = owner.attack
    local dx = aimX - owner.x
    local dy = aimY - owner.y
    local len = math.sqrt(dx * dx + dy * dy)
    if len < 0.001 then
        dx = owner.facing
        dy = 0
        len = 1
    end
    local nx, ny = dx / len, dy / len
    local offset = owner.halfW + atk.range * 0.45

    self.meleeSwings[#self.meleeSwings + 1] = {
        owner = owner,
        team = owner.team,
        nx = nx,
        ny = ny,
        offset = offset,
        x = owner.x + nx * offset,
        y = owner.y + ny * offset,
        halfW = atk.boxW * 0.5,
        halfH = atk.boxH * 0.5,
        damage = atk.damage,
        knockback = atk.knockback,
        timer = atk.activeDuration,
        hitActors = {},
        color = (owner.team == "player") and { 0.45, 0.95, 1.0 } or { 1.0, 0.32, 0.35 },
        alive = true,
    }
end

Combat.GUARD_DAMAGE_MUL = 0.10
Combat.GUARD_KNOCKBACK_MUL = 0.12

function Combat.applyDamage(target, damage, dirX, dirY, knockback)
    local dmg = damage or 0
    local kb = knockback or 0
    if target.guard then
        dmg = dmg * Combat.GUARD_DAMAGE_MUL
        kb = kb * Combat.GUARD_KNOCKBACK_MUL
    end
    target.hp = math.max(0, target.hp - dmg)
    target.hitFlashTimer = 0.12
    target.vx = target.vx + dirX * kb
    target.vy = target.vy + dirY * kb * 0.65 - 75
    if target.hp <= 0 then
        target.alive = false
    elseif target.ai and target.ai.provoke then
        target.ai:provoke()
    end
    if target.onDamaged then
        target.onDamaged(target, damage, dirX, dirY, knockback)
    end
end

local applyDamage = Combat.applyDamage

function Combat:update(dt, tilemap, actors)
    -- Update projectiles
    for i = #self.projectiles, 1, -1 do
        local p = self.projectiles[i]
        if p.alive then
            p.life = p.life - dt
            if p.life <= 0 then
                p.alive = false
            else
                local nextX = p.x + p.vx * dt
                local nextY = p.y + p.vy * dt

                -- Check tilemap ray hit so fast shots don't tunnel
                local hitWall = Collision.raycastTiles(tilemap, p.x, p.y, nextX, nextY)
                if hitWall then
                    p.alive = false
                else
                    p.x = nextX
                    p.y = nextY
                    -- Also check projectile radius overlap with solid tiles
                    if Collision.overlapsSolid(tilemap, p.x, p.y, p.radius, p.radius) then
                        p.alive = false
                    end
                end

                if p.alive then
                    for _, actor in ipairs(actors) do
                        if actor.alive and not actor.burrowed and actor.team ~= p.team then
                            if Collision.aabbOverlap(p.x, p.y, p.radius, p.radius, actor.x, actor.y, actor.halfW, actor.halfH) then
                                local speed = math.sqrt(p.vx * p.vx + p.vy * p.vy)
                                local dx = (speed > 0) and (p.vx / speed) or 1
                                local dy = (speed > 0) and (p.vy / speed) or 0
                                applyDamage(actor, p.damage, dx, dy, p.knockback)
                                p.alive = false
                                break
                            end
                        end
                    end
                end
            end
        end

        if not p.alive then
            table.remove(self.projectiles, i)
        end
    end

    -- Update active melee hitboxes
    for i = #self.meleeSwings, 1, -1 do
        local s = self.meleeSwings[i]
        if not s.owner.alive then
            s.alive = false
        else
            s.timer = s.timer - dt
            if s.timer <= 0 then
                s.alive = false
            else
                -- Follow owner position while active
                s.x = s.owner.x + s.nx * s.offset
                s.y = s.owner.y + s.ny * s.offset

                for _, actor in ipairs(actors) do
                    if actor.alive and not actor.burrowed and actor.team ~= s.team and not s.hitActors[actor.id] then
                        if Collision.aabbOverlap(s.x, s.y, s.halfW, s.halfH, actor.x, actor.y, actor.halfW, actor.halfH) then
                            -- Ensure melee cannot strike through thick solid walls
                            if Collision.hasLineOfSight(tilemap, s.owner.x, s.owner.y, actor.x, actor.y) then
                                s.hitActors[actor.id] = true
                                applyDamage(actor, s.damage, s.nx, s.ny, s.knockback)
                            end
                        end
                    end
                end
            end
        end

        if not s.alive then
            table.remove(self.meleeSwings, i)
        end
    end
end

function Combat:draw()
    -- Draw melee swings as simple crisp squares
    for _, s in ipairs(self.meleeSwings) do
        local c = s.color
        love.graphics.setColor(c[1], c[2], c[3], 0.35)
        love.graphics.rectangle("fill", s.x - s.halfW, s.y - s.halfH, s.halfW * 2, s.halfH * 2)
        love.graphics.setColor(c[1], c[2], c[3], 0.95)
        love.graphics.rectangle("line", s.x - s.halfW, s.y - s.halfH, s.halfW * 2, s.halfH * 2)
    end

    -- Draw projectiles as simple crisp circles
    for _, p in ipairs(self.projectiles) do
        local c = p.color
        love.graphics.setColor(c[1], c[2], c[3], 1.0)
        love.graphics.circle("fill", p.x, p.y, p.radius)
        love.graphics.setColor(1, 1, 1, 0.85)
        love.graphics.circle("line", p.x, p.y, p.radius)
    end
end

return Combat
