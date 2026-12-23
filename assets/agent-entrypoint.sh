#!/bin/bash

export PATH="/home/linuxbrew/.linuxbrew/bin:/home/linuxbrew/.linuxbrew/sbin:$PATH"

# ~/.config/opencode is bind-mounted from the host. On some setups (e.g. macOS
# with virtiofs and a root-owned/ACL-protected host dir) it is readable but not
# writable inside the container, which breaks opencode's runtime files
# (service.json). Fall back to a writable copy of the config so opencode can
# still read the host config while writing its own state.
config_dir="$HOME/.config/opencode"
if [ -d "$config_dir" ] && ! touch "$config_dir/.write-test" 2>/dev/null; then
  export XDG_CONFIG_HOME="$HOME/.local/opencode-config"
  mkdir -p "$XDG_CONFIG_HOME/opencode"
  cp -a "$config_dir/." "$XDG_CONFIG_HOME/opencode/" 2>/dev/null || true
else
  rm -f "$config_dir/.write-test" 2>/dev/null
fi

# ~/.pi is bind-mounted from the host as the Pi agent directory. Apply the same
# writable-copy fallback using PI_CODING_AGENT_DIR when needed.
pi_dir="$HOME/.pi"
pi_agent_dir="$pi_dir/agent"
pi_needs_copy=false
if [ -d "$pi_dir" ] && ! touch "$pi_dir/.write-test" 2>/dev/null; then
  pi_needs_copy=true
elif [ -d "$pi_agent_dir" ] && ! touch "$pi_agent_dir/.write-test" 2>/dev/null; then
  pi_needs_copy=true
fi
rm -f "$pi_dir/.write-test" "$pi_agent_dir/.write-test" 2>/dev/null
if [ "$pi_needs_copy" = true ]; then
  export PI_CODING_AGENT_DIR="$HOME/.local/pi-agent"
  mkdir -p "$PI_CODING_AGENT_DIR"
  if [ -d "$pi_agent_dir" ]; then
    cp -a "$pi_agent_dir/." "$PI_CODING_AGENT_DIR/" 2>/dev/null || true
  fi
fi

if [ $# -eq 0 ]; then
  exec /home/linuxbrew/.linuxbrew/bin/zsh -i
else
  exec /home/linuxbrew/.linuxbrew/bin/zsh -c "$*"
fi
