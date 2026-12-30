--- blink.cmp source: recursively complete files below the cwd, using fd
local M = {}

function M.new(opts)
    opts = vim.tbl_extend('keep', opts or {}, {
        get_cwd = function()
            return vim.fn.getcwd()
        end,
        max_results = 20000,
    })
    return setmetatable({ opts = opts }, { __index = M })
end

function M:get_completions(ctx, callback)
    local cwd = self.opts.get_cwd(ctx)
    local row, col = ctx.cursor[1] - 1, ctx.cursor[2]
    -- replace the whole path-like token, not just the last keyword
    local token = ctx.line:sub(1, col):match('[%w_%./%-]*$')
    local range = {
        start = { line = row, character = col - #token },
        ['end'] = { line = row, character = col },
    }

    local cmd = {
        'fd',
        '--type',
        'f',
        '--hidden',
        '--exclude',
        '.git',
        '--strip-cwd-prefix',
        '--max-results',
        tostring(self.opts.max_results),
    }
    local job = vim.system(
        cmd,
        { cwd = cwd, text = true },
        vim.schedule_wrap(function(res)
            local items = {}
            for path in vim.gsplit(res.stdout or '', '\n', { trimempty = true }) do
                items[#items + 1] = {
                    label = path,
                    filterText = path,
                    kind = vim.lsp.protocol.CompletionItemKind.File,
                    textEdit = { newText = path, range = range },
                }
            end
            callback({ items = items, is_incomplete_forward = false, is_incomplete_backward = false })
        end)
    )
    return function()
        job:kill('sigterm')
    end
end

return M
