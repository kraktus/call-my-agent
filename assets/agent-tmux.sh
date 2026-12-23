#!/bin/bash

# Agent launch function
call_my_agent() {
    local session_name="agent_session"
    local harness="${CALL_MY_AGENT_HARNESS:-opencode}"
    local -a agent_command

    case "$harness" in
        opencode)
            agent_command=(opencode)
            ;;
        pi)
            agent_command=(pi)
            ;;
        *)
            echo "Unsupported harness: $harness" >&2
            return 1
            ;;
    esac

    # Keep passthrough OFF. Agent terminal-capability queries can otherwise
    # leak their replies (e.g. "2026;2$y", "1;2;4c") into a pane. OSC 52
    # clipboard does not need passthrough; set-clipboard handles it.
    tmux set-option -g allow-passthrough off

    # Enable tmux clipboard integration (OSC 52)
    tmux set-option -g set-clipboard on

    # Check if session already exists
    tmux has-session -t "$session_name" 2>/dev/null
    
    if [ $? != 0 ]; then
        # Create the panes before starting the agent. Its startup terminal
        # queries must not race with split-window, or their replies can land in
        # the shell pane instead of the agent pane. Remember the first pane by
        # ID: the mounted ~/.tmux.conf may set base-index/pane-base-index, so a
        # hardcoded "session:0.0" target would not exist.
        local agent_pane
        agent_pane=$(tmux new-session -d -P -F '#{pane_id}' -s "$session_name")
        
        # Split the window vertically (creating rows) for standard shell prompts
        tmux split-window -v -t "$session_name"

        # Give the top (agent) pane 66% of the height
        tmux set-window-option -t "$session_name" main-pane-height 66%
        tmux select-layout -t "$session_name" main-horizontal

        # Different prefix to avoid conflict with a host tmux
        tmux set-option -t "$session_name" prefix C-a
        
        # Change the tmux status bar color to blue as requested
        tmux set-option -t "$session_name" status-bg blue
        tmux set-option -t "$session_name" status-fg white
        
        # Return focus to the first pane (agent)
        tmux select-pane -t "$agent_pane"

        # Preserve each argument safely while passing the command through tmux's
        # shell-command interface. Start only after the pane layout is settled.
        printf -v agent_cmd '%q ' "${agent_command[@]}" "$@"
        tmux respawn-pane -k -t "$agent_pane" "${agent_cmd% }"
    fi
    
    # Attach to the session
    tmux attach-session -t "$session_name"
}

call_my_agent "$@"
