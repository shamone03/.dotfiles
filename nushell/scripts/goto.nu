use path.nu
export def --env project_source [] {
    let git_root = path rev-parse .git --ceiling $env.projects
    let sources = path rev-parse .sources.txt --ceiling ($env.projects)/.builds
    if $git_root != null {
        cd ($git_root | path dirname)
    } else if $sources != null {
        cd (open $sources --raw)
    } else {
        error make "No .sources.txt or .git found" --unspanned
    }
}

export def --env build [--release] {
    if $release {
        cd (just output --binary)/Release
    } else {
        cd (just output --binary)/Debug
    }
}

export def --env projects [] {
    cd $env.projects
}

export def --env git-root [] {
    cd (git rev-parse --show-toplevel)
}
