if not _G.EPGPBL_ChatSend then
  local queue = {}
  local frame = CreateFrame("Frame")
  local lastAttempt = -1000000
  local minInterval = 0.85
  local sentCount = 0
  local errorCount = 0
  local lastError

  local function Warn(message)
    if DEFAULT_CHAT_FRAME then
      DEFAULT_CHAT_FRAME:AddMessage("|cffff8844EPGP/EProll чат:|r " .. tostring(message))
    end
  end

  local function Attempt(entry)
    lastAttempt = GetTime()
    local ok, err = pcall(_G.SendChatMessage,
      entry.text, entry.channel, entry.language, entry.target)
    if ok then
      sentCount = sentCount + 1
    else
      errorCount = errorCount + 1
      lastError = tostring(err)
      entry.attempts = entry.attempts + 1
      if entry.attempts < 3 then
        table.insert(queue, 1, entry)
      else
        Warn("Не удалось передать сообщение клиенту (3 попытки): " .. lastError)
      end
    end
    return ok
  end

  local function Flush()
    if #queue == 0 then
      frame:Hide()
      return
    end
    if GetTime() - lastAttempt < minInterval then return end
    Attempt(table.remove(queue, 1))
    if #queue == 0 then frame:Hide() end
  end

  frame:SetScript("OnUpdate", Flush)
  frame:Hide()

  _G.EPGPBL_ChatSend = function(text, channel, language, target, urgent)
    if type(text) ~= "string" or #text == 0 or
       type(channel) ~= "string" or #channel == 0 then
      Warn("Некорректное сообщение или канал.")
      return false
    end
    if #text > 255 then
      local plain = text:gsub("|c%x%x%x%x%x%x%x%x", "")
      plain = plain:gsub("|r", "")
      plain = plain:gsub("|H.-|h(.-)|h", "%1")
      plain = plain:gsub("|T.-|t", "")
      if #plain > 255 then
        local chunks = {}
        local part = ""
        for word in string.gmatch(plain, "%S+") do
          while #word > 0 do
            local candidate = part == "" and word or (part .. " " .. word)
            if #candidate <= 250 then
              part = candidate
              word = ""
            elseif part ~= "" then
              chunks[#chunks + 1] = part
              part = ""
            else
              local cut = math.min(#word, 250)
              while cut > 1 do
                local following = string.byte(word, cut + 1)
                if not following or following < 128 or following > 191 then break end
                cut = cut - 1
              end
              chunks[#chunks + 1] = string.sub(word, 1, cut)
              word = string.sub(word, cut + 1)
            end
          end
        end
        if part ~= "" then chunks[#chunks + 1] = part end
        local success = true
        for i = 1, #chunks do
          if not _G.EPGPBL_ChatSend(chunks[i], channel, language, target, urgent) then
            success = false
          end
        end
        return success
      end
      text = plain
    end
    local entry = {
      text = text,
      channel = channel,
      language = language,
      target = target,
      attempts = 0,
      urgent = urgent and true or false,
    }
    if #queue == 0 and GetTime() - lastAttempt >= minInterval then
      local ok = Attempt(entry)
      if #queue > 0 then frame:Show() end
      return ok
    end
    if urgent then
      local position = 1
      while queue[position] and queue[position].urgent do
        position = position + 1
      end
      table.insert(queue, position, entry)
    else
      table.insert(queue, entry)
    end
    frame:Show()
    return true
  end

  _G.EPGPBL_ChatStatus = function()
    return #queue, sentCount, errorCount, lastError, lastAttempt
  end

  SLASH_EPGPBLCHAT1 = "/epgpchat"
  SlashCmdList.EPGPBLCHAT = function(command)
    local pending, sent, errors, last = _G.EPGPBL_ChatStatus()
    if command == "test" then
      if IsInGuild() then
        _G.EPGPBL_ChatSend("EPGP: тест отправки сообщений", "GUILD", nil, nil, true)
        Warn("Тестовое сообщение передано в очередь GUILD.")
      else
        Warn("Для проверки GUILD необходимо быть в гильдии.")
      end
      return
    end
    Warn("Ожидают: " .. pending .. ", переданы клиенту: " .. sent ..
      ", Lua-ошибки отправки: " .. errors ..
      (last and (", последняя: " .. last) or ""))
  end
end
