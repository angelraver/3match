-- Grid Manager for puzzle game
local M = {}

-- Constants
M.CELL_SIZE = 75
M.DISPLAY_WIDTH = 640
M.DISPLAY_HEIGHT = 900

-- Current grid configuration (set dynamically)
M.grid_cols = 8
M.grid_rows = 8
M.grid_width = 0
M.grid_height = 0
M.grid_offset_x = 0
M.grid_offset_y = 0

-- Ball factories
M.BALL_FACTORIES = {
    "#ball_1_factory",
    "#ball_2_factory",
    "#ball_3_factory",
    "#ball_4_factory",
    "#ball_5_factory",
    "#ball_6_factory",
    "#ball_7_factory",
    "#ball_8_factory",
    "#ball_9_factory",
    "#ball_10_factory"
}

-- Direction offsets for 8-directional movement
M.DIRECTIONS = {
    left = {x = -1, y = 0},
    right = {x = 1, y = 0},
    up = {x = 0, y = 1},
    down = {x = 0, y = -1},
    left_up = {x = -1, y = 1},
    left_down = {x = -1, y = -1},
    right_up = {x = 1, y = 1},
    right_down = {x = 1, y = -1}
}

-- Set grid size and recalculate dimensions
function M.set_grid_size(cols, rows)
    M.grid_cols = cols
    M.grid_rows = rows
    M.grid_width = cols * M.CELL_SIZE
    M.grid_height = rows * M.CELL_SIZE
    M.grid_offset_x = (M.DISPLAY_WIDTH - M.grid_width) / 2
    M.grid_offset_y = (M.DISPLAY_HEIGHT - M.grid_height) / 2
end

-- Initialize grid with specified dimensions and ball types
function M.init_grid(self, cols, rows, ball_types)
    -- Set grid dimensions
    M.set_grid_size(cols, rows)
    
    self.grid = {}
    self.selected_ball = nil
    self.touch_start = nil
    self.available_balls = ball_types or { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10 }
    
    -- Create grid data structure
    for y = 1, M.grid_rows do
        self.grid[y] = {}
        for x = 1, M.grid_cols do
            self.grid[y][x] = {
                id = nil,
                ball_type = nil,
                x = x,
                y = y
            }
        end
    end
    
    -- Spawn balls
    M.spawn_balls(self)
end

-- Spawn random balls in the grid using available ball types
function M.spawn_balls(self)
    for y = 1, M.grid_rows do
        for x = 1, M.grid_cols do
            -- Pick a random ball type from available balls
            local random_index = math.random(1, #self.available_balls)
            local ball_type = self.available_balls[random_index]
            local factory_url = M.BALL_FACTORIES[ball_type]
            
            local pos = M.grid_to_world(x, y)
            local ball_id = factory.create(factory_url, pos)
            
            self.grid[y][x].id = ball_id
            self.grid[y][x].ball_type = ball_type
        end
    end
end

-- Convert grid coordinates to world coordinates
function M.grid_to_world(x, y)
    local world_x = M.grid_offset_x + (x - 0.5) * M.CELL_SIZE
    local world_y = M.grid_offset_y + (y - 0.5) * M.CELL_SIZE
    return vmath.vector3(world_x, world_y, 0)
end

-- Convert world coordinates to grid coordinates
function M.world_to_grid(world_x, world_y)
    local grid_x = math.floor((world_x - M.grid_offset_x) / M.CELL_SIZE) + 1
    local grid_y = math.floor((world_y - M.grid_offset_y) / M.CELL_SIZE) + 1
    
    if grid_x < 1 or grid_x > M.grid_cols or grid_y < 1 or grid_y > M.grid_rows then
        return nil, nil
    end
    
    return grid_x, grid_y
end

-- Get direction from drag delta
function M.get_drag_direction(dx, dy)
    local threshold = 10 -- minimum drag distance
    local distance = math.sqrt(dx * dx + dy * dy)
    
    if distance < threshold then
        return nil
    end
    
    -- Calculate angle in degrees
    local angle = math.deg(math.atan2(dy, dx))
    
    -- Normalize angle to 0-360
    if angle < 0 then
        angle = angle + 360
    end
    
    -- Determine direction based on angle (8 directions)
    if angle >= 337.5 or angle < 22.5 then
        return "right"
    elseif angle >= 22.5 and angle < 67.5 then
        return "right_up"
    elseif angle >= 67.5 and angle < 112.5 then
        return "up"
    elseif angle >= 112.5 and angle < 157.5 then
        return "left_up"
    elseif angle >= 157.5 and angle < 202.5 then
        return "left"
    elseif angle >= 202.5 and angle < 247.5 then
        return "left_down"
    elseif angle >= 247.5 and angle < 292.5 then
        return "down"
    elseif angle >= 292.5 and angle < 337.5 then
        return "right_down"
    end
    
    return nil
end

-- Check if a grid position is valid
function M.is_valid_position(x, y)
    return x >= 1 and x <= M.grid_cols and y >= 1 and y <= M.grid_rows
end

-- Swap two balls in the grid
function M.swap_balls(self, x1, y1, x2, y2)
    if not M.is_valid_position(x1, y1) or not M.is_valid_position(x2, y2) then
        return false
    end
    
    local ball1 = self.grid[y1][x1]
    local ball2 = self.grid[y2][x2]
    
    -- Swap grid data
    self.grid[y1][x1] = ball2
    self.grid[y2][x2] = ball1
    
    -- Update grid coordinates
    ball1.x = x2
    ball1.y = y2
    ball2.x = x1
    ball2.y = y1
    
    -- Animate balls to new positions
    local pos1 = M.grid_to_world(x2, y2)
    local pos2 = M.grid_to_world(x1, y1)
    
    go.animate(ball1.id, "position", go.PLAYBACK_ONCE_FORWARD, pos1, go.EASING_OUTCUBIC, 0.2)
    go.animate(ball2.id, "position", go.PLAYBACK_ONCE_FORWARD, pos2, go.EASING_OUTCUBIC, 0.2)
    
    return true
end

-- Handle touch/click input
function M.handle_input(self, action_id, action)
    if action_id == hash("touch") then
        if action.pressed then
            -- Start touch/click
            local grid_x, grid_y = M.world_to_grid(action.x, action.y)
            if grid_x and grid_y then
                self.selected_ball = {x = grid_x, y = grid_y}
                self.touch_start = {x = action.x, y = action.y}
            end
        elseif action.released and self.selected_ball and self.touch_start then
            -- End touch/click - calculate drag direction
            local dx = action.x - self.touch_start.x
            local dy = action.y - self.touch_start.y
            
            local direction = M.get_drag_direction(dx, dy)
            
            if direction then
                local offset = M.DIRECTIONS[direction]
                local target_x = self.selected_ball.x + offset.x
                local target_y = self.selected_ball.y + offset.y
                
                -- Attempt to swap
                M.swap_balls(self, self.selected_ball.x, self.selected_ball.y, target_x, target_y)
            end
            
            -- Reset selection
            self.selected_ball = nil
            self.touch_start = nil
        end
    end
end

-- Draw grid lines for development
function M.draw_grid()
    -- Draw vertical lines
    for x = 0, M.grid_cols do
        local world_x = M.grid_offset_x + x * M.CELL_SIZE
        local start_pos = vmath.vector3(world_x, M.grid_offset_y, 0)
        local end_pos = vmath.vector3(world_x, M.grid_offset_y + M.grid_height, 0)
        msg.post("@render:", "draw_line", {start_point = start_pos, end_point = end_pos, color = vmath.vector4(1, 1, 1, 0.3)})
    end
    
    -- Draw horizontal lines
    for y = 0, M.grid_rows do
        local world_y = M.grid_offset_y + y * M.CELL_SIZE
        local start_pos = vmath.vector3(M.grid_offset_x, world_y, 0)
        local end_pos = vmath.vector3(M.grid_offset_x + M.grid_width, world_y, 0)
        msg.post("@render:", "draw_line", {start_point = start_pos, end_point = end_pos, color = vmath.vector4(1, 1, 1, 0.3)})
    end
end

return M
