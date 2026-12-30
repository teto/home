# Manual fish configuration
# maybe move it to conf.d
# This file is sourced by the Nix-generated fish config
# Add your custom fish configuration here that you want to manage outside of Nix

# Show today's date using the Japanese locale when starting an interactive shell.
function fish_greeting
    bash -c 'function fish_greeting_date() { local LC_TIME=ja_JP.utf8; date +%x; }; fish_greeting_date'
end

# Save all commands to history, including failed ones 
set -g fish_history_merge_behavior save 
set -U fish_history_preserve_failed_commands yes

# see https://github.com/franciscolourenco/done
# Universal scope set in non-interactive session
set -U __done_min_cmd_duration 2000  # default: 5000 ms
# default: all git commands, except push and pull. accepts a regex.
# set -U __done_exclude '^git (?!pull|fetch)'  

# TODO tide ignores those ?
source "$XDG_CONFIG_HOME"/bash/aliases.sh


# So it appears over SSH because $SSH_TTY is set
set -g tide_context_always_display true

# Your config also has some overlap you may want to clean up:
# - manual.fish:56-57 adds context (and jobs) to both the left and right prompts as globals. These override the universals set in tide.fish, so once the item is displayed it would show up twice. Remove it from one side.
# - tide.fish sets the prompt items with set -U on every shell start. Using set -g there, or setting them once by hand, would avoid this.
# Enable vim mode
# fish_vi_key_bindings
function fish_user_key_bindings
    # Execute this once per mode that emacs bindings should be used in
    fish_default_key_bindings -M insert

    # Then execute the vi-bindings so they take precedence when there's a conflict.
    # Without --no-erase fish_vi_key_bindings will default to
    # resetting all bindings.
    # The argument specifies the initial mode (insert, "default" or visual).
    fish_vi_key_bindings --no-erase insert
end

# Emulates vim's cursor shape behavior
# Set the normal and visual mode cursors to a block
set fish_cursor_default block
# Set the insert mode cursor to a line
set fish_cursor_insert line
# Set the replace mode cursors to an underscore
set fish_cursor_replace_one underscore
set fish_cursor_replace underscore
# Set the external cursor to a line. The external cursor appears when a command is started.
# The cursor shape takes the value of fish_cursor_default when fish_cursor_external is not specified.
set fish_cursor_external line
# The following variable can be used to configure cursor shape in
# visual mode, but due to fish_cursor_default, is redundant here
set fish_cursor_visual block


# https://fishshell.com/docs/current/cmds/abbr.html
# and pressing space or enter, the full text git checkout will appear in the command line. To avoid expanding something that looks like an abbreviation, the default ctrl-space binding inserts a space without expandin
abbr -a L --position anywhere --set-cursor "% | less"

function nvim_edit
    echo nvim $argv
end
abbr -a nvim_edit_texts --position command --regex ".+\.txt" --function nvim_edit

# from bat's README, quite annoying
# abbr -a --position anywhere -- --help '--help | bat -plhelp'
# abbr -a --position anywhere -- -h '-h | bat -plhelp'


# see https://github.com/jabirali/fish-abbrfile
# next from https://github.com/wawa19933/fish-systemd :
abbr -a -g sc systemctl
abbr -a -g scu systemctl --user
abbr -a -g jr journalctl
abbr -a -g jru journalctl --user

function bell_on_failure --on-event fish_postexec
    if test $status -ne 0
        printf '\a'
    end
end

# tide config
# Export background job PIDs for the tide jobs item (see functions/_tide_item_jobs.fish).
# The fish_prompt event fires before fish_prompt runs, so tide's async renderer inherits it.
function _tide_export_job_pids --on-event fish_prompt
    if jobs -q
        set -gx _tide_job_pids (string join ' ' (jobs -p))
    else
        set -e _tide_job_pids
    end
end

# set tide_cmd_duration_threshold 3000

# Example: Custom functions
# function my_custom_function
#     echo "Hello from manual.fish"
# end

# Example: Environment variables
# set -gx MY_CUSTOM_VAR "value"

# Example: Custom key bindings
# bind \cf forward-char

# setup a llama-rag.jedha.XXX hostname with resolver depending on which network we are
abbr --add rag avante-rag-service --llm-endpoint "llamacpp.jedha" --api-key '' --provider="openai_like" \
     --embed-provider "openai_like" --api_key= '' # --worker=1

abbr --add -- re 'nixos-rebuild \
      --flake ~/home \
      --sudo --keep-going \
      --override-input nixpkgs ~/nixpkgs \
      --override-input hm ~/hm'
abbr --add llama-avante llama-server --host 0.0.0.0 --port 9931 --jinja -v --log-prefix --models-preset ~/home/contrib/llama-embed.ini
# abbr --add --set-cursor -- build-nom 'nom build .#nixosConfigurations.%.config.system.build.toplevel'
