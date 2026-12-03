# Search for filename in parent directories until given ceiling
export def rev-parse [filename: string, --ceiling(-c): string, --floor(-f): string] {
    mut current = $floor | default (pwd)
    let ceiling = $ceiling | default (if $nu.os-info == "linux" { "/" } else { $env.HOMEDRIVE })
    loop {
        let target = $current | path join $filename
        if ($target | path exists) {
            return $target
        }

        if $current == ($current | path dirname) {
            return null
        }
        $current = ($current | path dirname)

        if $current == ($ceiling | path expand) or $current == ($env.HOMEDRIVE | path expand) {
            let target = $current | path join $filename
            if ($target | path exists) {
                return $target | path expand
            } else {
                return null
            }
        }
    }
}

# Replace '\' with '/'
export def forward-slash []: string -> string {
    $in | str replace '\' '/' --all
}

# Returns true if `parent` is a strict ancestor of `child`
export def is-parent-of [
    child: path        # The potential child path
    --strict (-s)      # Return false if both paths are identical
]: path -> bool {
    let parent = ($in | path expand | path split)
    let target = ($child | path expand | path split)

    if $strict and ($parent | length) >= ($target | length) {
        return false
    }

    if ($parent | length) > ($target | length) {
        return false
    }

    ($target | first ($parent | length)) == $parent
}
