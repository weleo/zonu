on run argv
    set todoLine to item 1 of argv
    -- "parse quicksilver input" from Zonu.sdef. Resolve the app only when the workflow runs.
    set targetID to "nu.zo.app"
    tell application id targetID to «event ZonuZprs» todoLine
    return ""
end run
