local mod = EPGP:NewModule("announce")

local Debug = LibStub("LibDebug-1.0")
local L = LibStub("AceLocale-3.0"):GetLocale("EPGP")

local function SendChatMessage(...)
  if _G.EPGPBL_ChatSend then
    return _G.EPGPBL_ChatSend(...)
  end
  return _G.SendChatMessage(...)
end

local function ChatSafeText(text)
  text = tostring(text or "")
  text = text:gsub("|c%x%x%x%x%x%x%x%x", "")
  text = text:gsub("|r", "")
  text = text:gsub("|H.-|h(.-)|h", "%1")
  text = text:gsub("|T.-|t", "")
  text = text:gsub("|A.-|a", "")
  text = text:gsub("|n", " ")
  text = text:gsub("|", "||")
  return text
end

local function SplitAnnouncement(text)
  local prefix = "EPGP:"
  local maxBytes = 250
  local buffer = prefix
  local hasText = false

  local function FlushPart()
    if hasText then
      return buffer
    end
  end

  local chunks = {}
  for word in string.gmatch(text, "%S+") do
    while #word > 0 do
      local candidate = buffer .. " " .. word
      if #candidate <= maxBytes then
        buffer = candidate
        hasText = true
        word = ""
      else
        if hasText then
          chunks[#chunks + 1] = FlushPart()
          buffer = prefix
          hasText = false
        else
          local allowed = maxBytes - #prefix - 1
          local cut = math.min(#word, allowed)
          while cut > 1 do
            local following = string.byte(word, cut + 1)
            if not following or following < 128 or following > 191 then break end
            cut = cut - 1
          end
          chunks[#chunks + 1] = prefix .. " " .. string.sub(word, 1, cut)
          word = string.sub(word, cut + 1)
        end
      end
    end
  end
  if hasText then chunks[#chunks + 1] = buffer end
  return chunks
end

function mod:AnnounceTo(medium, fmt, ...)
  if not medium then return end

  local channel = GetChannelName(self.db.profile.channel or 0)

  if (medium == "RAID" or medium == "GUILD") and not UnitInRaid("player") then
    medium = "GUILD"
  end

  local msg = ChatSafeText(string.format(fmt, ...))
  for _, part in ipairs(SplitAnnouncement(msg)) do
    SendChatMessage(part, medium, nil, channel, self.massUrgent)
  end
end

function mod:Announce(fmt, ...)
  local medium = self.db.profile.medium

  return mod:AnnounceTo(medium, fmt, ...)
end

function mod:EPAward(event_name, name, reason, amount, mass)
  if mass then return end
  mod:Announce(L["% d EP (%s) to %s"], amount, reason, name)
end

function mod:GPAward(event_name, name, reason, amount, mass)
  if mass then return end
  mod:Announce(L["% d GP (%s) to %s"], amount, reason, name)
end

function mod:BankedItem(event_name, name, reason, amount, mass)
  mod:Announce(L["%s to %s"], reason, name)
end

local function MakeCommaSeparated(t)
  local first = true
  local awarded = ""

  for name in pairs(t) do
    if first then
      awarded = name
      first = false
    else
      awarded = awarded..", "..name
    end
  end

  return awarded
end

function mod:MassEPAward(event_name, names, reason, amount,
                         extras_names, extras_reason, extras_amount)
  if next(names) then
    local normal = MakeCommaSeparated(names)
    mod:Announce(L["% d EP (%s) to %s"], amount, reason, normal)
  end

  if extras_names and next(extras_names) then
    local extras = MakeCommaSeparated(extras_names)
    mod:Announce(L["% d EP (%s) to %s"], extras_amount, extras_reason, extras)
  end
end

function mod:MassEPStart(event_name, names, reason, amount,
                         extras_names, extras_reason, extras_amount)
  self.massUrgent = true
  self:MassEPAward(event_name, names, reason, amount,
                   extras_names, extras_reason, extras_amount)
  self.massUrgent = nil
end

function mod:MassGPAward(event_name, names, reason, amount, extras_names, extras_reason, extras_amount)
  local normal = MakeCommaSeparated(names)
  mod:Announce("% d GP (%s) для %s", amount, reason, normal)

  if extras_names then
  local extras = MakeCommaSeparated(extras_names)
  mod:Announce(L["% d EP (%s) to %s"], extras_amount, extras_reason, extras)
  end
end

function mod:Decay(event_name, decay_p)
  self.massUrgent = true
  mod:Announce("Срез EP: 10%% + 150")
  self.massUrgent = nil
end

function mod:StartRecurringAward(event_name, reason, amount, mins)
  local fmt, val = SecondsToTimeAbbrev(mins * 60)
  mod:Announce(L["Start recurring award (%s) %d EP/%s"], reason, amount, fmt:format(val))
end

function mod:ResumeRecurringAward(event_name, reason, amount, mins)
  local fmt, val = SecondsToTimeAbbrev(mins * 60)
  mod:Announce(L["Resume recurring award (%s) %d EP/%s"], reason, amount, fmt:format(val))
end

function mod:StopRecurringAward(event_name)
  mod:Announce(L["Stop recurring award"])
end

function mod:EPGPReset(event_name)
  mod:Announce(L["EP/GP are reset"])
end

mod.dbDefaults = {
  profile = {
    enabled = true,
    medium = "GUILD",
    events = {
      ['*'] = true,
    },
  }
}

mod.optionsName = L["Announce"]
mod.optionsDesc = L["Announcement of EPGP actions"]
mod.optionsArgs = {
  help = {
    order = 1,
    type = "description",
    name = L["Announces EPGP actions to the specified medium."],
  },
  medium = {
    order = 10,
    type = "select",
    name = L["Announce medium"],
    desc = L["Sets the announce medium EPGP will use to announce EPGP actions."],
    values = {
      ["GUILD"] = CHAT_MSG_GUILD,
      ["OFFICER"] = CHAT_MSG_OFFICER,
      ["RAID"] = CHAT_MSG_RAID,
      ["PARTY"] = CHAT_MSG_PARTY,
      ["CHANNEL"] = CUSTOM,
    },
  },
  channel = {
    order = 11,
    type = "input",
    name = L["Custom announce channel name"],
    desc = L["Sets the custom announce channel name used to announce EPGP actions."],
    disabled = function(i) return mod.db.profile.medium ~= "CHANNEL" end,
  },
  events = {
    order = 12,
    type = "multiselect",
    name = L["Announce when:"],
    values = {
      EPAward = L["A member is awarded EP"],
      MassEPAward = L["Guild or Raid are awarded EP"],
      MassGPAward = "Guild or Raid are awarded GP",
      GPAward = L["A member is credited GP"],
      BankedItem = L["An item was disenchanted or deposited into the guild bank"],
      Decay = L["EPGP decay"],
      StartRecurringAward = L["Recurring awards start"],
      StopRecurringAward = L["Recurring awards stop"],
      ResumeRecurringAward = L["Recurring awards resume"],
      EPGPReset = L["EPGP reset"],
    },
    width = "full",
    get = "GetEvent",
    set = "SetEvent",
  },
}

function mod:GetEvent(i, e)
  return self.db.profile.events[e]
end

function mod:SetEvent(i, e, v)
  if v then
    Debug("Enabling announce of: %s", e)
    EPGP.RegisterCallback(self, e == "MassEPAward" and "MassEPStart" or e)
  else
    Debug("Disabling announce of: %s", e)
    EPGP.UnregisterCallback(self, e == "MassEPAward" and "MassEPStart" or e)
  end
  self.db.profile.events[e] = v
end

function mod:OnEnable()
  for e, _ in pairs(mod.optionsArgs.events.values) do
    if self.db.profile.events[e] then
      Debug("Enabling announce of: %s (startup)", e)
      EPGP.RegisterCallback(self, e == "MassEPAward" and "MassEPStart" or e)
    end
  end
end

function mod:OnDisable()
  EPGP.UnregisterAllCallbacks(self)
end
