-- MK Board Extensions Installer, by CSR with MK.
-- Moosa Khan, founder and developer.
-- Sana Khan, the heart behind MK Board.
-- Enjoy voice typing with MK Board!
require "import"
import "android.net.Uri"
import "java.io.File"
import "java.io.BufferedReader"
import "java.io.FileInputStream"
import "java.io.FileOutputStream"
import "java.io.InputStreamReader"
import "java.io.OutputStreamWriter"
import "java.lang.System"
import "org.json.JSONObject"

local CURRENT_VERSION = "1.2"
local NAME = "MK Board Extensions Installer"
local MK_BOARD = "com.csrwithmk.mkboard"
local STORE_PAGE = "https://play.google.com/store/apps/details?id=" .. MK_BOARD
local ADDRESSES = {
    "https://raw.githubusercontent.com/csrwithmk/mk-board/main/extensions/",
    "https://csrwithmk.github.io/mk-board/extensions/",
}
local LIST = "list.json"
local PLUGINS = "/storage/emulated/0/解说/Plugins/"
local AGAIN_MS = 700
local LIST_WAIT_MS = 12000
local FILE_WAIT_MS = 40000
local SHOW_WAIT_MS = 1500
local TALK_MS = 3000

local VOICE_TYPING = [==[
-- @NAME@, by CSR with MK.
-- Moosa Khan, founder and developer.
-- Sana Khan, the heart behind MK Board.
-- Enjoy voice typing with MK Board!
require "import"
import "android.net.Uri"
import "android.os.Bundle"
import "java.lang.System"

local CURRENT_VERSION = "@VERSION@"
local LANGUAGE = "@LANGUAGE@"
local MK_BOARD = "com.csrwithmk.mkboard"
local ADDRESS = "com.csrwithmk.mkboard.voice"
local STORE_PAGE = "https://play.google.com/store/apps/details?id=" .. MK_BOARD
local AGAIN_MS = 700
local ASK_MS = 200
local MOST_ASKS = 30
local DAY_MS = 24 * 60 * 60 * 1000

local LANGUAGES = {
    { code = "urdu", name = "Urdu", shown = "Urdu   اردو" },
    { code = "english", name = "English", shown = "English" },
    { code = "hindi", name = "Hindi", shown = "Hindi   हिन्दी" },
    { code = "roman_urdu", name = "Roman Urdu", shown = "Roman Urdu" },
}

local WORDS = {
    started = "",
    stopped = "",
    changing = "",
    no_text_box = "No text box found",
    service_off = "Turn on MK Board in Accessibility settings",
    password = "Voice typing does not work in password boxes",
    locked = "Unlock your phone first",
    mic_permission = "Allow the microphone for MK Board",
    language_off = "Turn on this language in MK Board settings",
    not_allowed = "MK Board does not allow this app",
    update = "Please update MK Board",
    failed = "Voice typing could not start. Please try again",
}
local NO_ANSWER = "MK Board did not answer. Please try again"

local function say(text)
    if text ~= nil and text ~= "" then service.speak(text) end
end

local now = tonumber(tostring(System.currentTimeMillis())) or 0
local runs = _G.mkBoardVoiceRuns or { at = {}, number = 0 }
_G.mkBoardVoiceRuns = runs
local since = now - (runs.at[LANGUAGE] or 0)
if since >= 0 and since < AGAIN_MS then return end
runs.at[LANGUAGE] = now
runs.number = runs.number + 1
local this_run = runs.number

local function choices()
    return service.getSharedPreferences("mk_board_voice_typing", 0)
end

local function recall(name)
    local worked, value = pcall(function() return choices().getString(name, "") end)
    return worked and value ~= nil and tostring(value) or ""
end

local function remember(name, value)
    pcall(function() choices().edit().putString(name, value).apply() end)
end

local function languageOf(code)
    for _, one in ipairs(LANGUAGES) do
        if one.code == code then return one end
    end
    return nil
end

local function isQuietToday()
    local later = tonumber(recall("later_at"))
    return later ~= nil and now >= later and now - later < DAY_MS
end

local function closeDialog()
    local open = runs.dialog
    runs.dialog = nil
    if open ~= nil then pcall(function() open.dismiss() end) end
end

local function drawDialog(title, message, rows, goBack)
    import "android.graphics.Color"
    import "android.graphics.drawable.ColorDrawable"
    import "android.graphics.drawable.GradientDrawable"
    import "android.view.Gravity"
    import "android.view.View"
    import "android.widget.Button"
    import "android.widget.LinearLayout"
    import "android.widget.ScrollView"
    import "android.widget.TextView"
    import "com.androlua.*"

    local screen = service.getResources()
    local density = screen.getDisplayMetrics().density
    local isDark = math.floor(screen.getConfiguration().uiMode / 16) % 4 == 2
    local function dp(size) return math.floor(size * density + 0.5) end
    local function color(light, dark) return Color.parseColor(isDark and dark or light) end
    local green = color("#0B5D43", "#8FD5B4")
    local on_green = color("#FFFFFF", "#00382A")
    local card = color("#FFFFFF", "#17211C")
    local soft = color("#E3F1EA", "#26352D")
    local ink = color("#15201A", "#EAF3EE")
    local quiet_ink = color("#45534B", "#BACAC1")

    local function shape(fill, radius, edge)
        local drawing = GradientDrawable()
        drawing.setColor(fill)
        drawing.setCornerRadius(dp(radius))
        if edge ~= nil then drawing.setStroke(dp(1), edge) end
        return drawing
    end

    local dialog = LuaDialog(this or service)
    local box = LinearLayout(service)
    box.setOrientation(1)
    box.setPadding(dp(24), dp(24), dp(24), dp(24))
    local function gap(size) box.addView(View(service), -1, dp(size)) end

    local badge = TextView(service)
    badge.setText("MK")
    badge.setTextSize(18)
    badge.setTextColor(on_green)
    badge.setGravity(Gravity.CENTER)
    badge.setBackground(shape(green, 28))
    badge.setImportantForAccessibility(2)
    box.addView(badge, dp(56), dp(56))
    gap(16)

    local heading = TextView(service)
    heading.setText(title)
    heading.setTextSize(22)
    heading.setTextColor(ink)
    pcall(function() heading.getPaint().setFakeBoldText(true) end)
    pcall(function() heading.setAccessibilityHeading(true) end)
    heading.setFocusable(true)
    box.addView(heading, -1, -2)
    gap(8)

    local words = TextView(service)
    words.setText(message)
    words.setTextSize(16)
    words.setTextColor(quiet_ink)
    box.addView(words, -1, -2)
    gap(20)

    for place, row in ipairs(rows) do
        if place > 1 then gap(12) end
        local button = Button(service)
        button.setText(row.text)
        button.setAllCaps(false)
        button.setTextSize(18)
        button.setTextColor(row.filled and on_green or ink)
        button.setGravity(Gravity.CENTER)
        button.setMinHeight(dp(56))
        button.setPadding(dp(16), dp(12), dp(16), dp(12))
        button.setBackground(shape(row.filled and green or soft, 28))
        button.setContentDescription(row.spoken or row.text)
        button.setOnClickListener(luajava.createProxy("android.view.View$OnClickListener", {
            onClick = function()
                closeDialog()
                row.action()
            end,
        }))
        box.addView(button, -1, -2)
    end

    local scroll = ScrollView(service)
    scroll.setBackground(shape(card, 28, soft))
    scroll.addView(box)
    dialog.setView(scroll)
    dialog.setOnCancelListener(luajava.createProxy("android.content.DialogInterface$OnCancelListener", {
        onCancel = function()
            runs.dialog = nil
            goBack()
        end,
    }))
    pcall(function()
        dialog.getWindow().setBackgroundDrawable(ColorDrawable(0))
        dialog.getWindow().setTitle("MK Board")
    end)
    dialog.show()
    runs.dialog = dialog
    task(300, function()
        if runs.dialog == dialog then pcall(function() heading.performAccessibilityAction(64, nil) end) end
    end)
end

local function showDialog(title, message, rows, goBack)
    closeDialog()
    local worked = pcall(drawDialog, title, message, rows, goBack or function() end)
    if not worked then
        closeDialog()
        say(title .. ". " .. message)
    end
    return worked
end

local function open(intent)
    intent.addFlags(268435456)
    service.startActivity(intent)
end

local function openStore()
    import "android.content.Intent"
    local inStore = pcall(function()
        local intent = Intent("android.intent.action.VIEW", Uri.parse(STORE_PAGE))
        intent.setPackage("com.android.vending")
        open(intent)
    end)
    if inStore then return end
    local inBrowser = pcall(function() open(Intent("android.intent.action.VIEW", Uri.parse(STORE_PAGE))) end)
    if not inBrowser then say("Google Play could not be opened") end
end

local function openAccessibility()
    import "android.content.Intent"
    if not pcall(function() open(Intent("android.settings.ACCESSIBILITY_SETTINGS")) end) then say(WORDS.service_off) end
end

local function openBoard()
    if not pcall(function() open(service.getPackageManager().getLaunchIntentForPackage(MK_BOARD)) end) then say("Open MK Board") end
end

local function nothing() end

local function showInstall()
    showDialog("MK Board is not installed", "This extension needs the MK Board keyboard. Install it free from Google Play, then run this extension again.", {
        { text = "Install from Google Play", filled = true, action = openStore },
        { text = "Close", action = nothing },
    })
end

local function showServiceOff(own)
    if own ~= "" then
        showDialog("One more step in MK Board", own, {
            { text = "Open MK Board", filled = true, action = openBoard },
            { text = "Close", action = nothing },
        })
        return
    end
    showDialog("Turn on MK Board", "Voice typing needs MK Board to be on in your phone's Accessibility settings. Find MK Board there and turn it on.", {
        { text = "Open Accessibility settings", filled = true, action = openAccessibility },
        { text = "Close", action = nothing },
    })
end

local function showLanguages(message)
    local chosen = recall("language")
    local rows = {}
    for _, one in ipairs(LANGUAGES) do
        local isChosen = one.code == chosen
        rows[#rows + 1] = {
            text = isChosen and "✓  " .. one.shown or one.shown,
            spoken = isChosen and one.name .. ", selected" or one.name,
            filled = isChosen,
            action = function()
                remember("language", one.code)
                say(one.name .. " selected")
            end,
        }
    end
    showDialog("Choose a language", message or "MK Board will listen in this language when you are in a text box.", rows)
end

local function showUpdate(afterwards)
    local function later()
        remember("later_at", string.format("%.0f", now))
        afterwards()
    end
    showDialog("Update MK Board", "A new version of MK Board is ready on Google Play.", {
        { text = "Update", filled = true, action = openStore },
        { text = "Later", action = later },
    }, later)
end

local function textOf(bundle, name)
    local value = bundle.getString(name)
    if value == nil then return "" end
    return tostring(value)
end

local function ring(method, word)
    return service.getContentResolver().call(Uri.parse("content://" .. ADDRESS), method, word, Bundle())
end

local function hasDoor()
    return service.getPackageManager().resolveContentProvider(ADDRESS, 0) ~= nil
end

local function tellNoDoor()
    local found, problem = pcall(function()
        if service.getPackageManager().getPackageInfo(MK_BOARD, 0) == nil then error("NameNotFound") end
    end)
    if found then
        say(WORDS.update)
    elseif tostring(problem):find("NameNotFound") then
        showInstall()
    else
        say(NO_ANSWER)
    end
end

local function tellNoTextBox(own, hasUpdate)
    local afterwards = LANGUAGE == "choose" and showLanguages or nothing
    if hasUpdate and not isQuietToday() then
        showUpdate(function() afterwards() end)
    elseif LANGUAGE == "choose" then
        showLanguages()
    else
        say(own ~= "" and own or WORDS.no_text_box)
    end
end

local answered

local function ask(method, word, asks)
    local worked, answer = pcall(ring, method, word)
    if not worked then
        say(tostring(answer):find("SecurityException") and WORDS.not_allowed or NO_ANSWER)
    elseif answer == nil then
        say(NO_ANSWER)
    else
        answered(answer, asks)
    end
end

answered = function(answer, asks)
    local reply = textOf(answer, "reply")
    if reply == "wait" then
        if asks >= MOST_ASKS then return say(NO_ANSWER) end
        local ticket = textOf(answer, "ticket")
        task(ASK_MS, function()
            if runs.number == this_run then ask("status", ticket, asks + 1) end
        end)
        return
    end
    local own = textOf(answer, "say")
    if reply == "no_text_box" then return tellNoTextBox(own, textOf(answer, "update_ready") == "yes") end
    if reply == "service_off" then return showServiceOff(own) end
    if reply == "language_off" and LANGUAGE == "choose" then
        return showLanguages((own ~= "" and own or WORDS.language_off) .. ". Choose another language, or turn it on in MK Board.")
    end
    if own ~= "" then return say(own) end
    say(WORDS[reply] or WORDS.failed)
end

closeDialog()
local looked, door = pcall(hasDoor)
if not (looked and door) then
    tellNoDoor()
elseif LANGUAGE ~= "choose" then
    ask("toggle", LANGUAGE, 0)
else
    local chosen = languageOf(recall("language"))
    if chosen == nil then showLanguages() else ask("toggle", chosen.code, 0) end
end
]==]
local INSIDE = {
    { name = "Urdu MK Board Voice Typing", version = "2.3", language = "urdu" },
    { name = "English MK Board Voice Typing", version = "2.3", language = "english" },
    { name = "Hindi MK Board Voice Typing", version = "2.3", language = "hindi" },
    { name = "Roman Urdu MK Board Voice Typing", version = "2.3", language = "roman_urdu" },
    { name = "MK Board Voice Typing", version = "2.3", language = "choose" },
}

local function say(text)
    if text ~= nil and text ~= "" then service.speak(text) end
end

local function clock()
    return tonumber(tostring(System.currentTimeMillis())) or 0
end

local now = clock()
local runs = _G.mkBoardInstallerRuns or { at = 0, number = 0 }
_G.mkBoardInstallerRuns = runs
if now >= runs.at and now - runs.at < AGAIN_MS then return end
runs.at = now
if runs.installing then
    if now >= runs.installing and now - runs.installing < 2 * FILE_WAIT_MS + 5000 then
        say("The installer is already working. Please wait")
        return
    end
    runs.installing = nil
end
runs.number = runs.number + 1
local this_run = runs.number

local function isCurrent() return runs.number == this_run end

local function isNewer(one, other)
    local a, b = {}, {}
    for part in tostring(one):gmatch("%d+") do a[#a + 1] = tonumber(part) end
    for part in tostring(other):gmatch("%d+") do b[#b + 1] = tonumber(part) end
    for place = 1, math.max(#a, #b) do
        local x, y = a[place] or 0, b[place] or 0
        if x ~= y then return x > y end
    end
    return false
end

local function tidy(text)
    text = tostring(text):gsub("^\239\187\191", ""):gsub("\r\n", "\n"):gsub("%s+$", "")
    return text .. "\n"
end

local function checkOf(text)
    local a, b = 1, 0
    for place = 1, #text do
        a = (a + text:byte(place)) % 65521
        b = (b + a) % 65521
    end
    return b * 65536 + a
end

local function versionIn(text)
    return text:match('CURRENT_VERSION%s*=%s*"([%d%.]+)"')
end

local function isComplete(text)
    local worked, program = pcall(load, text, "=check", "t")
    return worked and program ~= nil
end

local function isWhole(text, item)
    return checkOf(text) == tonumber(item.check) and versionIn(text) == item.version and isComplete(text)
end

local function read(path)
    local text
    pcall(function()
        local file = File(path)
        if not file.exists() then return end
        local reader = BufferedReader(InputStreamReader(FileInputStream(file), "UTF-8"))
        local lines = {}
        local line = reader.readLine()
        while line ~= nil do
            lines[#lines + 1] = tostring(line)
            line = reader.readLine()
        end
        reader.close()
        text = tidy(table.concat(lines, "\n"))
    end)
    return text
end

local function save(folder, text)
    local path = folder .. "/main.lua"
    pcall(function() File(folder).mkdirs() end)
    local written = pcall(function()
        local writer = OutputStreamWriter(FileOutputStream(File(path .. ".new")), "UTF-8")
        writer.write(text)
        writer.close()
    end)
    if not written or read(path .. ".new") ~= text then
        pcall(function() File(path .. ".new").delete() end)
        return false
    end
    pcall(function() File(path .. ".new").renameTo(File(path)) end)
    if read(path) == text then return true end
    pcall(function()
        File(path .. ".old").delete()
        File(path).renameTo(File(path .. ".old"))
        File(path .. ".new").renameTo(File(path))
    end)
    local saved = read(path) == text
    pcall(function()
        if not saved and File(path .. ".old").exists() then
            File(path).delete()
            File(path .. ".old").renameTo(File(path))
        end
        File(path .. ".old").delete()
        File(path .. ".new").delete()
    end)
    return saved
end

local function folderOf(item) return PLUGINS .. item.name end

local function stateOf(item)
    local text = read(folderOf(item) .. "/main.lua")
    if text == nil then return "missing" end
    local version = versionIn(text)
    if version == nil or isNewer(item.version, version) or not isComplete(text) then return "old" end
    return "ready"
end

local function fetch(file, wait, fits, done, place)
    place = place or 1
    if ADDRESSES[place] == nil then return done(nil) end
    local finished = false
    local function finish(text)
        if finished or not isCurrent() then return end
        finished = true
        if text ~= nil and fits(text) then return done(text) end
        fetch(file, wait, fits, done, place + 1)
    end
    local started = pcall(function()
        luajava.bindClass("com.androlua.Http").get(ADDRESSES[place] .. file, function(code, content)
            finish(tonumber(tostring(code)) == 200 and content ~= nil and tidy(content) or nil)
        end)
    end)
    if not started then return finish(nil) end
    task(wait, function() finish(nil) end)
end

local function plain(part, name, most)
    local text = tostring(part.optString(name, "")):gsub("%c", " ")
    return #text <= most and text or ""
end

local function itemFrom(part)
    local item = {
        name = tostring(part.optString("name", "")),
        version = tostring(part.optString("version", "")),
        file = tostring(part.optString("file", "")),
        check = tostring(part.optString("check", "")),
        news = plain(part, "news", 400),
    }
    local isGood = item.name:match("^%w[%w %-]*%w$") and #item.name <= 80
        and item.version:match("^%d[%d%.]*$")
        and item.file:match("^%w[%w%-%.]*%.lua$")
        and item.check:match("^%d+$")
    return isGood and item or nil
end

local function readList(text)
    local list
    pcall(function()
        local all = JSONObject(text)
        local parts = all.getJSONArray("extensions")
        local found = { installer = itemFrom(all.getJSONObject("installer")), extensions = {}, notice = plain(all, "notice", 600) }
        for place = 0, parts.length() - 1 do
            local item = itemFrom(parts.getJSONObject(place))
            if item == nil then return end
            found.extensions[#found.extensions + 1] = item
        end
        if found.installer ~= nil and #found.extensions > 0 then list = found end
    end)
    return list
end

local function insideText(name)
    for _, one in ipairs(INSIDE) do
        if one.name == name then
            return tidy((VOICE_TYPING:gsub("@(%u+)@", {
                NAME = one.name, VERSION = one.version, LANGUAGE = one.language,
            })))
        end
    end
    return nil
end

local function insideList()
    local list = { extensions = {} }
    for place, one in ipairs(INSIDE) do
        list.extensions[place] = { name = one.name, version = one.version }
    end
    return list
end

local function closeDialog()
    local open = runs.dialog
    runs.dialog = nil
    runs.words = nil
    if open ~= nil then pcall(function() open.dismiss() end) end
end

local function drawDialog(title, message, rows, goBack, cards, busy)
    import "android.graphics.Color"
    import "android.graphics.drawable.ColorDrawable"
    import "android.graphics.drawable.GradientDrawable"
    import "android.view.Gravity"
    import "android.view.View"
    import "android.widget.Button"
    import "android.widget.LinearLayout"
    import "android.widget.ProgressBar"
    import "android.widget.ScrollView"
    import "android.widget.TextView"
    import "com.androlua.*"

    local screen = service.getResources()
    local density = screen.getDisplayMetrics().density
    local isDark = math.floor(screen.getConfiguration().uiMode / 16) % 4 == 2
    local function dp(size) return math.floor(size * density + 0.5) end
    local function color(light, dark) return Color.parseColor(isDark and dark or light) end
    local green = color("#0B5D43", "#8FD5B4")
    local on_green = color("#FFFFFF", "#00382A")
    local card = color("#FFFFFF", "#17211C")
    local soft = color("#E3F1EA", "#26352D")
    local ink = color("#15201A", "#EAF3EE")
    local quiet_ink = color("#45534B", "#BACAC1")

    local function shape(fill, radius, edge)
        local drawing = GradientDrawable()
        drawing.setColor(fill)
        drawing.setCornerRadius(dp(radius))
        if edge ~= nil then drawing.setStroke(dp(1), edge) end
        return drawing
    end

    local dialog = LuaDialog(this or service)
    local box = LinearLayout(service)
    box.setOrientation(1)
    box.setPadding(dp(24), dp(24), dp(24), dp(24))
    local function gap(size) box.addView(View(service), -1, dp(size)) end

    local badge = TextView(service)
    badge.setText("MK")
    badge.setTextSize(18)
    badge.setTextColor(on_green)
    badge.setGravity(Gravity.CENTER)
    badge.setBackground(shape(green, 28))
    badge.setImportantForAccessibility(2)
    box.addView(badge, dp(56), dp(56))
    gap(16)

    local heading = TextView(service)
    heading.setText(title)
    heading.setTextSize(22)
    heading.setTextColor(ink)
    pcall(function() heading.getPaint().setFakeBoldText(true) end)
    pcall(function() heading.setAccessibilityHeading(true) end)
    heading.setFocusable(true)
    box.addView(heading, -1, -2)
    gap(8)

    if busy then
        pcall(function()
            import "android.content.res.ColorStateList"
            local circle = ProgressBar(service)
            circle.setIndeterminateTintList(ColorStateList.valueOf(green))
            circle.setImportantForAccessibility(2)
            gap(8)
            box.addView(circle, dp(40), dp(40))
            gap(12)
        end)
    end

    local words = TextView(service)
    words.setText(message)
    words.setTextSize(16)
    words.setTextColor(quiet_ink)
    box.addView(words, -1, -2)
    gap(20)

    for place, row in ipairs(rows) do
        if place > 1 then gap(12) end
        local button = Button(service)
        button.setText(row.text)
        button.setAllCaps(false)
        button.setTextSize(18)
        button.setTextColor(row.filled and on_green or ink)
        button.setGravity(Gravity.CENTER)
        button.setMinHeight(dp(56))
        button.setPadding(dp(16), dp(12), dp(16), dp(12))
        button.setBackground(shape(row.filled and green or soft, 28))
        button.setContentDescription(row.text)
        button.setOnClickListener(luajava.createProxy("android.view.View$OnClickListener", {
            onClick = function()
                closeDialog()
                row.action()
            end,
        }))
        box.addView(button, -1, -2)
    end

    if cards ~= nil then
        gap(24)
        local list_heading = TextView(service)
        list_heading.setText("Extensions")
        list_heading.setTextSize(16)
        list_heading.setTextColor(ink)
        pcall(function() list_heading.getPaint().setFakeBoldText(true) end)
        pcall(function() list_heading.setAccessibilityHeading(true) end)
        box.addView(list_heading, -1, -2)
        for _, one in ipairs(cards) do
            gap(8)
            local item = LinearLayout(service)
            item.setOrientation(1)
            item.setPadding(dp(16), dp(10), dp(16), dp(10))
            item.setBackground(shape(soft, 16))
            local function line(text, size, tint)
                local view = TextView(service)
                view.setText(text)
                view.setTextSize(size)
                view.setTextColor(tint)
                view.setImportantForAccessibility(2)
                item.addView(view, -1, -2)
            end
            line(one.name, 16, ink)
            line((one.good and "✓  " or "") .. one.state, 14, one.good and green or quiet_ink)
            local spoken = one.name .. ", " .. one.state
            if one.news ~= nil and one.news ~= "" then
                line("What's new: " .. one.news, 14, quiet_ink)
                spoken = spoken .. ". What's new: " .. one.news
            end
            item.setFocusable(true)
            item.setContentDescription(spoken)
            box.addView(item, -1, -2)
        end
    end

    local scroll = ScrollView(service)
    scroll.setBackground(shape(card, 28, soft))
    scroll.addView(box)
    dialog.setView(scroll)
    dialog.setOnCancelListener(luajava.createProxy("android.content.DialogInterface$OnCancelListener", {
        onCancel = function()
            runs.dialog = nil
            runs.words = nil
            goBack()
        end,
    }))
    pcall(function()
        dialog.getWindow().setBackgroundDrawable(ColorDrawable(0))
        dialog.getWindow().setTitle("MK Board")
    end)
    dialog.show()
    runs.dialog = dialog
    runs.words = words
    task(300, function()
        if runs.dialog == dialog then pcall(function() heading.performAccessibilityAction(64, nil) end) end
    end)
end

local function showDialog(title, message, rows, goBack, cards, busy)
    closeDialog()
    local worked = pcall(drawDialog, title, message, rows, goBack or function() end, cards, busy)
    if not worked then
        closeDialog()
        say(title .. ". " .. message)
    end
    return worked
end

local function nothing() end

local function openStore()
    import "android.content.Intent"
    local function open(intent)
        intent.addFlags(268435456)
        service.startActivity(intent)
    end
    local inStore = pcall(function()
        local intent = Intent("android.intent.action.VIEW", Uri.parse(STORE_PAGE))
        intent.setPackage("com.android.vending")
        open(intent)
    end)
    if inStore then return end
    local inBrowser = pcall(function() open(Intent("android.intent.action.VIEW", Uri.parse(STORE_PAGE))) end)
    if not inBrowser then say("Google Play could not be opened") end
end

local function hasBoard()
    local worked, found = pcall(function()
        return service.getPackageManager().getPackageInfo(MK_BOARD, 0) ~= nil
    end)
    return worked and found
end

local list, is_online = insideList(), false

local function count(number)
    return number == 1 and "1 extension" or string.format("%d extensions", number)
end

local function all()
    local number = #list.extensions
    return number == 1 and "the MK Board extension" or string.format("all %d extensions", number)
end

local STATES = { missing = "Not installed", old = "Update ready", ready = "Up to date" }

local function look()
    local found = { missing = 0, old = 0, ready = 0, cards = {} }
    for place, item in ipairs(list.extensions) do
        local state = stateOf(item)
        found[state] = found[state] + 1
        found.cards[place] = {
            name = item.name,
            state = (state == "ready" and not is_online) and "Installed" or STATES[state],
            good = state == "ready",
            news = state == "old" and item.news or nil,
        }
    end
    return found
end

local installAll

local function storeRow(filled)
    return { text = "Get MK Board from Google Play", filled = filled, action = openStore }
end

local function lastRows()
    local board = hasBoard()
    local rows = {
        { text = "Close", filled = board, action = nothing },
    }
    if not board then table.insert(rows, 1, storeRow(true)) end
    return rows
end

local function showReady()
    local message = "You already have " .. all() .. "."
    message = message .. (is_online and " They are up to date." or " To check for newer versions, run this installer again with internet.")
    showDialog("You are all set", message, lastRows(), nil, look().cards)
end

local function showResult(done)
    runs.installing = nil
    local retry = { text = "Try again", filled = true, action = function() installAll() end }
    local close = { text = "Close", action = nothing }
    local parts = {}
    if done.added > 0 then parts[#parts + 1] = count(done.added) .. " installed." end
    if done.updated > 0 then parts[#parts + 1] = count(done.updated) .. " updated." end
    if done.not_saved > 0 then
        parts[#parts + 1] = count(done.not_saved) .. " could not be saved. Allow your screen reader to use files and storage in the phone's settings, check that the phone has free space, and try again."
    end
    if done.not_loaded > 0 then
        parts[#parts + 1] = count(done.not_loaded) .. " could not be downloaded. Check the internet and try again."
    end
    if done.not_saved + done.not_loaded > 0 then
        parts[#parts + 1] = "Everything you had before is safe."
        return showDialog("Not finished yet", table.concat(parts, " "), { retry, close }, nil, done.cards)
    end
    parts[#parts + 1] = "You now have " .. all() .. "."
    if done.inside > 0 or not is_online then
        parts[#parts + 1] = "Run this installer again with internet to get the newest versions."
    end
    if not hasBoard() then parts[#parts + 1] = "They need the MK Board keyboard." end
    showDialog("Installation complete", table.concat(parts, " "), lastRows(), nil, done.cards)
end

installAll = function()
    local items = list.extensions
    local done = { added = 0, updated = 0, not_loaded = 0, not_saved = 0, inside = 0, cards = {} }
    local stopped, spoken_at = false, 0
    runs.installing = clock()

    local function stop()
        stopped = true
        runs.installing = nil
        say("Stopped. Everything installed so far is safe")
    end

    local function tell(text)
        runs.installing = clock()
        if runs.words == nil then
            showDialog("Installing extensions", text, { { text = "Stop", action = stop } }, stop, nil, true)
        else
            local words = runs.words
            pcall(function() words.setText(text) end)
        end
        if clock() - spoken_at >= TALK_MS then
            spoken_at = clock()
            say(text)
        end
    end

    local function step(place)
        if stopped or not isCurrent() then return end
        local item = items[place]
        if item == nil then return showResult(done) end
        local state = stateOf(item)
        local function goNext(words, good, news)
            done.cards[place] = { name = item.name, state = words, good = good, news = news }
            step(place + 1)
        end
        local function put(text)
            if not save(folderOf(item), text) then
                done.not_saved = done.not_saved + 1
                return goNext("Not saved", false)
            end
            if state == "missing" then
                done.added = done.added + 1
                return goNext("Installed", true)
            end
            done.updated = done.updated + 1
            goNext("Updated", true, item.news)
        end
        if state == "ready" then return goNext(is_online and "Up to date" or "Installed", true) end
        local inside = insideText(item.name)
        if inside ~= nil and not isNewer(item.version, versionIn(inside)) then return put(inside) end
        tell(string.format("Downloading %d of %d: %s", place, #items, item.name))
        fetch(item.file .. "?v=" .. item.version, FILE_WAIT_MS, function(text) return isWhole(text, item) end, function(text)
            if stopped then return end
            if text ~= nil then return put(text) end
            if state == "missing" and inside ~= nil then
                done.inside = done.inside + 1
                return put(inside)
            end
            done.not_loaded = done.not_loaded + 1
            goNext(state == "missing" and "Not downloaded" or "Not updated, the old one still works", false)
        end)
    end

    local found = look()
    if found.missing + found.old == 0 then
        runs.installing = nil
        return showReady()
    end
    step(1)
end

local function showStart()
    local found = look()
    local message
    local action = "Install " .. all()
    if found.missing + found.old == 0 then
        message = "You already have " .. all() .. "." .. (is_online and " They are up to date." or "")
    elseif found.missing == #list.extensions then
        message = "Add " .. all() .. " to your screen reader in one step."
    else
        local parts = {}
        local function add(number, one, many)
            if number > 0 then parts[#parts + 1] = count(number) .. (number == 1 and one or many) end
        end
        add(found.ready, is_online and " is up to date." or " is installed.", is_online and " are up to date." or " are installed.")
        add(found.old, " has an update.", " have an update.")
        add(found.missing, " is not installed yet.", " are not installed yet.")
        message = table.concat(parts, " ")
        if found.missing == 0 then action = "Update " .. count(found.old) end
    end
    if list.notice ~= nil and list.notice ~= "" then message = message .. "\n\n" .. list.notice end
    if not is_online then
        message = message .. " The newest versions could not be checked" .. (found.missing + found.old > 0 and ", so the copies inside this installer are used." or ".")
    end
    message = message .. "\n\nInstaller version " .. CURRENT_VERSION
    local board = hasBoard()
    showDialog(NAME, message, {
        storeRow(not board),
        { text = action, filled = board, action = function() installAll() end },
        { text = "Close", action = nothing },
    }, nil, found.cards)
end

local function ownFolder()
    local places = { PLUGINS .. NAME }
    pcall(function()
        local folder = debug.getinfo(ownFolder or 1, "S").source:match("^@?(/.+)/main%.lua$")
        if folder ~= nil then table.insert(places, 1, folder) end
    end)
    for _, folder in ipairs(places) do
        local text = read(folder .. "/main.lua")
        if text ~= nil and text:sub(1, #NAME + 3) == "-- " .. NAME then return folder end
    end
    return nil
end

local function updateItself(isWaiting, afterwards)
    local item = list.installer
    if item == nil or not isNewer(item.version, CURRENT_VERSION) then return afterwards() end
    fetch(item.file .. "?v=" .. item.version, FILE_WAIT_MS, function(text) return isWhole(text, item) end, function(text)
        if text == nil then return afterwards() end
        local folder = ownFolder()
        if folder ~= nil and runs.installing == nil then save(folder, text) end
        if not isWaiting() then return end
        local program = load(text, "=" .. NAME, "t", _ENV)
        closeDialog()
        runs.at = 0
        say("The installer is now up to date")
        if not pcall(program) then
            runs.number = this_run
            afterwards()
        end
    end)
end

closeDialog()
local is_waiting = true
local function goOn()
    if not is_waiting or not isCurrent() then return end
    is_waiting = false
    showStart()
end
local function giveUp()
    is_waiting = false
    runs.number = runs.number + 1
end

say("Checking for updates")
task(SHOW_WAIT_MS, function()
    if not is_waiting or not isCurrent() then return end
    showDialog("Checking for updates", "This can take a little longer on a slow connection.", {
        { text = "Continue without checking", filled = true, action = goOn },
        { text = "Close", action = giveUp },
    }, giveUp, nil, true)
end)
fetch(LIST .. "?t=" .. string.format("%.0f", math.floor(now / 60000)), LIST_WAIT_MS, function(text) return readList(text) ~= nil end, function(text)
    if text ~= nil and runs.installing == nil then
        list = readList(text)
        is_online = true
    end
    updateItself(function() return is_waiting end, goOn)
end)
