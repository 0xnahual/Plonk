local History = {}

local MAX_STEPS = 50

function History.new()
    return {
        stack = {},
        index = 0,
    }
end

function History.push(hist, command)
    for i = #hist.stack, hist.index + 1, -1 do
        hist.stack[i] = nil
    end
    hist.index = hist.index + 1
    hist.stack[hist.index] = command
    if hist.index > MAX_STEPS then
        table.remove(hist.stack, 1)
        hist.index = hist.index - 1
    end
end

function History.undo(hist)
    if hist.index <= 0 then return false end
    local cmd = hist.stack[hist.index]
    if cmd and cmd.undo then cmd.undo() end
    hist.index = hist.index - 1
    return true, cmd and cmd.name
end

function History.redo(hist)
    if hist.index >= #hist.stack then return false end
    hist.index = hist.index + 1
    local cmd = hist.stack[hist.index]
    if cmd and cmd.redo then cmd.redo() end
    return true, cmd and cmd.name
end

function History.clear(hist)
    hist.stack = {}
    hist.index = 0
end

function History.canUndo(hist) return hist.index > 0 end
function History.canRedo(hist) return hist.index < #hist.stack end

return History
