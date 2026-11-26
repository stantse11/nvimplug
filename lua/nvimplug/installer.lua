
local M = {}

local function get_websocat_asset()
    local uname = vim.uv.os_uname()

    local os = uname.sysname
    local arch = uname.machine

    local assets = {
        Linux = {
            x86_64 = "websocat.x86_64-unknown-linux-musl",
            aarch64 = "websocat.aarch64-unknown-linux-musl",
        },

        Darwin = {
            x86_64 = "websocat.x86_64-apple-darwin",
            arm64 = "websocat.aarch64-apple-darwin",
        },

        Windows_NT = {
            x86_64 = "websocat.x86_64-pc-windows-gnu.exe",
        },
    }

    local platform = assets[os]
    if not platform then
        return nil, "Unsupported operating system: " .. os
    end

    local asset = platform[arch]
    if not asset then
        return nil, "Unsupported architecture: " .. arch
    end

    return asset
end

-- look at
-- https://github.com/josephschmitt/pj.nvim/blob/main/lua/pj/binary.lua
-- https://github.com/clabby/difftastic.nvim/blob/main/lua/difftastic-nvim/binary.lua
function M.setup(opts)
    if vim.fn.executable("websocat") == 0 then
        local install_dir = vim.fn.stdpath("data") .. "/bries/bin"
        -- vim.fn.mkdir(install_dir, "p")
        print(install_dir)
        local uname = vim.uv.os_uname()
        print(uname.sysname)
        print(uname.machine)
    end

    print("nvimplug installer setup")
    print("websocat installed:")
    print(vim.fn.executable("websocat"))
    print("curl installed")
    print(vim.fn.executable("curl"))
    print("vim path")
    print(get_websocat_asset())

end

return M
