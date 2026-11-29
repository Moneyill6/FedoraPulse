# Trigger kernel-cleaner post-reboot check only in interactive shells
# and only when a pending state file exists.
if [[ $- == *i* ]] && [[ -t 0 ]] && [[ -f /var/lib/kernel-cleaner/pending.env ]]; then
    /usr/local/bin/kernel-cleaner check
fi
