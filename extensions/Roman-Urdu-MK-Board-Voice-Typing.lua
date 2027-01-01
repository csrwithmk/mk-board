-- Roman Urdu MK Board Voice Typing, by CSR with MK.
-- Moosa Khan, founder and developer.
-- Sana Khan, the heart behind MK Board.
-- Enjoy voice typing with MK Board!
require "import"
import "android.net.Uri"
import "android.os.Bundle"
import "java.lang.System"

local CURRENT_VERSION = "2.3"
local LANGUAGE = "roman_urdu"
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
