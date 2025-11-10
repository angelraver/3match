-- Level Configuration
-- Define grid sizes and available balls for each level (min 4x4, max 8x8)
-- b = array of ball types (1-10) available for this level
local M = {}

-- World 1 levels
M.world_1 = {
    { x = 4, y = 4, b = { 1, 2, 3, 4 } },           -- Level 1
    { x = 4, y = 5, b = { 1, 2, 3, 4 } },           -- Level 2
    { x = 5, y = 4, b = { 1, 2, 3, 4, 5 } },        -- Level 3
    { x = 5, y = 5, b = { 1, 2, 3, 4, 5 } },        -- Level 4
    { x = 5, y = 6, b = { 1, 2, 3, 4, 5, 6 } },     -- Level 5
    { x = 6, y = 5, b = { 1, 2, 3, 4, 5, 6 } },     -- Level 6
    { x = 6, y = 6, b = { 1, 2, 3, 4, 5, 6 } },     -- Level 7
    { x = 6, y = 7, b = { 1, 2, 3, 4, 5, 6, 7 } },  -- Level 8
    { x = 7, y = 6, b = { 1, 2, 3, 4, 5, 6, 7 } },  -- Level 9
    { x = 7, y = 7, b = { 1, 2, 3, 4, 5, 6, 7, 8 } }, -- Level 10
    { x = 7, y = 8, b = { 1, 2, 3, 4, 5, 6, 7, 8 } }, -- Level 11
    { x = 8, y = 7, b = { 1, 2, 3, 4, 5, 6, 7, 8, 9 } }, -- Level 12
    { x = 8, y = 8, b = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10 } }, -- Level 13
}

-- World 2 levels (all 8x8 with all 10 balls for advanced difficulty)
M.world_2 = {
    { x = 8, y = 8, b = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10 } },   -- Level 1
    { x = 8, y = 8, b = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10 } },   -- Level 2
    { x = 8, y = 8, b = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10 } },   -- Level 3
    { x = 8, y = 8, b = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10 } },   -- Level 4
    { x = 8, y = 8, b = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10 } },   -- Level 5
}

-- Get grid size for a specific world and level
function M.get_grid_size(world, level)
    local world_key = "world_" .. world
    local world_levels = M[world_key]
    
    if not world_levels then
        -- Default to 4x4 if world not found
        return { x = 4, y = 4 }
    end
    
    if level < 1 or level > #world_levels then
        -- Default to 4x4 if level not found
        return { x = 4, y = 4 }
    end
    
    return world_levels[level]
end

-- Get total number of levels in a world
function M.get_world_level_count(world)
    local world_key = "world_" .. world
    local world_levels = M[world_key]
    
    if not world_levels then
        return 0
    end
    
    return #world_levels
end

return M
