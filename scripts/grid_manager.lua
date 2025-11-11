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

-- Check if placing a ball at position would create a match
function M.would_create_match(self, x, y, ball_type)
    -- Temporarily set the ball type
    local original_type = self.grid[y][x].ball_type
    self.grid[y][x].ball_type = ball_type
    
    local creates_match = false
    
    -- Check horizontal
    local h_count = 1
    -- Check left
    local check_x = x - 1
    while check_x >= 1 and self.grid[y][check_x].ball_type == ball_type do
        h_count = h_count + 1
        check_x = check_x - 1
    end
    -- Check right
    check_x = x + 1
    while check_x <= M.grid_cols and self.grid[y][check_x].ball_type == ball_type do
        h_count = h_count + 1
        check_x = check_x + 1
    end
    if h_count >= 3 then
        creates_match = true
    end
    
    -- Check vertical
    if not creates_match then
        local v_count = 1
        -- Check up
        local check_y = y - 1
        while check_y >= 1 and self.grid[check_y][x].ball_type == ball_type do
            v_count = v_count + 1
            check_y = check_y - 1
        end
        -- Check down
        check_y = y + 1
        while check_y <= M.grid_rows and self.grid[check_y][x].ball_type == ball_type do
            v_count = v_count + 1
            check_y = check_y + 1
        end
        if v_count >= 3 then
            creates_match = true
        end
    end
    
    -- Check diagonal (top-left to bottom-right)
    if not creates_match then
        local d1_count = 1
        -- Check up-left
        check_x, check_y = x - 1, y - 1
        while check_x >= 1 and check_y >= 1 and self.grid[check_y][check_x].ball_type == ball_type do
            d1_count = d1_count + 1
            check_x = check_x - 1
            check_y = check_y - 1
        end
        -- Check down-right
        check_x, check_y = x + 1, y + 1
        while check_x <= M.grid_cols and check_y <= M.grid_rows and self.grid[check_y][check_x].ball_type == ball_type do
            d1_count = d1_count + 1
            check_x = check_x + 1
            check_y = check_y + 1
        end
        if d1_count >= 3 then
            creates_match = true
        end
    end
    
    -- Check diagonal (top-right to bottom-left)
    if not creates_match then
        local d2_count = 1
        -- Check up-right
        check_x, check_y = x + 1, y - 1
        while check_x <= M.grid_cols and check_y >= 1 and self.grid[check_y][check_x].ball_type == ball_type do
            d2_count = d2_count + 1
            check_x = check_x + 1
            check_y = check_y - 1
        end
        -- Check down-left
        check_x, check_y = x - 1, y + 1
        while check_x >= 1 and check_y <= M.grid_rows and self.grid[check_y][check_x].ball_type == ball_type do
            d2_count = d2_count + 1
            check_x = check_x - 1
            check_y = check_y + 1
        end
        if d2_count >= 3 then
            creates_match = true
        end
    end
    
    -- Restore original type
    self.grid[y][x].ball_type = original_type
    
    return creates_match
end

-- Spawn random balls in the grid using available ball types, preventing initial matches
function M.spawn_balls(self)
    for y = 1, M.grid_rows do
        for x = 1, M.grid_cols do
            local ball_type = nil
            local attempts = 0
            local max_attempts = 50
            
            -- Try to find a ball type that doesn't create a match
            repeat
                local random_index = math.random(1, #self.available_balls)
                ball_type = self.available_balls[random_index]
                attempts = attempts + 1
            until not M.would_create_match(self, x, y, ball_type) or attempts >= max_attempts
            
            -- If we couldn't find a non-matching ball after many attempts, just use it anyway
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

-- Check for matches in a line (horizontal, vertical, or diagonal)
function M.check_line_matches(self, positions)
    local matches = {}
    local i = 1
    
    while i <= #positions do
        local start_pos = positions[i]
        local ball_type = self.grid[start_pos.y][start_pos.x].ball_type
        local count = 1
        local match_positions = { start_pos }
        
        -- Count consecutive matches
        local j = i + 1
        while j <= #positions do
            local pos = positions[j]
            if self.grid[pos.y][pos.x].ball_type == ball_type then
                count = count + 1
                table.insert(match_positions, pos)
                j = j + 1
            else
                break
            end
        end
        
        -- If 3 or more matches, add to results
        if count >= 3 then
            for _, pos in ipairs(match_positions) do
                matches[pos.y .. "_" .. pos.x] = pos
            end
        end
        
        i = j > i + 1 and j or i + 1
    end
    
    return matches
end

-- Find all matches on the board
function M.find_matches(self)
    local all_matches = {}
    
    -- Check horizontal matches
    for y = 1, M.grid_rows do
        local positions = {}
        for x = 1, M.grid_cols do
            table.insert(positions, {x = x, y = y})
        end
        local matches = M.check_line_matches(self, positions)
        for key, pos in pairs(matches) do
            all_matches[key] = pos
        end
    end
    
    -- Check vertical matches
    for x = 1, M.grid_cols do
        local positions = {}
        for y = 1, M.grid_rows do
            table.insert(positions, {x = x, y = y})
        end
        local matches = M.check_line_matches(self, positions)
        for key, pos in pairs(matches) do
            all_matches[key] = pos
        end
    end
    
    -- Check diagonal matches (top-left to bottom-right)
    for start_y = 1, M.grid_rows do
        local positions = {}
        local x, y = 1, start_y
        while x <= M.grid_cols and y <= M.grid_rows do
            table.insert(positions, {x = x, y = y})
            x = x + 1
            y = y + 1
        end
        if #positions >= 3 then
            local matches = M.check_line_matches(self, positions)
            for key, pos in pairs(matches) do
                all_matches[key] = pos
            end
        end
    end
    
    for start_x = 2, M.grid_cols do
        local positions = {}
        local x, y = start_x, 1
        while x <= M.grid_cols and y <= M.grid_rows do
            table.insert(positions, {x = x, y = y})
            x = x + 1
            y = y + 1
        end
        if #positions >= 3 then
            local matches = M.check_line_matches(self, positions)
            for key, pos in pairs(matches) do
                all_matches[key] = pos
            end
        end
    end
    
    -- Check diagonal matches (top-right to bottom-left)
    for start_y = 1, M.grid_rows do
        local positions = {}
        local x, y = M.grid_cols, start_y
        while x >= 1 and y <= M.grid_rows do
            table.insert(positions, {x = x, y = y})
            x = x - 1
            y = y + 1
        end
        if #positions >= 3 then
            local matches = M.check_line_matches(self, positions)
            for key, pos in pairs(matches) do
                all_matches[key] = pos
            end
        end
    end
    
    for start_x = M.grid_cols - 1, 1, -1 do
        local positions = {}
        local x, y = start_x, 1
        while x >= 1 and y <= M.grid_rows do
            table.insert(positions, {x = x, y = y})
            x = x - 1
            y = y + 1
        end
        if #positions >= 3 then
            local matches = M.check_line_matches(self, positions)
            for key, pos in pairs(matches) do
                all_matches[key] = pos
            end
        end
    end
    
    return all_matches
end

-- Remove matched balls with shrinking animation
function M.remove_matches(self, matches)
    for key, pos in pairs(matches) do
        local ball = self.grid[pos.y][pos.x]
        if ball.id then
            -- Animate scale to 0 (shrink to center)
            go.animate(ball.id, "scale", go.PLAYBACK_ONCE_FORWARD, vmath.vector3(0, 0, 0), go.EASING_INCUBIC, 0.4, 0, function()
                -- Delete after animation completes
                go.delete(ball.id)
            end)
            
            -- Mark as removed immediately in grid
            ball.id = nil
            ball.ball_type = nil
        end
    end
end

-- Apply gravity from center of grid
function M.apply_gravity(self)
    local center_y = (M.grid_rows + 1) / 2
    
    -- Process each column
    for x = 1, M.grid_cols do
        -- Find empty spaces and balls in this column
        local empty_spaces = {}
        local balls = {}
        
        for y = 1, M.grid_rows do
            if not self.grid[y][x].id then
                table.insert(empty_spaces, y)
            else
                table.insert(balls, y)
            end
        end
        
        -- If there are empty spaces, apply gravity
        if #empty_spaces > 0 then
            -- Separate balls above and below center
            local balls_above_center = {}
            local balls_below_center = {}
            
            for _, y in ipairs(balls) do
                if y < center_y then
                    table.insert(balls_above_center, y)
                else
                    table.insert(balls_below_center, y)
                end
            end
            
            -- Move balls above center downward to fill gaps above center
            for i = #balls_above_center, 1, -1 do
                local ball_y = balls_above_center[i]
                -- Find the nearest empty space below this ball but above/at center
                local target_y = nil
                for _, empty_y in ipairs(empty_spaces) do
                    if empty_y > ball_y and empty_y <= center_y then
                        if not target_y or empty_y < target_y then
                            target_y = empty_y
                        end
                    end
                end
                
                if target_y then
                    -- Move ball down
                    M.move_ball(self, x, ball_y, x, target_y)
                    -- Remove this empty space from list
                    for j, empty_y in ipairs(empty_spaces) do
                        if empty_y == target_y then
                            table.remove(empty_spaces, j)
                            table.insert(empty_spaces, ball_y)
                            break
                        end
                    end
                end
            end
            
            -- Move balls below center upward to fill gaps below center
            for i = 1, #balls_below_center do
                local ball_y = balls_below_center[i]
                -- Find the nearest empty space above this ball but below/at center
                local target_y = nil
                for _, empty_y in ipairs(empty_spaces) do
                    if empty_y < ball_y and empty_y >= center_y then
                        if not target_y or empty_y > target_y then
                            target_y = empty_y
                        end
                    end
                end
                
                if target_y then
                    -- Move ball up
                    M.move_ball(self, x, ball_y, x, target_y)
                    -- Remove this empty space from list
                    for j, empty_y in ipairs(empty_spaces) do
                        if empty_y == target_y then
                            table.remove(empty_spaces, j)
                            table.insert(empty_spaces, ball_y)
                            break
                        end
                    end
                end
            end
        end
    end
end

-- Move a ball from one position to another
function M.move_ball(self, from_x, from_y, to_x, to_y)
    local ball = self.grid[from_y][from_x]
    
    -- Update grid
    self.grid[to_y][to_x] = ball
    self.grid[from_y][from_x] = {
        id = nil,
        ball_type = nil,
        x = from_x,
        y = from_y
    }
    
    -- Update ball coordinates
    ball.x = to_x
    ball.y = to_y
    
    -- Animate to new position
    local pos = M.grid_to_world(to_x, to_y)
    go.animate(ball.id, "position", go.PLAYBACK_ONCE_FORWARD, pos, go.EASING_OUTCUBIC, 0.3)
end

-- Fill empty border spaces with new balls spawning from outside the grid
function M.fill_empty_spaces(self)
    local center_y = (M.grid_rows + 1) / 2
    
    for x = 1, M.grid_cols do
        -- Find empty spaces at borders
        for y = 1, M.grid_rows do
            if not self.grid[y][x].id then
                -- Spawn new ball
                local random_index = math.random(1, #self.available_balls)
                local ball_type = self.available_balls[random_index]
                local factory_url = M.BALL_FACTORIES[ball_type]
                
                -- Determine spawn position outside the grid
                local spawn_y
                if y < center_y then
                    -- Above center: spawn above the grid
                    spawn_y = 0
                else
                    -- Below center: spawn below the grid
                    spawn_y = M.grid_rows + 1
                end
                
                local spawn_pos = M.grid_to_world(x, spawn_y)
                local ball_id = factory.create(factory_url, spawn_pos)
                
                self.grid[y][x].id = ball_id
                self.grid[y][x].ball_type = ball_type
                
                -- Animate to final position using gravity effect
                local final_pos = M.grid_to_world(x, y)
                go.animate(ball_id, "position", go.PLAYBACK_ONCE_FORWARD, final_pos, go.EASING_OUTCUBIC, 0.3)
            end
        end
    end
end

-- Check for cascading matches (chain reactions)
function M.check_cascading_matches(self)
    local matches = M.find_matches(self)
    if next(matches) then
        M.remove_matches(self, matches)
        
        -- Apply gravity after balls finish shrinking animation (0.4s)
        timer.delay(0.4, false, function()
            M.apply_gravity(self)
            
            -- Fill and check again
            timer.delay(0.35, false, function()
                M.fill_empty_spaces(self)
                
                -- Recursively check for more matches
                timer.delay(0.1, false, function()
                    M.check_cascading_matches(self)
                end)
            end)
        end)
    end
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
    
    -- Check for matches after swap animation completes
    timer.delay(0.25, false, function()
        local matches = M.find_matches(self)
        if next(matches) then
            M.remove_matches(self, matches)
            
            -- Apply gravity after balls finish shrinking animation (0.4s)
            timer.delay(0.4, false, function()
                M.apply_gravity(self)
                
                -- Fill empty spaces and check for cascading matches
                timer.delay(0.35, false, function()
                    M.fill_empty_spaces(self)
                    
                    -- Check for new matches after refill
                    timer.delay(0.1, false, function()
                        M.check_cascading_matches(self)
                    end)
                end)
            end)
        end
    end)
    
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
