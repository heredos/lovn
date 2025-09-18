---------------------------GLOBALS
foldername = ""
----- game state
vnds = require("vnds/vnds")
game = {}
game.window = {}
game.bg = { w = 256, h = 192 }
game.spriteStack = { n = 0 }
game.screen = nil
game.oldScreen = nil
game.fade = { from = -1, duration = 0 }
game.bgm = nil
game.sounds = { n = 0 }
game.backlog = { "", n = 1 }
game.textBuffer = ""
game.waitUntil = 0
game.waitingForInput = false
game.path = ""
game.choices = { n = 0 }
------ loading state
load = {}
------ current state
state = "choosing"

---- DEBUG
function tableString(t)
    a = ""
    if type(t) == "table" then
        a = a .. "{"
        first = true
        for k, v in pairs(t) do
            if not first then
                a = a .. ", "
            else
                first = false
            end
            a = a .. k .. " => " .. tableString(t[k])
        end
        a = a .. "}"
        return a
    end
    if type(t) == "string" then
        return "\"" .. t .. "\""
    end
    return tostring(t)
end

----DEBUG END

---------------------------LOVE2D

function love.load()
    love.resize(love.graphics.getDimensions())
    love.graphics.setDefaultFilter("nearest", "nearest")
    game.drawableTextBuffer = love.graphics.newText(game.font, "")
    game.drawableChoiceBuffer = love.graphics.newText(game.font, "")
    game.screen = love.graphics.newCanvas(game.bg.w, game.bg.h)
    game.oldScreen = love.graphics.newCanvas(game.bg.w, game.bg.h)
    love.mouse.setVisible(false)
end

function love.update(dt)
    -- update function
    if state == "game" then
        if vnds.loading then
            state = "loading"
        end

        if game.waitUntil < love.timer.getTime() and not game.waitingForInput then
            a, b = coroutine.running()
            if a ~= vnds.interpreterRoutine then
                coroutine.resume(vnds.interpreterRoutine)
            end
        else
            --print("Time is: " ..
            --tostring(love.timer.getTime()) ..
            --".\nare we currently waiting? " ..
            --tostring(game.waitingForInput) .. ", or waiting until: " .. tostring(game.waitUntil))
        end
    end

    if state == "loading" then
        if not vnds.loading then
            state = "game"
        end
    end

    -- update audio
    i = 1
    while i <= game.sounds.n do
        if game.sounds[i].times ~= 0 then
            if not game.sounds[i].source:isPlaying() then
                print("sound n°: " .. i)
                game.sounds[i].source:play()
                game.sounds[i].times = game.sounds[i].times - 1
            end
        end
        i = i + 1
    end

    if game.bgm ~= nil then
        if not game.bgm:isPlaying() then
            game.bgm:play()
        end
    end
end

function love.draw()
    -- scale the screen to the correct ratio
    w = love.graphics.getWidth()
    h = love.graphics.getHeight()
    scale = w / 256
    w = w * scale
    h = h * scale
    love.graphics.scale(scale, scale)

    -- set the correct blend mode
    love.graphics.setBlendMode("alpha", "alphamultiply")

    -- draw the game elements if in game mode
    if state == "game" or state == "choice" then
        --old grapbhics code:
        --[[
        if game.bg.image then
            --print("background image at " .. game.bg.file .. ": is " .. tableString(game.bg.image))
            love.graphics.draw(game.bg.image, 0, 0)
        end
        i = 1
        while i <= game.spriteStack.n do
            --print("image " .. i .. " at " .. game.spriteStack[i].path .. ": is " ..
            --    tableString(game.spriteStack[i].image))
            love.graphics.draw(game.spriteStack[i].image, game.spriteStack[i].x, game.spriteStack[i].y)
            i = i + 1
        end
        ]] --
        --new graphics code
        alpha = (love.timer.getTime() - game.fade.from) / game.fade.duration
        if alpha > 1 then alpha = 1 end
        love.graphics.draw(game.oldScreen, 0, 0)
        love.graphics.setColor(1, 1, 1, alpha)
        love.graphics.draw(game.screen, 0, 0)
        love.graphics.origin()
        if state == "game" then
            -- draw text if in game mode
            love.graphics.setColor(0, 0, 0, 0.5)
            h = game.drawableTextBuffer:getHeight()
            love.graphics.rectangle("fill", 0, game.window.h - h, game.window.w, h + 20)
            love.graphics.setColor(1, 1, 1, 1)
            love.graphics.draw(game.drawableTextBuffer, 10, game.window.h - h)
        else
            -- draw choices one at a time in choice mode

            --bg
            love.graphics.setColor(0, 0, 0, 0.5)
            love.graphics.rectangle("fill", 0, 0, game.window.w, game.window.h)
            --left and right arrows
            love.graphics.setColor(1, 1, 1, 1)
            mid = game.window.h / 2
            add = game.window.w / 10
            love.graphics.line(add, mid + add, add * 0.1, mid, add, mid - add)
            love.graphics.line(add * 9, mid + add, add * 9.9, mid, add * 9, mid - add)
            --text
            w = game.drawableChoiceBuffer:getWidth()
            h = game.drawableChoiceBuffer:getHeight()
            love.graphics.draw(game.drawableChoiceBuffer, add, (game.window.h - h) / 2)
        end
    end

    -- tell the player to drop a directory if in choosing mode
    if state == "choosing" then
        love.graphics.printf("please drag'n drop a VNDS folder in this window", 0, 92, 256, "center")
    end

    -- draw the loading screen if in loading mode
    if state == "loading" then
        love.graphics.setColor(1, 1, 1, 1)
        title = love.graphics.newText(love.graphics.newFont(8), load.title)
        love.graphics.draw(load.thumbnail, 78, 50)
        love.graphics.draw(title, (256 - title:getWidth()) / 2, 125)
    end
    --love.mouse.setPosition(game.window.w * 0.5, game.window.h * 0.5)
end

function love.handlers.directorydropped(path)
    -- get the name of the folder for later use
    foldername = string.match(path, "([^/]+)$")
    print(foldername)
    game.path = foldername

    -- allow love.filesystem to follow symlinks
    love.filesystem.setSymlinksEnabled(true)

    -- begin by symlinking the dropped path into the game's data directory
    os.execute("ln -s \"" .. path .. "\" \"" .. love.filesystem.getSaveDirectory() .. "\"")

    -- load the correct font
    game.reloadFont()

    -- set the icon, title and thumbnail and begin loading
    -- love.window.setIcon(love.image.newImageData(foldername .. "/icon.png"))
    --load.thumbnail = love.graphics.newImage(foldername .. "/thumbnail.png")
    vnds.init(love.filesystem.getSaveDirectory() .. "/" .. foldername, functions)
    load.title = vnds.title
    love.window.setTitle(vnds.title)
    state = "loading"
    vnds.load()
end

function love.handlers.mousepressed()
    print(state)
    if state == "game" then
        game.waitingForInput = false
    elseif state == "choice" then
        if love.mouse.getX() < game.window.w / 10 then
            game.showChoice(game.choices.selected - 1)
        elseif love.mouse.getX() > game.window.w * 0.9 then
            game.showChoice(game.choices.selected + 1)
        else
            game.selectChoice()
        end
    end
end

function love.resize(w, h)
    -- in cases the window was resized, we need to reload the font and such
    game.window.w = w
    game.window.h = h
    scale = w / 256
    game.reloadFont()
end

---------------------------game routines

function game.reloadFont()
    -- load the correct font
    if love.filesystem.getInfo(game.path .. "/default.ttf") then
        game.font = love.graphics.newFont(game.path .. "/default.ttf", scale * 12)
    else
        game.font = love.graphics.newFont("default.ttf", scale * 12)
    end
    if (game.drawableChoiceBuffer ~= nil) then
        game.drawableChoiceBuffer:setFont(game.font)
    end
    if (game.drawableTextBuffer ~= nil) then
        game.drawableTextBuffer:setFont(game.font)
    end
end

function game.enableChoiceMode()
    -- set the text to be drawn:
    game.showChoice(1)
    state = "choice"
    -- show the mose:
    love.mouse.setVisible(true)
end

function game.showChoice(num)
    game.choices.selected = ((num - 1) % game.choices.n) + 1
    print("new selection: " .. game.choices.n)
    game.drawableChoiceBuffer:setf(game.choices[game.choices.selected].desc, game.window.w * 0.8, "center")
end

function game.selectChoice()
    state = "game"
    tmp = game.choices[game.choices.selected]
    love.mouse.setVisible(false)
    print("maya")
    game.choices.func(tmp.args)
end

---------------------------VNDS
functions = {}
function functions.bgload(args)
    spacepos = string.find(args, " ")
    if spacepos then
        file = string.sub(args, 1, spacepos - 1)
        fade = string.sub(args, spacepos + 1)
    else
        file = args
        fade = "16"
    end
    game.bg.file = file
    --old
    --game.bg.oldImage = game.bg.image
    --game.bg.image = love.graphics.newImage(foldername .. "/background/" .. game.bg.file)
    --
    --new
    -- keep the old image for the dade
    love.graphics.setCanvas(game.oldScreen)
    love.graphics.draw(game.screen, 0, 0)
    -- and set up a new screen
    love.graphics.setCanvas(game.screen)
    love.graphics.draw(love.graphics.newImage(foldername .. "/background/" .. game.bg.file), 0, 0)
    love.graphics.setCanvas()
    game.fade = { from = love.timer.getTime(), duration = (fade / 60.0) }
    --
    --functions.delay(fade)
end

function functions.setimg(args)
    file, x, y = args:match("^(%S+)%s+(%S+)%s+(%S+)$")
    x = tonumber(x)
    y = tonumber(y)
    print("file: " .. file .. ", x: " .. x .. ", y: " .. y)
    game.spriteStack.n = game.spriteStack.n + 1
    image = love.graphics.newImage(foldername .. "/foreground/" .. file)
    game.spriteStack[game.spriteStack.n] = {
        --old
        image = image,
        --
        path = file,
        x = x,
        y = y,
    }
    --new
    love.graphics.setCanvas(game.screen)
    love.graphics.draw(image, x, y)
    love.graphics.setCanvas()
    --
end

function functions.sound(args)
    file, times = args:match("^(%S+)%s+(%S+)$")
    -- if no time was specified, it means we only need to play it once
    if file == nil then file = args end
    if times == nil then
        times = 1
    end

    -- clear the sounds if needed
    if file == "~" then
        i = 1
        while i <= game.sounds.n do
            game.sounds[i].source:stop()
            game.sounds[i] = nil
            i = i + 1
        end
        game.sounds.n = 0
        return
    end


    print("sound: " .. foldername .. "/sound/" .. file .. " playing " .. times .. " times")

    -- load sound effect
    s = love.audio.newSource(foldername .. "/sound/" .. file, "static")
    if s == nil then
        print("ERROR: undefined sound " .. file)
        return
    end
    game.sounds[game.sounds.n + 1] = {}
    game.sounds[game.sounds.n + 1].source = s
    game.sounds[game.sounds.n + 1].times = times - 1
    print("b")
    game.sounds.n = game.sounds.n + 1

    -- play sound effect
    s = game.sounds[game.sounds.n].source
    print("s:" .. tostring(s))
    s:play()
    print("c")
end

function functions.music(args)
    print(args)
    -- stop previous music
    if game.bgm then game.bgm:stop() end
    game.bgm = nil

    -- play new music if required
    if args ~= "~" then
        print(foldername .. "/sound/" .. args)
        game.bgm = love.audio.newSource(foldername .. "/sound/" .. args, "stream")
        print("b")
        game.bgm:play()
        print("c")
    end
end

function functions.text(args)
    -- add new text to the game

    --parse the first character to know how to act
    c = string.sub(args, 1, 1)
    text = args

    -- if a special character was entered, trim it
    if c == "~" or c == "!" or c == "@" then
        text = string.sub(args, 2)
    end

    -- if the special character allows text, add that text to the buffer
    if c ~= "~" and c ~= "!" then
        game.textBuffer = game.textBuffer .. text
    end

    -- render the text
    game.drawableTextBuffer:setf(text, game.window.w - 20, "left")

    -- if we need to wait for user input, then tel the game and halt the caroutine
    if c ~= "~" and c ~= "@" then
        game.waitingForInput = true
        coroutine.yield()
    end

    -- add a newline for later
    game.textBuffer = game.textBuffer .. "\n"
end

function functions.delay(args)
    -- tell the game loop to rest for a while

    -- converrt args to an integer
    wait = tonumber(args)

    -- get current time
    now = love.timer.getTime()

    game.waitUntil = now + (wait / 60)
    game.waitingForInput = false

    --debugging
    print("waiting from " .. now .. " to " .. game.waitUntil)
    a, b = coroutine.running()
    print("current " .. tostring(a) .. ". is it the main one? " .. tostring(b))
    print("we need to stop " .. tostring(vnds.interpreterRoutine))

    coroutine.yield()
end

function functions.choice(args)
    -- parse args
    print(args)
    game.choices = { n = 0 }
    key, rest = args:gmatch("([^|]+)|(.*)")()
    nrest = rest
    while key ~= nil do
        print(key)
        rest = nrest
        game.choices.n = game.choices.n + 1
        game.choices[game.choices.n] = { desc = key, args = { game.choices.n } }
        key, nrest = rest:gmatch("([^|]+)|(.*)")()
    end

    print(rest)
    game.choices.n = game.choices.n + 1
    game.choices[game.choices.n] = { desc = rest, args = { game.choices.n } }
    print(game.choices.n)

    -- create a function that gets called when a choice is selected
    local function temp(args)
        print("mayb")
        coroutine.resume(vnds.interpreterRoutine, args[1])
    end

    --set the finction as the callback and yield
    game.choices.func = temp
    game.enableChoiceMode()
    a = coroutine.yield()
    print(a)
    -- hacky but why not
    vnds.functions.setvar("selected = " .. tostring(a))
    print("selected: " .. tostring(a))
end
