export def justfile [] {
    try {
        mklink .justfile (
            [$env.projects .dotfiles cpp justfile]
            | path join
            | str replace '/' '\' --all
        )
    }
}

export def vscode [] {
    use ../constants.nu
    if $constants.is_work {
        mkdir .vscode
        cp $"($env.projects)/.dotfiles/vscode/work.vscode/*" .vscode/ --recursive --verbose
    }
}

export def zed [] {
    glob (just output)/debug/*.exe | each {
        [
            {
                label: $"Debug ($in | path basename)"
                build: {
                    command: just
                    args: [build ($in | path basename | path parse | get stem)]
                    cwd: "$ZED_WORKTREE_ROOT"
                }
                program: $in
                adapter: CodeLLDB
                request: launch
            }
            {
                label: $"Attach ($in | path basename)"
                build: {
                    command: just
                    args: [build ($in | path basename | path parse | get stem)]
                    cwd: "$ZED_WORKTREE_ROOT"
                }
                program: $in
                adapter: CodeLLDB
                request: attach
            }
        ]
    } --flatten
    | save .zed/debug.json --force
}
