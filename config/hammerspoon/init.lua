local apps = { ["Preview"] = true, ["QuickTime Player"] = true, ["IINA"] = true }

local wf = hs.window.filter.new(function(w)
  local app = w:application()
  return app ~= nil and apps[app:name()] == true
end)

wf:subscribe(hs.window.filter.windowDestroyed, function(_, appName)
  hs.timer.doAfter(0.1, function()
    local app = hs.application.get(appName)
    if app and #app:allWindows() == 0 then
      app:kill()
    end
  end)
end)

hs.execute([[/usr/bin/hidutil property --set '{"HIDKeyRepeat":25000000,"HIDInitialKeyRepeat":150000000}']])

local strafeKeys = {
  [hs.keycodes.map.a] = hs.keycodes.map.o,
  [hs.keycodes.map.d] = hs.keycodes.map.m,
}

McsrStrafeTap = hs.eventtap.new({ hs.eventtap.event.types.keyDown, hs.eventtap.event.types.keyUp }, function(event)
  local to = strafeKeys[event:getKeyCode()]
  if to then
    local chars = event:getCharacters()
    event:setKeyCode(to)
    if chars then
      event:setUnicodeString(chars)
    end
  end
  return false
end)

local function isMcsr(app)
  if app == nil or app:name() ~= "java" then
    return false
  end
  local path = hs.execute("/bin/ps -o comm= -p " .. app:pid())
  return path:find("/PrismLauncher/java/", 1, true) ~= nil
end

local function onFocus(app)
  if isMcsr(app) then
    McsrStrafeTap:start()
  else
    McsrStrafeTap:stop()
  end
end

McsrWatcher = hs.application.watcher.new(function(_, event, app)
  if event == hs.application.watcher.activated then
    onFocus(app)
  end
end):start()

onFocus(hs.application.frontmostApplication())

hs.hotkey.bind({ "alt", "shift" }, "G", function()
  hs.application.launchOrFocus("Ghostty")
end)
