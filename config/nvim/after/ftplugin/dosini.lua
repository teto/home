-- MariaDB/MySQL option files (my.cnf, conf.d/*.cnf) and openssl.cnf use '#'
-- comments idiomatically; the runtime dosini ftplugin defaults to ';'
if vim.fn.expand('%:e') == 'cnf' then
    vim.bo.commentstring = '# %s'
end
