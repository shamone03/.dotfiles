use path.nu
use ../constants.nu
const vsdevenv = $"($constants.temp_dir)/vsdev.json"

export def open-repo [--pull-request(-p)] {
    mut link = git config --get remote.origin.url | str trim
    let branch = git branch --show-current | str trim
    let attach = $"/pullrequestcreate?sourceRef=($branch)"
    if $pull_request {
        $link = [$link, $attach] | str join
    }

    start $link
}

export def git-root [] {
    return (git rev-parse --show-toplevel)
}

export def git-log [] {
    git log --pretty='%H»¦«%an»¦«%ch»¦«%s' | lines | split column "»¦«" id name date message
}

# replaced by in built conversion in 0.117.0
# export def "from env" []: string -> record {
# # https://github.com/nushell/nu_scripts/blob/eb43c8c0df920f4fc7f15058939c66ff89be9d61/modules/formats/from-env.nu
#   lines
#     | split column '#' # remove comments
#     | get column0
#     | parse "{key}={value}"
#     | update value {
#         str trim                        # Trim whitespace between value and inline comments
#           | str trim -c '"'             # unquote double-quoted values
#           | str trim -c "'"             # unquote single-quoted values
#           | str replace -a "\\n" "\n"   # replace `\n` with newline char
#           | str replace -a "\\r" "\r"   # replace `\r` with carriage return
#           | str replace -a "\\t" "\t"   # replace `\t` with tab
#     }
#     | transpose -r -d
# }

export def "into env" []: record -> string {
    transpose key value | each { $"($in.key)=($in.value)" } | str join "\n"
}

export def "whats using" [path?: string]: string -> table<pid: int, name: string, cwd: string, command: string>, nothing -> table<pid: int, name: string, cwd: string, command: string> {
    if $in != null and $path != null {
        error make "Must specify parameter through pipeline or argument, not both" --unspanned
    }
    let output = $in | default $path
    if $output == null {
        error make "Must specify parameter through pipeline or argument" --unspanned
    }
    let output = $output | path expand --no-symlink
    ps --long | select pid name cwd command | where cwd != null | where {|proc| $output | path is-parent-of $proc.cwd }
}

def "history ui" [] {
    let r = history
    | get command
    | reverse
    | uniq
    | wrap command
    | tui label --titlebar "history"
    | tui search --focus --bind / --fuzzy --columns [command] --placeholder "fuzzy filter"
    | tui table --columns [command]
    | tui label --status "type to filter  enter: put on the command line  esc esc: cancel"
    | tui run --dialog --size [100 24]
    if $r.action == "submit" {
        commandline edit --replace $r.selected.command
    }
}

export def --env vsdev [arch: string = "x64", --refresh] {
    if not ($vsdevenv | path exists) or $refresh {
        let vcvarsall = ^$"($env.'ProgramFiles(x86)')/Microsoft Visual Studio/Installer/vswhere.exe" -latest -format json
        | from json
        | first
        | get installationPath
        | path join VC\Auxiliary\Build\vcvarsall.bat
        let env_update = ^cmd.exe /c $vcvarsall x64 > nul "&&" set
        | lines
        | parse "{key}={value}"
        | where key != PWD
        | where not ($it.key | str contains PROMPT)
        | where not ($it.key | str contains STARSHIP)
        | where key != ENV_CONVERSIONS
        | transpose --ignore-titles --as-record --header-row

        $env_update | to json | save $vsdevenv --force
    }
    open $vsdevenv | load-env
}
