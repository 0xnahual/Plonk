local Selection = {}

local Viewport = require("editor.viewport")

function Selection.hitTest(state, sx, sy)
    if not state.scene or not state.scene.entities then return nil end
    local wx, wy = Viewport.screenToWorld(state, sx, sy)

    for i = #state.scene.entities, 1, -1 do
        local ent = state.scene.entities[i]
        local ew, eh = ent.w or 32, ent.h or 32
        if wx >= ent.x and wx <= ent.x + ew and wy >= ent.y and wy <= ent.y + eh then
            return i
        end
    end
    return nil
end

function Selection.hitTestTrigger(state, sx, sy)
    if not state.scene or not state.scene.triggers then return nil end
    local wx, wy = Viewport.screenToWorld(state, sx, sy)

    for i = #state.scene.triggers, 1, -1 do
        local trig = state.scene.triggers[i]
        if wx >= trig.x and wx <= trig.x + trig.w and wy >= trig.y and wy <= trig.y + trig.h then
            return i
        end
    end
    return nil
end

function Selection.isSelected(state, index)
    for _, sel in ipairs(state.selection) do
        if sel == index then return true end
    end
    return false
end

function Selection.select(state, index)
    state.selection = { index }
    state.selection_type = "entity"
end

function Selection.selectTrigger(state, index)
    state.selection = { index }
    state.selection_type = "trigger"
end

function Selection.isTriggerSelected(state, index)
    if state.selection_type ~= "trigger" then return false end
    for _, sel in ipairs(state.selection) do
        if sel == index then return true end
    end
    return false
end

function Selection.addToSelection(state, index)
    if not Selection.isSelected(state, index) then
        state.selection[#state.selection + 1] = index
    end
end

function Selection.toggleSelection(state, index)
    for i, sel in ipairs(state.selection) do
        if sel == index then
            table.remove(state.selection, i)
            return
        end
    end
    state.selection[#state.selection + 1] = index
end

function Selection.clearSelection(state)
    state.selection = {}
    state.selection_type = nil
end

function Selection.boxSelect(state, x1, y1, x2, y2)
    if not state.scene or not state.scene.entities then return end
    local wx1, wy1 = Viewport.screenToWorld(state, math.min(x1, x2), math.min(y1, y2))
    local wx2, wy2 = Viewport.screenToWorld(state, math.max(x1, x2), math.max(y1, y2))

    state.selection = {}
    state.selection_type = "entity"
    for i, ent in ipairs(state.scene.entities) do
        local ew, eh = ent.w or 32, ent.h or 32
        if ent.x + ew > wx1 and ent.x < wx2 and ent.y + eh > wy1 and ent.y < wy2 then
            state.selection[#state.selection + 1] = i
        end
    end
end

function Selection.getSelectedEntities(state)
    local result = {}
    if not state.scene or not state.scene.entities then return result end
    for _, idx in ipairs(state.selection) do
        if state.scene.entities[idx] then
            result[#result + 1] = { index = idx, entity = state.scene.entities[idx] }
        end
    end
    return result
end

function Selection.snapToGrid(val, grid_size)
    return math.floor(val / grid_size + 0.5) * grid_size
end

return Selection
