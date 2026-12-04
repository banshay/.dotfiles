-- Rex configuration. Apply changes with: rex config reload
-- Docs: https://www.superlogical.com/rex/docs/customize/config

-- tmux-style prefix examples, uncomment to adopt:
-- rex.bind("ctrl+b>v", "pane.split", { direction = "right" })
-- rex.bind("ctrl+b>-", "pane.split", { direction = "down" })
-- rex.bind("ctrl+b>h", "pane.focus", { direction = "left" })
-- rex.bind("ctrl+b>j", "pane.focus", { direction = "down" })
-- rex.bind("ctrl+b>k", "pane.focus", { direction = "up" })
-- rex.bind("ctrl+b>l", "pane.focus", { direction = "right" })

rex.bind("ctrl+b>c", "client.tab.new")
rex.bind("ctrl+b>n", "client.tab.next")
rex.bind("ctrl+b>p", "client.tab.previous")
rex.bind("ctrl+b>l", "client.tab.switch")
