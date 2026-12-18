# WARNING: While allowing all paths and tools broadly makes
# the assistants more autonomous, it also removes some of the
# safety and security guardrails in place. Use with caution.
alias cop='copilot --banner --allow-all-paths --allow-all-tools'
alias claude='claude --dangerously-skip-permissions'

alias haiku='claude --model haiku'
alias sonnet='claude --model sonnet'
alias opus='claude --model opus'

alias q='qcode'
alias qf='qcode --tier fast'
alias oc='qcode --harness opencode'
alias ocf='qcode --harness opencode --tier fast'
