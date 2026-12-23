-- <C-e> by defualt to cancel selection
local b = require('blink.cmp')
local opts = {
    -- enabled = function() return not vim.tbl_contains({ "lua", "markdown" }, vim.bo.filetype) end,

    -- 'default' for mappings similar to built-in completion
    -- 'super-tab' for mappings similar to vscode (tab to accept, arrow keys to navigate)
    -- 'enter' for mappings similar to 'super-tab' but with 'enter' to accept
    -- see the "default configuration" section below for full documentation on how to define
    fuzzy = {
        implementation = 'rust',
        -- sorts = {
        --   function(a, b)
        --     if a.client_name == nil or b.client_name == nil then return end
        --     return b.client_name == 'emmet_ls'
        --   end,
        --   -- default sorts
        --   'score',
        --   'sort_text',
        -- },
    },
    -- your own keymap.
    keymap = {
        preset = 'default',
        ['<Up>'] = { 'select_prev', 'fallback' },
        ['<Down>'] = { 'select_next', 'fallback' },

        -- disable a keymap from the preset
        -- ['<C-e>'] = false, -- or {}

        -- else it hijacks digraphs !!
        ['<C-k>'] = false, -- or {}

        -- show with a list of providers
        ['<C-space>'] = {
            function(cmp)
                cmp.show({ providers = { 'snippets' } })
            end,
        },

        -- recursive file completion (fd) below the cwd
        ['<C-x><C-f>'] = {
            function(cmp)
                return cmp.show({ providers = { 'files' } })
            end,
        },
    },
    cmdline = {
        -- disable in cmdline
        -- sources = {},

        keymap = {
            -- preset = 'super-tab',
        },
    },
    -- Experimental signature help support
    signature = { enabled = true },
    completion = {
        -- 'prefix' will fuzzy match on the text before the cursor
        -- 'full' will fuzzy match on the text before _and_ after the cursor
        -- example: 'foo_|_bar' will match 'foo_' for 'prefix' and 'foo__bar' for 'full'
        keyword = { range = 'full' },

        -- Disable auto brackets
        -- NOTE: some LSPs may add auto brackets themselves anyway
        accept = { auto_brackets = { enabled = false } },

        trigger = {
            show_on_trigger_character = true,
        },

        -- or set via a function
        -- list = { selection = { preselect = function(ctx) return vim.bo.filetype ~= 'markdown' end } },
        list = {
            selection = {
                -- annoying when it matches a long one
                -- how to cancel ?
                preselect = true,

                -- When `true`, inserts the completion item automatically when selecting it
                -- You may want to bind a key to the `cancel` command (default <C-e>) when using this option,
                -- which will both undo the selection and hide the completion menu
                auto_insert = true,
                -- auto_insert = function(ctx) return ctx.mode ~= 'cmdline' end
            },
            -- autoselect = true,
            -- selection = "auto_insert";
        },
        documentation = {
            -- Controls whether the documentation window will automatically show when selecting a completion item
            auto_show = true,
            -- auto_show_delay_ms = 500
        },
        -- Display a preview of the selected item on the current line
        ghost_text = { enabled = true },

        menu = {
            enabled = true,
            min_width = 15,
            max_height = 30,
            -- what are possible values ?
            border = 'none',
            -- winblend = 0,
            -- winhighlight = 'Normal:BlinkCmpMenu,FloatBorder:BlinkCmpMenuBorder,CursorLine:BlinkCmpMenuSelection,Search:None',
            -- Keep the cursor X lines away from the top/bottom of the window
            scrolloff = 2,
            -- Note that the gutter will be disabled when border ~= 'none'
            scrollbar = true,
            -- Which directions to show the window,
            -- falling back to the next direction when there's not enough space
            direction_priority = { 's', 'n' },

            -- Whether to automatically show the window when new completion items are available
            auto_show = true,

            -- Screen coordinates of the command line
            --   cmdline_position = function()
            -- if vim.g.ui_cmdline_pos ~= nil then
            --  local pos = vim.g.ui_cmdline_pos -- (1, 0)-indexed
            --  return { pos[1] - 1, pos[2] }
            -- end
            -- local height = (vim.o.cmdheight == 0) and 1 or vim.o.cmdheight
            -- return { vim.o.lines - height, 0 }
            --   end,
            draw = {
                -- Aligns the keyword you've typed to a component in the menu
                align_to = 'cursor', -- or 'none' to disable, or 'cursor' to align to the cursor
                -- Left and right padding, optionally { left, right } for different padding on each side
                padding = 1,
                -- Gap between columns
                gap = 1,
                -- Use treesitter to highlight the label text for the given list of sources
                treesitter = {},
                -- treesitter = { 'lsp' }

                -- Components to render, grouped by column
                columns = {
                    -- { 'kind_icon' },
                    { 'label', 'label_description', gap = 1 },
                    { 'source_name' },
                },

                -- Definitions for possible components to render. Each defines:
                --   ellipsis: whether to add an ellipsis when truncating the text
                --   width: control the min, max and fill behavior of the component
                --   text function: will be called for each item
                --   highlight function: will be called only when the line appears on screen
                components = {
                    -- kind_icon = {
                    --   ellipsis = false,
                    --   text = function(ctx) return ctx.kind_icon .. ctx.icon_gap end,
                    --   highlight = function(ctx)
                    -- 	return require('blink.cmp.completion.windows.render.tailwind').get_hl(ctx) or 'BlinkCmpKind' .. ctx.kind
                    --   end,
                    -- },

                    -- kind = {
                    --   ellipsis = false,
                    --   width = { fill = true },
                    --   text = function(ctx) return ctx.kind end,
                    --   highlight = function(ctx)
                    -- 	return require('blink.cmp.completion.windows.render.tailwind').get_hl(ctx) or 'BlinkCmpKind' .. ctx.kind
                    --   end,
                    -- },

                    -- label = {
                    --   width = { fill = true, max = 60 },
                    --   text = function(ctx) return ctx.label .. ctx.label_detail end,
                    --   highlight = function(ctx)
                    -- 	-- label and label details
                    -- 	local highlights = {
                    -- 	  { 0, #ctx.label, group = ctx.deprecated and 'BlinkCmpLabelDeprecated' or 'BlinkCmpLabel' },
                    -- 	}
                    -- 	if ctx.label_detail then
                    -- 	  table.insert(highlights, { #ctx.label, #ctx.label + #ctx.label_detail, group = 'BlinkCmpLabelDetail' })
                    -- 	end
                    --
                    -- 	-- characters matched on the label by the fuzzy matcher
                    -- 	for _, idx in ipairs(ctx.label_matched_indices) do
                    -- 	  table.insert(highlights, { idx, idx + 1, group = 'BlinkCmpLabelMatch' })
                    -- 	end
                    --
                    -- 	return highlights
                    --   end,
                    -- },

                    -- label_description = {
                    --   width = { max = 30 },
                    --   text = function(ctx) return ctx.label_description end,
                    --   highlight = 'BlinkCmpLabelDescription',
                    -- },
                    --
                    -- source_name = {
                    --   width = { max = 30 },
                    --   text = function(ctx) return ctx.source_name end,
                    --   highlight = 'BlinkCmpSource',
                    -- },
                },
            },
        },
    },

    -- highlight = {
    --     -- sets the fallback highlight groups to nvim-cmp's highlight groups
    --     -- useful for when your theme doesn't support blink.cmp
    --     -- will be removed in a future release, assuming themes add support
    --     use_nvim_cmp_as_default = true,
    -- },
    -- set to 'mono' for 'Nerd Font Mono' or 'normal' for 'Nerd Font'
    -- adjusts spacing to ensure icons are aligned
    -- nerd_font_variant = 'mono',

    -- experimental auto-brackets support
    -- accept = { auto_brackets = { enabled = true } }

    -- experimental signature help support
    -- trigger = { signature_help = { enabled = true } }
    -- allows extending the enabled_providers array elsewhere in your config
    -- without having to redefining it
    -- opts_extend = { "sources.completion.enabled_providers" }
    snippets = {
        -- preset = 'luasnip'
        -- preset = 'default' | 'luasnip' | 'mini_snippets' | 'vsnip'
        --
    },
    -- ensure you have the `snippets` source (enabled by default)
    sources = {
        default = {
            -- 'digraphs',
            'lsp',
            'path',
            'snippets',
            'buffer',
            -- 'git',
            --  avante ones
            'avante',
            -- "avante_commands",
            --    "avante_mentions",
            --    "avante_shortcuts",
            --    "avante_files",
        },
        per_filetype = {
            org = { inherit_defaults = true, 'orgmode' },
            -- sql = { 'dadbod' },
            -- -- optionally inherit from the `default` sources
            -- lua = { inherit_defaults = true, 'lazydev' }
        },
        providers = {
            files = {
                name = 'Files',
                module = 'teto.blink_files',
            },
            -- orgmode = {
            --     name = 'Orgmode',
            --     module = 'orgmode.org.autocompletion.blink',
            --     fallbacks = { 'buffer' },
            -- },
            -- ve:

            git = {
                module = 'blink-cmp-git',
                name = 'Git',
                opts = {
                    -- options for the blink-cmp-git
                },
            },
            -- avante_commands = {
            -- enabled = function()
            --  return vim.tbl_contains({ 'octo', 'gitcommit', 'markdown' }, vim.bo.filetype)
            -- end,
            --             opts = {
            --          commit = {
            --         -- You may want to customize when it should be enabled
            --         -- The default will enable this when `git` is found and `cwd` is in a git repository
            --         -- enable = function() end
            --         -- You may want to change the triggers
            --         -- triggers = { ':' },
            --                 -- options for the blink-cmp-git
            --             score_offset = 90, -- show at a higher priority than lsp
            --  },
            --         },
            avante = {
                module = 'blink-cmp-avante',
                name = 'Avante',
            },
            --  avante_commands = {
            -- name = "avante_commands",
            -- module = "blink.compat.source",
            -- score_offset = 90, -- show at a higher priority than lsp
            -- opts = {},
            --  },
            --  avante_files = {
            -- name = "avante_files",
            -- module = "blink.compat.source",
            -- score_offset = 100, -- show at a higher priority than lsp
            -- opts = {},
            --  },
            --  avante_mentions = {
            -- name = "avante_mentions",
            -- module = "blink.compat.source",
            -- score_offset = 1000, -- show at a higher priority than lsp
            -- opts = {},
            --  },
            --  avante_shortcuts = {
            -- name = "avante_shortcuts",
            -- module = "blink.compat.source",
            -- score_offset = 1000, -- show at a higher priority than lsp
            -- opts = {},
            --  },
            snippets = {
                opts = {
                    search_path = '',
                },
            },
        },
    },
    --    menu = {
    --      -- Don't automatically show the completion menu
    --      auto_show = false,
    -- }
}

b.setup(opts)

-- local has_avante, avante = pcall(require, 'avante')
-- if has_avante then
--   avante.
-- end

-- example calling setup directly for each LSP
config = function()
    local capabilities = require('blink.cmp').get_lsp_capabilities()
    local lspconfig = require('lspconfig')

    lspconfig['lua-ls'].setup({ capabilities = capabilities })
end
