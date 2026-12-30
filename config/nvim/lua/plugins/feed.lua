-- vim.g.feed_debug = true

-- Feed index
-- `Feed =neovim +read`
require('feed').setup({
    -- picker = "fzf-lua",
    search = {
        -- :h feed-search +unread
		-- @2-weeks-ago
        default_query = '+unread',
    },
    progress = 'bar',
    feeds = {
        -- These two styles both work
        -- "https://neovim.io/news.xml",
        -- {
        --     'https://www.reddit.com/r/NHKEasyNews.rss',
        --     name = 'NHK News Web easy (subreddit)',
        --     tags = { 'japanese' },
        -- },
        {
            'https://nhkeasier.com/feed/?no-furiganas',
            -- 'https://nhkeasier.com/feed/',
            name = 'NHK News Web easy',
            tags = { 'japanese', 'nhk' },
        },
        {
            'https://www.kotoba.fr/feed/',
            -- 'https://nhkeasier.com/feed/?no-furiganas',
            -- 'https://nhkeasier.com/feed/',
            name = 'Kotoba.fr',
            tags = { 'japanese', 'nhk' },
        },
        -- {
        --     'https://neovim.io/news.xml',
        --     name = 'Neovim News',
        --     tags = { 'tech', 'news' }, -- tags given are inherited by all its entries
        -- },
    },
})
