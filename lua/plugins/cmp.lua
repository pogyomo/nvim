return {
    "saghen/blink.cmp",
    dependencies = {
        "saghen/blink.lib",
    },
    event = { "InsertEnter", "CmdlineEnter" },
    opts = {
        keymap = {
            preset = "none",
            ["<Tab>"] = { "snippet_forward", "select_next", "fallback" },
            ["<CR>"] = { "accept", "fallback" },
            ["<C-n>"] = { "select_next", "fallback" },
            ["<C-p>"] = { "select_prev", "fallback" },
            ["<C-b>"] = { "scroll_documentation_up", "fallback" },
            ["<C-f>"] = { "scroll_documentation_down", "fallback" },
        },
        completion = {
            list = {
                selection = {
                    preselect = false,
                },
            },
            menu = {
                draw = {
                    columns = {
                        { "kind_icon", "label", gap = 1 },
                    },
                    components = {
                        label = {
                            text = function(ctx)
                                return ctx.label
                            end,
                        },
                    },
                },
                winblend = 10,
            },
            documentation = {
                auto_show = true,
                auto_show_delay_ms = 0,
                window = {
                    border = "rounded",
                    winblend = 10,
                },
            },
        },
        signature = {
            enabled = true,
            trigger = {
                show_on_accept = true,
                show_on_insert = true,
            },
            window = {
                border = "rounded",
                winblend = 10,
            },
        },
        sources = {
            default = { "lazydev", "lsp", "path", "snippets", "buffer" },
            providers = {
                lazydev = {
                    name = "LazyDev",
                    module = "lazydev.integrations.blink",
                    score_offset = 100,
                },
                cmdline = {
                    override = {
                        get_trigger_characters = function(self)
                            local chars = self:get_trigger_characters()
                            table.insert(chars, "'")
                            return chars
                        end,
                    },
                },
            },
        },
        cmdline = {
            keymap = {
                preset = "inherit",
                ["<CR>"] = { "accept_and_enter", "fallback" },
            },
            completion = {
                menu = {
                    auto_show = true,
                },
            },
        },
        fuzzy = {
            implementation = "lua",
        },
    },
}
