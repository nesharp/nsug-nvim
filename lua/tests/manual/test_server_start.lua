
local function test_server_path()
    
    package.path = './lua/?.lua;' .. package.path
    
    
    local config = require("nsug.config")
    local init = require("nsug.init")
    
    
    config.setup({})
    init.setup({})
    
    
    local server_bin = config.options.server.bin
    print("Resolved server binary:", server_bin)
    
    if server_bin then
        
        local executable = vim.fn.executable(server_bin)
        print("Is executable:", executable)
        
        if executable == 1 then
            print("Server binary found and executable!")
            
            local job_id = vim.fn.jobstart({server_bin, "--help"}, {
                detach = true,
                on_exit = function(_, code)
                    print("Server exited with code:", code)
                end
            })
            print("Started server with job ID:", job_id)
            
            
            vim.loop.sleep(100)
            
            
            vim.fn.jobstop(job_id)
            print("Server stopped")
        else
            print("ERROR: Server binary not executable:", server_bin)
        end
    else
        print("ERROR: Server binary path is nil")
    end
end


test_server_path()