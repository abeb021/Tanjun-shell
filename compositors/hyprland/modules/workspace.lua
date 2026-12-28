---@module 'hl'

-- Three persistent desks stay alive when empty; desks 4..0 are created on
-- demand by the Super+1..0 binds.
for _, ws in ipairs({ "1", "2", "3" }) do
    hl.workspace_rule({
        workspace = ws,
        persistent = true,
    })
end
