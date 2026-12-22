export-env {
    load-env {
        STARSHIP_SHELL: "nu"
        STARSHIP_SESSION_KEY: (random chars -l 16)
        PROMPT_MULTILINE_INDICATOR: (
            ^'starship' prompt --continuation
        )

        PROMPT_COMMAND: { ||
            let width = (term size).columns
            let duration = $env.CMD_DURATION_MS
            let status = $env.LAST_EXIT_CODE

            job spawn --auto-kill { ||
                let left = (
                    ^'starship' prompt
                        --cmd-duration $duration
                        $"--status=($status)"
                        --terminal-width $width
                )
                commandline set-prompt $left
            } | ignore

            # Immediate lightweight placeholder while Starship runs
            $"\n(ansi grey)($env.PWD | path basename)(ansi reset)\n❯ "
        }

        PROMPT_COMMAND_RIGHT: {||}

    }
}
