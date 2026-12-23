use constants.nu

const os_tools = if $nu.os-info.name == "linux" { "linux.nu" } else { "windows.nu" }
const scripts = if $nu.os-info.name == "linux" { "scripts" } else { "scripts" }
const work_nushell = if $constants.is_work { "work-nushell" } else { null }

use $os_tools *
use $scripts *
use $work_nushell *

if $nu.is-interactive and $constants.is_work {
    try {
        vsdev
        conan-venv switch
    }
}

if (which carapace | where type == external | is-not-empty) {
    let carapace_completer = {|place|
        carapace $place.command.0 nushell ...$place.command | from json
    }
    $env.config.completions.external.completer = $carapace_completer
}
$env.CARAPACE_LENIENT = 1
$env.CARAPACE_EXCLUDES = "go"
$env.STARSHIP_CONFIG = $"($env.projects)/.dotfiles/starship/starship.toml"
$env.JUST_COMMAND_COLOR = "purple"
$env.JUST_HIGHLIGHT = true
$env.YAZI_CONFIG_HOME = $"($env.projects)/.dotfiles/yazi/"
$env.LG_CONFIG_DIR = $"($env.projects)/.dotfiles/lazygit/config.yml,($constants.temp_dir)/lazygit-base16-theme.yaml"

def --env y [...args] {
    let tmp = (mktemp -t "yazi-cwd.XXXXXX")
    yazi ...$args --cwd-file $tmp
    let cwd = (open $tmp)
    if $cwd != "" and $cwd != $env.PWD {
        cd ($cwd | str replace --regex "search://.*/" "")
    }
    rm $tmp -fp
}

alias l = lazygit
alias o = nvim
alias j = just
alias or = open-repo
alias gh = goto projects
alias gp = goto git-root
alias gb = goto build
alias gs = goto project_source

$env.config.shell_integration = {
    osc2: true
    osc7: true
    osc8: true
    osc9_9: ($nu.os-info == "linux")
    osc133: true
    osc633: true
    reset_application_mode: true
}

$env.config.buffer_editor = "nvim"
$env.config.show_banner = false
$env.config.rm.always_trash = true
$env.config.table.mode = 'reinforced'
$env.config.table.index_mode = 'auto'
$env.config.edit_mode = "vi"
$env.config.history = {
    file_format: sqlite
    max_size: 1_000_000_000
    sync_on_enter: false
    isolation: true
}
$env.config.max_last_result_size = 10mb
$env.config.auto_pairs.enable = true

if (which starship | where type == external | is-not-empty) {
    $env.config.prompt.left = {||
        let duration = $env.CMD_DURATION_MS
        let status = $env.LAST_EXIT_CODE
        let jobs = job list | length

        job spawn --auto-kill { ||
            let width = (term size).columns
            commandline set-prompt (starship prompt --cmd-duration $duration --status $status --terminal-width $width --jobs $jobs)
        } | ignore

        $"\n(ansi dark_gray)($env.PWD | path basename)(ansi reset)\n(ansi dark_gray_bold)❯(ansi reset) "
    }
    $env.config.prompt.right = {||
        let duration = $env.CMD_DURATION_MS
        let status = $env.LAST_EXIT_CODE
        let jobs = job list | length

        job spawn --auto-kill { ||
            let width = (term size).columns
            commandline set-prompt --right (starship prompt --right --cmd-duration $duration --status $status --terminal-width $width --jobs $jobs)
        } | ignore

        ""
    }
    $env.config.prompt.multiline = {|| starship prompt --continuation }
    $env.config.prompt.render_right_on_last_line = true

    $env.config.prompt.vi_insert = ""
    $env.config.prompt.vi_normal = ""
    $env.config.cursor_shape.vi_insert = "blink_line"
    $env.config.cursor_shape.vi_normal = "blink_block"
}

$env.config.hooks.pre_prompt = [
    {
        let duration = $env.CMD_DURATION_MS | into duration --unit ms
        let last_command = (history --long | last).command?
        if $last_command != null {
            if (($last_command == "j") or ($last_command | str starts-with "j ") or ($last_command | str starts-with "just")) and $duration > 10sec {
                let wd = $env.PWD | path relative-to $env.projects
                if $env.LAST_EXIT_CODE == 0 {
                    notify --summary $"🟢($wd): ($last_command)" --body $"Completed in ($duration)"
                } else {
                    notify --summary $"🔴($wd): ($last_command)" --body $"Completed in ($duration)"
                }
            }
        }
    }
]
$env.config.menus ++= [
    {
        name: just_menu
        only_buffer_difference: true
        style: {text: white, selected_text: magenta, description_text: yellow}
        marker: "# "
        type: {layout: columnar, page_size: 24}
        source: {|buffer, place|
            just --dump --unstable --dump-format json
            | from json
            | get recipes
            | transpose recipe data
            | where $in.data.private == false
            | each {
                {
                    value: $"just ($in.recipe)",
                    description: $in.data.doc?
                }
            }
        }
    }
]
$env.config.keybindings ++= [
    {
        name: open_yazi
        modifier: CONTROL
        keycode: char_y
        mode: [vi_insert vi_normal emacs]
        event: [
            {send: executehostcommand, cmd: "y"}
        ]
    }
    {
        name: open_lazygit
        modifier: CONTROL
        keycode: char_g
        mode: [vi_insert vi_normal emacs]
        event: [
            {send: executehostcommand, cmd: "l"}
        ]
    }
    {
        name: just_menu
        modifier: ALT
        keycode: char_t
        mode: [vi_insert vi_normal emacs]
        event: {
            until: [
                {send: menu, name: just_menu}
                {send: menupagenext}
            ]
        }
    }
    {
        name: just_build
        modifier: CONTROL
        keycode: char_b
        mode: [vi_insert vi_normal emacs]
        event: [
            {send: executehostcommand, cmd: "just build"}
        ]
    }
    {
        name: just_default
        modifier: CONTROL_SHIFT
        keycode: char_b
        mode: [vi_insert vi_normal emacs]
        event: [
            {send: executehostcommand, cmd: "just default"}
        ]
    }
    {
        name: no_ctrl_q
        modifier: CONTROL
        keycode: char_q
        mode: [emacs, vi_normal, vi_insert]
        event: null
    }
]

$env.config.keybindings ++= [
    {
        name: history_ui
        modifier: control
        keycode: char_h
        mode: [emacs vi_insert vi_normal]
        event: {send: executehostcommand, cmd: "history ui"}
    }
]
