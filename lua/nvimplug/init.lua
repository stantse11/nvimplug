local M = {}

local connections = {}
local attachments = {}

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

-- give as little reason as possible to have multiple websocket connections
-- try to only have one websocat instance globally, at least only one for the same endpoint
-- maybe can have multiple for different endpoints, but try not to have multiple for the same endpoint
function M.setup(opts)
    -- require("nvimplug.installer").setup()
    --

    vim.api.nvim_create_user_command("BriesConnect", function(args)
        -- use vim.ui.select for list of saved defaults
        local input_callback = function (socket)
            if not socket or socket == "" then
                print("input cancelled")
            end
            -- validate input

            local on_exit = function(obj)
              print(obj.code)
              print(obj.signal)
              print(obj.stdout)
              print(obj.stderr)
            end

            local on_stdout = function(err, data)
                print("received stuff from websocat")
            end

            local connection = vim.system(
                {'websocat', 'ws://' .. socket .. '/ws'},
                { stdin = true, stdout = on_stdout },
                on_exit
            )
            -- error check if connection succeeded
            connections[socket] = connection
            print("Successfully connected to socket " .. socket)
        end

        vim.ui.input({
            prompt = "Bries websocket address: ",
            default = "127.0.0.1:3000"
        }, input_callback)
    end, {})

    -- select an nvim buffer and connect to a bries server
    vim.api.nvim_create_user_command("BriesAttach", function(args)

        print("current connections:")
        for k, v in pairs(connections) do
            print(k, v)
        end

        local select_callback = function(selection)
            if selection == nil then
                print("selection aborted")
            else
                print("selected " .. selection)
                -- set up run commands, keybinds etc only then? call an autocmd and let the user specify the binds
            end
        end

        local options = {}
        for k, _ in pairs(connections) do
            table.insert(options, k)
        end

        vim.ui.select(options, {
          prompt = 'Select connection to attach to:',
          format_item = function(item)
            return ('I choose %s!'):format(item)
          end,
          preview_item = function(item)
            local lines = { 'This is ' .. vim.inspect(item) }
            local buf = vim.api.nvim_create_buf(false, true)
            vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
            vim.bo[buf].bufhidden = 'wipe'
            return { buf = buf }
          end,
        }, select_callback)
        -- print("Mode: ", vim.fn.mode())
        -- print("start pos: ", vim.fn.getpos("'>"))
        -- print("end pos: ", vim.fn.getpos("'<"))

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
