local M = {}

local function is_cell_marker(line)
    -- ^   = start of string
    -- %s* = zero or more whitespace characters
    -- #   = literal # character
    -- %%  = literal % character
    return line:match("^%s*#%s*%%%%") ~= nil
end

local function get_current_cell(bufnr, row)
    local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
    local start_row, end_row = 0, #lines

    for i = row, 1, -1 do
        if is_cell_marker(lines[i]) then
            start_row = i -- already excludes the marker.
            break
        end
    end

    for i = row + 1, #lines do
        if is_cell_marker(lines[i]) then
            end_row = i - 1 -- exclude the next marker.
            break
        end
    end

    local cell_lines = vim.api.nvim_buf_get_lines(
        bufnr, start_row, end_row, false
    )

    return {
        start_row = start_row,
        end_row = end_row,
        lines = cell_lines,
        code = table.concat(cell_lines, "\n"),
    }
end

function M.setup(opts)
    require("nvimplug.installer").setup()
    vim.notify("notify")

    -- select an nvim buffer and connect to a bries server
    vim.api.nvim_create_user_command("BriesAttach", function(args)
        print("Mode: ", vim.fn.mode())
        print("start pos: ", vim.fn.getpos("'>"))
        print("end pos: ", vim.fn.getpos("'<"))

        local buf = vim.api.nvim_get_current_buf()
        print("attaching to:", buf)

        local result = vim.api.nvim_buf_attach(0, false, {
            on_lines = function(_, buf, changedtick, firstline, lastline, new_lastline)
                vim.notify("on lines")
                print("on lines", buf, changedtick, firstline, lastline, new_lastline)
            end,

            on_bytes = function(...)
                print("on bytes", ...)
            end,

            on_detach = function(_, buf)
                print("detached:", buf)
            end,
        })

        local group = vim.api.nvim_create_augroup("MyPlugin", {
            clear = true,
        })
        local ns = vim.api.nvim_create_namespace("my_plugin")
        local buf = vim.api.nvim_get_current_buf()
        vim.api.nvim_create_autocmd(
            { "CursorMoved", "CursorMovedI" },
            {
                buffer = buf,
                group = group,
                callback = function()
                    local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
                    local cursor = vim.api.nvim_win_get_cursor(vim.api.nvim_get_current_win())
                    local row = cursor[1] - 1
                    local column = cursor[2]
                    -- Your plugin logic
                    print("cursor moved to line ", row, ", column", column)

                    vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)

                    for i = 1, #lines do
                        if is_cell_marker(lines[i]) then
                            vim.api.nvim_buf_set_extmark(buf, ns, i - 1, 0, {
                                line_hl_group = "MyBlueLine",
                                priority = 100,
                            })
                        end
                    end
                end,
            }
        )
        vim.api.nvim_set_hl(0, "MyBlueLine", {
            bg = "#1e3a5f",
        })

        print("result:", result)
    end, {})

    vim.api.nvim_create_user_command("BriesRunCell", function(args)
        local buf = vim.api.nvim_get_current_buf()
        local cursor = vim.api.nvim_win_get_cursor(vim.api.nvim_get_current_win())
        local row = cursor[1] - 1
        print(table.concat(get_current_cell(buf, row), "\n"))
    end, {})

    vim.api.nvim_create_user_command("BriesRunCellSelectNext", function(args)
        local buf = vim.api.nvim_get_current_buf()
        local cursor = vim.api.nvim_win_get_cursor(vim.api.nvim_get_current_win())
        local row = cursor[1] - 1
        local results = get_current_cell(buf, row)
        print(results["code"])
        -- print(table.concat(results, ","))
    end, {})
    vim.keymap.set("n", "<leader>c", "<cmd>BriesAttach<CR>")
    vim.keymap.set("n", "<S-CR>", "<cmd>BriesRunCellSelectNext<CR>")
    vim.keymap.set("n", "<C-CR>", "<cmd>BriesRunCell<CR>")

end


return M
