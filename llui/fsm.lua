local M = {}

-- Create a new FSM instance from a configuration
function M.create(config)
    return {
        config = config,
        state = config.initial,
        data = {}
    }
end

-- Step the FSM instance with a signal and context
function M.step(instance, signal, context)
    local state_config = instance.config.states[instance.state]
    if not state_config or not state_config.on then return end

    local transition = state_config.on[signal]
    if not transition then return end

    -- Transition can be a string (target state) or a table {to, do_}
    local to_state = type(transition) == "string" and transition or transition.to
    local action_name = type(transition) == "table" and transition.do_

    -- Execute Action
    if action_name and instance.config.actions and instance.config.actions[action_name] then
        instance.config.actions[action_name](instance, context)
    end

    -- Update State
    if to_state and to_state ~= instance.state then
        instance.state = to_state
    end
end

return M
