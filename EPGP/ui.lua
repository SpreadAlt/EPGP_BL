--[[ EPGP User Interface ]] --

local mod = EPGP:NewModule("ui")
local L = LibStub("AceLocale-3.0"):GetLocale("EPGP")
local GS = LibStub("LibGuildStorage-1.0")
local GP = LibStub("LibGearPoints-1.0")

local EPGPWEB = "http://www.epgpweb.com"

local BUTTON_TEXT_PADDING = 20
local BUTTON_HEIGHT = 22
local ROW_TEXT_PADDING = 5

local function Debug(fmt, ...)
    DEFAULT_CHAT_FRAME:AddMessage(string.format(fmt, ...))
end

local function DebugFrame(frame, r, g, b)
    local t = frame:CreateTexture()
    t:SetAllPoints(frame)
    t:SetTexture(r or 0, g or 1, b or 0, 0.05)
end

local function DebugPoints(frame, name)
    Debug("%s top=%d bottom=%d left=%d right=%d height=%d width=%d", name,
        frame:GetTop(), frame:GetBottom(), frame:GetLeft(), frame:GetRight(),
        frame:GetHeight(), frame:GetWidth())
end

local SIDEFRAMES = {}
local EPGPBossAwardFrame
local function ToggleOnlySideFrame(frame)
    for _, f in ipairs(SIDEFRAMES) do
        if f == frame then
            if f:IsShown() then
                f:Hide()
            else
                f:Show()
            end
        else
            f:Hide()
        end
    end
end

local function CreateEPGPFrame()
    -- EPGPFrame
    local f = CreateFrame("Frame", "EPGPFrame", UIParent)
    f:Hide()
    f:SetToplevel(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:SetAttribute("UIPanelLayout-defined", true)
    f:SetAttribute("UIPanelLayout-enabled", true)
    f:SetAttribute("UIPanelLayout-area", "left")
    f:SetAttribute("UIPanelLayout-pushable", 5)
    f:SetAttribute("UIPanelLayout-whileDead", true)

    f:SetWidth(384)
    f:SetHeight(512)
    f:SetPoint("TOPLEFT", nil, "TOPLEFT", 0, -104)
    f:SetHitRectInsets(0, 30, 0, 45)

    local t = f:CreateTexture(nil, "BACKGROUND")
    t:SetTexture("Interface\\AddOns\\EPGP\\images\\blacklist")
    t:SetWidth(60)
    t:SetHeight(60)
    t:SetPoint("TOPLEFT", f, "TOPLEFT", 7, -6)

    t = f:CreateTexture(nil, "ARTWORK")
    t:SetTexture("Interface\\ClassTrainerFrame\\UI-ClassTrainer-TopLeft")
    t:SetWidth(256)
    t:SetHeight(256)
    t:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)

    t = f:CreateTexture(nil, "ARTWORK")
    t:SetTexture("Interface\\ClassTrainerFrame\\UI-ClassTrainer-TopRight")
    t:SetWidth(128)
    t:SetHeight(256)
    t:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)

    t = f:CreateTexture(nil, "ARTWORK")
    t:SetTexture("Interface\\PaperDollInfoFrame\\UI-Character-General-BottomLeft")
    t:SetWidth(256)
    t:SetHeight(256)
    t:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)

    t = f:CreateTexture(nil, "ARTWORK")
    t:SetTexture(
        "Interface\\PaperDollInfoFrame\\UI-Character-General-BottomRight")
    t:SetWidth(128)
    t:SetHeight(256)
    t:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)

    t = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    t:SetWidth(250)
    t:SetHeight(16)
    t:SetPoint("TOP", f, "TOP", 3, -16)
    t:SetText("ЧЁРНЫЙ СПИСОК")

    local cb = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    cb:SetPoint("TOPRIGHT", f, "TOPRIGHT", -30, -8)
    f.closeButton = cb

    f:SetScript("OnHide", ToggleOnlySideFrame)
end

local function CreateEPGPExportImportFrame()
    local f = CreateFrame("Frame", "EPGPExportImportFrame", UIParent)
    f:Hide()
    f:SetPoint("CENTER")
    f:SetFrameStrata("TOOLTIP")
    f:SetHeight(350)
    f:SetWidth(500)
    f:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 32, edgeSize = 32,
        insets = { left = 11, right = 12, top = 12, bottom = 11 },
    })
    f:SetBackdropColor(0, 0, 0, 1)
    local help = f:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    help:SetPoint("TOP", f, "TOP", 0, -20)
    help:SetWidth(f:GetWidth() - 40)
    f.help = help

    local button1 = CreateFrame("Button", nil, f, "StaticPopupButtonTemplate")
    button1:SetPoint("BOTTOM", f, "BOTTOM", 0, 15)
    local button2 = CreateFrame("Button", nil, f, "StaticPopupButtonTemplate")
    button2:SetPoint("BOTTOM", button1, "BOTTOM")
    f.button1 = button1
    f.button2 = button2

    local s = CreateFrame("ScrollFrame", "EPGPExportScrollFrame",
        f, "UIPanelScrollFrameTemplate2")
    s:SetPoint("TOPLEFT", help, "BOTTOMLEFT", 0, -10)
    s:SetPoint("TOPRIGHT", help, "BOTTOMRIGHT", -20, 0)
    s:SetPoint("BOTTOM", button1, "TOP", 0, 10)

    local b = CreateFrame("EditBox", nil, s)
    b:SetPoint("TOPLEFT")
    b:SetWidth(425)
    b:SetHeight(s:GetHeight())
    b:SetMultiLine(true)
    b:SetAutoFocus(false)
    b:SetFontObject(GameFontHighlight)
    b:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    s:SetScrollChild(b)
    f.editbox = b

    f:SetScript(
        "OnShow",
        function(self)
            if self.export then
                self.help:SetText(L["To export the current standings, copy the text below and post it to: %s"]:format(EPGPWEB))
                self.button1:Show()
                self.button1:SetText(CLOSE)
                self.button1:SetPoint("CENTER", self, "CENTER")
                self.button1:SetScript("OnClick",
                    function(self) self:GetParent():Hide() end)
                self.button2:Hide()
                self.editbox:SetText(EPGP:GetModule("log"):Export())
                self.editbox:HighlightText()
                self.editbox:SetScript("OnTextChanged",
                    function(self)
                        local text = EPGP:GetModule("log"):Export()
                        self:SetText(text)
                    end)
            else
                self.help:SetText(L[
                    "To restore to an earlier version of the standings, copy and paste the text from: %s"]:
                    format(EPGPWEB))
                self.editbox:SetText(L["Paste import data here"])
                self.button1:Show()
                self.button1:SetText(ACCEPT)
                self.button1:SetPoint("CENTER", self, "CENTER",
                    -self.button1:GetWidth() / 2 - 5, 0)
                self.button1:SetScript("OnClick",
                    function(self)
                        local text = self:GetParent().editbox:GetText()
                        EPGP:GetModule("log"):Import(text)
                        self:GetParent():Hide()
                    end)
                self.button2:Show()
                self.button2:SetText(CANCEL)
                self.button2:SetPoint("LEFT", self.button1, "RIGHT", 10, 0)
                self.button2:SetScript("OnClick",
                    function(self) self:GetParent():Hide() end)
                self.editbox:SetScript("OnTextChanged", nil)
            end
        end)
    f:SetScript(
        "OnHide",
        function(self)
            self.editbox:SetText("")
        end)
end

local function CreateTableHeader(parent)
    local h = CreateFrame("Button", nil, parent)
    h:SetHeight(24)

    local tl = h:CreateTexture(nil, "BACKGROUND")
    tl:SetTexture("Interface\\FriendsFrame\\WhoFrame-ColumnTabs")
    tl:SetWidth(5)
    tl:SetHeight(24)
    tl:SetPoint("TOPLEFT")
    tl:SetTexCoord(0, 0.07815, 0, 0.75)

    local tr = h:CreateTexture(nil, "BACKGROUND")
    tr:SetTexture("Interface\\FriendsFrame\\WhoFrame-ColumnTabs")
    tr:SetWidth(5)
    tr:SetHeight(24)
    tr:SetPoint("TOPRIGHT")
    tr:SetTexCoord(0.90625, 0.96875, 0, 0.75)

    local tm = h:CreateTexture(nil, "BACKGROUND")
    tm:SetTexture("Interface\\FriendsFrame\\WhoFrame-ColumnTabs")
    tm:SetHeight(24)
    tm:SetPoint("LEFT", tl, "RIGHT")
    tm:SetPoint("RIGHT", tr, "LEFT")
    tm:SetTexCoord(0.07815, 0.90625, 0, 0.75)

    local hl = h:CreateTexture()
    h:SetHighlightTexture(
        "Interface\\PaperDollInfoFrame\\UI-Character-Tab-Highlight", "ADD")
    hl:SetPoint("TOPLEFT", tl, "TOPLEFT", -2, 5)
    hl:SetPoint("BOTTOMRIGHT", tr, "BOTTOMRIGHT", 2, -7)

    return h
end

local function CreateTableRow(parent, rowHeight, widths, justifiesH)
    local row = CreateFrame("Button", nil, parent)
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    row:SetHeight(rowHeight)
    row:SetPoint("LEFT")
    row:SetPoint("RIGHT")

    row.cells = {}
    for i, w in ipairs(widths) do
        local c = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        c:SetHeight(rowHeight)
        c:SetWidth(w - (2 * ROW_TEXT_PADDING))
        c:SetJustifyH(justifiesH[i])
        if #row.cells == 0 then
            c:SetPoint("LEFT", row, "LEFT", ROW_TEXT_PADDING, 0)
        else
            c:SetPoint("LEFT", row.cells[#row.cells], "RIGHT", 2 * ROW_TEXT_PADDING, 0)
        end
        table.insert(row.cells, c)
        c:SetText(w)
    end

    return row
end

local function CreateTable(parent, texts, widths, justfiesH, rightPadding)
    assert(#texts == #widths and #texts == #justfiesH,
        "All specification tables must be the same size")
    -- Compute widths
    local totalFixedWidths = rightPadding or 0
    local numDynamicWidths = 0
    for i, w in ipairs(widths) do
        if w > 0 then
            totalFixedWidths = totalFixedWidths + w
        else
            numDynamicWidths = numDynamicWidths + 1
        end
    end
    local remainingWidthSpace = parent:GetWidth() - totalFixedWidths
    assert(remainingWidthSpace >= 0, "Widths specified exceed parent width")

    local dynamicWidth = math.floor(remainingWidthSpace / numDynamicWidths)
    local leftoverWidth = remainingWidthSpace % numDynamicWidths
    for i, w in ipairs(widths) do
        if w <= 0 then
            numDynamicWidths = numDynamicWidths - 1
            if numDynamicWidths then
                widths[i] = dynamicWidth
            else
                widths[i] = dynamicWidth + leftoverWidth
            end
        end
    end

    -- Make headers
    parent.headers = {}
    for i = 1, #texts do
        local text, width, justifyH = texts[i], widths[i], justfiesH[i]
        local h = CreateTableHeader(parent, text, width)
        h:SetNormalFontObject("GameFontHighlightSmall")
        h:SetText(text)
        h:GetFontString():SetJustifyH(justifyH)
        h:SetWidth(width)
        if #parent.headers == 0 then
            h:SetPoint("TOPLEFT")
        else
            h:SetPoint("TOPLEFT", parent.headers[#parent.headers], "TOPRIGHT")
        end
        table.insert(parent.headers, h)
    end

    -- Make a frame for the rows
    local rowFrame = CreateFrame("Frame", nil, parent)
    rowFrame:SetPoint("TOP", parent.headers[#parent.headers], "BOTTOM")
    rowFrame:SetPoint("BOTTOMLEFT")
    rowFrame:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -rightPadding, 0)
    parent.rowFrame = rowFrame

    -- Compute number of rows
    local fontHeight = select(2, GameFontNormalSmall:GetFont())
    local rowHeight = fontHeight + 4
    rowFrame.rowHeight = rowHeight
    local numRows = math.floor(rowFrame:GetHeight() / rowHeight)

    -- Make rows
    rowFrame.rows = {}
    for i = 1, numRows do
        local r = CreateTableRow(rowFrame, rowHeight, widths, justfiesH)
        if #rowFrame.rows == 0 then
            r:SetPoint("TOP")
        else
            r:SetPoint("TOP", rowFrame.rows[#rowFrame.rows], "BOTTOM")
        end
        table.insert(rowFrame.rows, r)
    end
end

local function search_btn(search_text)
    EPGP:GetModule("log"):SetFilter(search_text)
end

local OnEnterPressed = function(this)
    search_btn(EPGPSearchEditBox:GetText())
    this:ClearFocus();
end

local OnEscapePressed = function(this)
    this:ClearFocus();
end

local function CreateEPGPLogFrame()
    local f = CreateFrame("Frame", "EPGPLogFrame", EPGPFrame)
    table.insert(SIDEFRAMES, f)

    f:SetResizable(true)
    f:SetMinResize(600, 435)
    f:SetMaxResize(1200, 435)

    f:Hide()
    f:SetWidth(600)
    f:SetHeight(435)
    f:SetPoint("TOPLEFT", EPGPFrame, "TOPRIGHT", -37, -6)

    local t = f:CreateTexture(nil, "OVERLAY")
    t:SetTexture("Interface\\DialogFrame\\UI-DialogBox-Corner")
    t:SetWidth(32)
    t:SetHeight(32)
    t:SetPoint("TOPRIGHT", f, "TOPRIGHT", -6, -7)

    -- local t = f:CreateTexture(nil, "OVERLAY")
    -- t:SetTexture("Interface\\DialogFrame\\UI-DialogBox-Corner")
    -- t:SetWidth(32)
    -- t:SetHeight(32)
    -- t:SetPoint("TOPRIGHT", f, "TOPRIGHT", -6, -7)
    -- t:Hide()

    local search_input = CreateFrame("EditBox", "EPGPSearchEditBox", f, "InputBoxTemplate")
    search_input:SetPoint("TOPLEFT", f, "TOPLEFT", 23, 0)
    search_input:SetPoint("TOPRIGHT", f, "TOPRIGHT", -117, 0)
    search_input:SetHeight(40)
    search_input:SetScript("OnEnterPressed", OnEnterPressed);
    search_input:SetScript("OnEscapePressed", OnEscapePressed);
    search_input:SetAutoFocus(false);

    local search_button = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    search_button:SetNormalFontObject("GameFontNormalSmall")
    search_button:SetHighlightFontObject("GameFontHighlightSmall")
    search_button:SetDisabledFontObject("GameFontDisableSmall")
    search_button:SetHeight(BUTTON_HEIGHT)
    search_button:SetPoint("LEFT", search_input, "RIGHT")
    search_button:SetText("Поиск")
    search_button:SetWidth(80)
    search_button:SetScript(
        "OnClick",
        function(self, button, down)
            search_btn(EPGPSearchEditBox:GetText())
        end)
    f:SetBackdrop(
        {
            bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
            edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
            tile = true,
            tileSize = 32,
            edgeSize = 32,
            insets = { left = 11, right = 12, top = 12, bottom = 11 }
        }
    )

    local sizer = CreateFrame("Button", nil, f)
    sizer:SetHeight(16)
    sizer:SetWidth(16)
    sizer:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
    sizer:SetScript(
        "OnMouseDown",
        function(self) self:GetParent():StartSizing("BOTTOMRIGHT") end)
    sizer:SetScript(
        "OnMouseUp", function(self) self:GetParent():StopMovingOrSizing() end)

    local line1 = sizer:CreateTexture(nil, "BACKGROUND")
    line1:SetWidth(14)
    line1:SetHeight(14)
    line1:SetPoint("BOTTOMRIGHT", -8, 8)
    line1:SetTexture("Interface\\Tooltips\\UI-Tooltip-Border")
    local x = 0.1 * 14 / 17
    line1:SetTexCoord(0.05 - x, 0.5, 0.05, 0.5 + x, 0.05, 0.5 - x, 0.5 + x, 0.5)

    local line2 = sizer:CreateTexture(nil, "BACKGROUND")
    line2:SetWidth(8)
    line2:SetHeight(8)
    line2:SetPoint("BOTTOMRIGHT", -8, 8)
    line2:SetTexture("Interface\\Tooltips\\UI-Tooltip-Border")
    local x = 0.1 * 8 / 17
    line2:SetTexCoord(0.05 - x, 0.5, 0.05, 0.5 + x, 0.05, 0.5 - x, 0.5 + x, 0.5)

    local cb = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    cb:SetPoint("TOPRIGHT", f, "TOPRIGHT", -2, -3)

    local export = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    export:SetNormalFontObject("GameFontNormalSmall")
    export:SetHighlightFontObject("GameFontHighlightSmall")
    export:SetDisabledFontObject("GameFontDisableSmall")
    export:SetHeight(BUTTON_HEIGHT)
    export:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 17, 13)
    export:SetText(L["Export"])
    export:SetWidth(export:GetTextWidth() + BUTTON_TEXT_PADDING)
    export:SetScript(
        "OnClick",
        function(self, button, down)
            EPGPExportImportFrame.export = true
            EPGPExportImportFrame:Hide()
            EPGPExportImportFrame:Show()
        end)

    local import = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    import:SetNormalFontObject("GameFontNormalSmall")
    import:SetHighlightFontObject("GameFontHighlightSmall")
    import:SetDisabledFontObject("GameFontDisableSmall")
    import:SetHeight(BUTTON_HEIGHT)
    import:SetPoint("LEFT", export, "RIGHT")
    import:SetText(L["Import"])
    import:SetWidth(import:GetTextWidth() + BUTTON_TEXT_PADDING)
    import:SetScript(
        "OnClick",
        function(self, button, down)
            EPGPExportImportFrame.export = false
            EPGPExportImportFrame:Hide()
            EPGPExportImportFrame:Show()
        end)

    local trim_log = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    trim_log:SetNormalFontObject("GameFontNormalSmall")
    trim_log:SetHighlightFontObject("GameFontHighlightSmall")
    trim_log:SetDisabledFontObject("GameFontDisableSmall")
    trim_log:SetHeight(BUTTON_HEIGHT)
    trim_log:SetPoint("CENTER", f, "CENTER")
    trim_log:SetPoint("BOTTOM", import, "BOTTOM")
    trim_log:SetText(L["Trim Log"])
    trim_log:SetWidth(import:GetTextWidth() + BUTTON_TEXT_PADDING)
    trim_log:SetScript(
        "OnClick",
        function(self, button, down)
            StaticPopup_Show("EPGP_TRIM_LOG")
        end)
    trim_log:SetScript(
        "OnEnter",
        function(self)
            GameTooltip_SetDefaultAnchor(GameTooltip, self)
            GameTooltip:AddLine(L["Trims log to only entries in the last month."])
            GameTooltip:AddLine(L["You cannot undo this action!"])
            GameTooltip:ClearAllPoints()
            GameTooltip:SetPoint("TOPLEFT", self, "TOPRIGHT")
            GameTooltip:Show()
        end)
    trim_log:SetScript("OnLeave", function() GameTooltip:Hide() end)

    local undo = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    undo:SetNormalFontObject("GameFontNormalSmall")
    undo:SetHighlightFontObject("GameFontHighlightSmall")
    undo:SetDisabledFontObject("GameFontDisableSmall")
    undo:SetHeight(BUTTON_HEIGHT)
    undo:SetText(L["Undo"])
    undo:SetWidth(undo:GetTextWidth() + BUTTON_TEXT_PADDING)
    undo:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -17, 13)
    undo:SetScript(
        "OnClick",
        function(self, value) EPGP:GetModule("log"):UndoLastAction() end)
    undo:SetScript(
        "OnUpdate",
        function(self)
            if EPGP:GetModule("log"):CanUndo() then
                self:Enable()
            else
                self:Disable()
            end
        end)

    local redo = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    redo:SetNormalFontObject("GameFontNormalSmall")
    redo:SetHighlightFontObject("GameFontHighlightSmall")
    redo:SetDisabledFontObject("GameFontDisableSmall")
    redo:SetHeight(BUTTON_HEIGHT)
    redo:SetText(L["Redo"])
    redo:SetWidth(redo:GetTextWidth() + BUTTON_TEXT_PADDING)
    redo:SetPoint("RIGHT", undo, "LEFT")
    redo:SetScript(
        "OnClick",
        function(self, value) EPGP:GetModule("log"):RedoLastUndo() end)
    redo:SetScript(
        "OnUpdate",
        function(self)
            if EPGP:GetModule("log"):CanRedo() then
                self:Enable()
            else
                self:Disable()
            end
        end)

    local scrollParent = CreateFrame("Frame", nil, f)
    scrollParent:SetPoint("TOP", t, "TOP", 0, -24)
    scrollParent:SetPoint("BOTTOM", redo, "TOP", 0, 0)
    scrollParent:SetPoint("LEFT", f, "LEFT", 10, 0)
    scrollParent:SetPoint("RIGHT", f, "RIGHT", -10, 0)
      
    scrollParent:SetBackdrop(
        {
            bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true,
            tileSize = 16,
            edgeSize = 16,
            insets = { left = 5, right = 5, top = 5, bottom = 5 }
        })
    scrollParent:SetBackdropBorderColor(TOOLTIP_DEFAULT_COLOR.r,
        TOOLTIP_DEFAULT_COLOR.g,
        TOOLTIP_DEFAULT_COLOR.b)
    scrollParent:SetBackdropColor(TOOLTIP_DEFAULT_BACKGROUND_COLOR.r,
        TOOLTIP_DEFAULT_BACKGROUND_COLOR.g,
        TOOLTIP_DEFAULT_BACKGROUND_COLOR.b)

    local font = "ChatFontSmall"
    local fontHeight = select(2, getglobal(font):GetFont())
    local recordHeight = fontHeight + 2
    local recordWidth = scrollParent:GetWidth() - 35
    local numLogRecordFrames = math.floor(
        (scrollParent:GetHeight() - 3) / recordHeight)
    local record = scrollParent:CreateFontString("EPGPLogRecordFrame1", "OVERLAY", font)
    record:SetHeight(recordHeight)
    record:SetWidth(recordWidth)
    record:SetNonSpaceWrap(false)
    record:SetPoint("TOPLEFT", scrollParent, "TOPLEFT", 5, -3)
    for i = 2, numLogRecordFrames do
        record = scrollParent:CreateFontString("EPGPLogRecordFrame" .. i, "OVERLAY", font)
        record:SetHeight(recordHeight)
        record:SetWidth(recordWidth)
        record:SetNonSpaceWrap(false)
        record:SetPoint("TOPLEFT", "EPGPLogRecordFrame" .. (i - 1), "BOTTOMLEFT")
    end

    local scrollBar = CreateFrame("ScrollFrame", "EPGPLogRecordScrollFrame",
        scrollParent, "FauxScrollFrameTemplateLight")
    scrollBar:SetWidth(scrollParent:GetWidth() - 35)
    scrollBar:SetHeight(scrollParent:GetHeight() - 10)
    scrollBar:SetPoint("TOPRIGHT", scrollParent, "TOPRIGHT", -28, -6)

    function LogChanged()
        if not EPGPLogFrame:IsVisible() then
            return
        end
        local log = EPGP:GetModule("log")
        EPGPLogFrame.epgpLogRevision = log:GetLogRevision()
        local offset = FauxScrollFrame_GetOffset(scrollBar)
        local numRecords = log:GetNumRecords()
        local numDisplayedRecords = math.min(numLogRecordFrames, math.max(0, numRecords - offset))
        local recordWidth = scrollParent:GetWidth() - 35
        for i = 1, numLogRecordFrames do
            local record = getglobal("EPGPLogRecordFrame" .. i)
            record:SetWidth(recordWidth)
            local logIndex = i + offset - 1
            if logIndex < numRecords then
                record:SetText(log:GetLogRecord(logIndex))
                record:SetJustifyH("LEFT")
                record:Show()
            else
                record:Hide()
            end
        end

        FauxScrollFrame_Update(
            scrollBar, numRecords, numDisplayedRecords, recordHeight)
    end

    EPGPLogFrame:SetScript("OnShow", LogChanged)
    EPGPLogFrame:SetScript("OnSizeChanged", LogChanged)
    EPGPLogFrame:SetScript("OnUpdate", function(self, elapsed)
        self.epgpLogElapsed = (self.epgpLogElapsed or 0) + elapsed
        if self.epgpLogElapsed < 1 then return end
        self.epgpLogElapsed = 0
        local revision = EPGP:GetModule("log"):GetLogRevision()
        if revision ~= self.epgpLogRevision then LogChanged() end
    end)
    scrollBar:SetScript(
        "OnVerticalScroll",
        function(self, value)
            FauxScrollFrame_OnVerticalScroll(scrollBar, value, recordHeight, LogChanged)
        end)
    EPGP:GetModule("log"):RegisterCallback("LogChanged", LogChanged)

    local _, _, _, attendanceEnabled = GetAddOnInfo("EPGP_Attendance")
    local epgpattisload = IsAddOnLoaded("EPGP_Attendance") or attendanceEnabled == true or attendanceEnabled == 1
-- print(epgpattisload)
  if epgpattisload then
    local epgpa = CreateFrame("Button", "EPGPAT", f, "UIPanelButtonTemplate")
    epgpa:SetNormalFontObject("GameFontNormalSmall")
    epgpa:SetHighlightFontObject("GameFontHighlightSmall")
    epgpa:SetDisabledFontObject("GameFontDisableSmall")
    epgpa:SetText(L["EPGPATT"])
    epgpa:SetHeight(BUTTON_HEIGHT)
    epgpa:SetWidth(epgpa:GetTextWidth() + BUTTON_TEXT_PADDING)
    epgpa:ClearAllPoints()
    epgpa:SetPoint("RIGHT", import, "RIGHT",90,0)
    epgpa:SetScript(
        "OnClick",
        function(self, button, down)
          if (EPGPAttendance.frmTitleBar and EPGPAttendance.frmTitleBar:IsShown()) then
              EPGPAttendance:HideFrame();
          else
            EPGPAttendance:NavigatePage();
          end
        end)
  end
end

local function CreateEPGPPersonalLogFrame()
    local f = CreateFrame("Frame", "EPGPPersonalLogFrame", EPGPFrame)
    table.insert(SIDEFRAMES, f)

    f:SetResizable(true)
    f:SetMinResize(600, 435)
    f:SetMaxResize(1200, 435)

    f:Hide()
    f:SetWidth(600)
    f:SetHeight(435)
    f:SetPoint("TOPLEFT", EPGPFrame, "TOPRIGHT", -37, -6)

    local t = f:CreateTexture(nil, "OVERLAY")
    t:SetTexture("Interface\\DialogFrame\\UI-DialogBox-Corner")
    t:SetWidth(32)
    t:SetHeight(32)
    t:SetPoint("TOPRIGHT", f, "TOPRIGHT", -6, -7)

    local search_input = CreateFrame("EditBox", "EPGPPersonalSearchEditBox", f, "InputBoxTemplate")
    search_input:SetPoint("TOPLEFT", f, "TOPLEFT", 23, 0)
    search_input:SetPoint("TOPRIGHT", f, "TOPRIGHT", -117, 0)
    search_input:SetHeight(40)
    search_input:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
        f:OpenFor(self:GetText())
    end);
    search_input:SetScript("OnEscapePressed", OnEscapePressed);
    search_input:SetAutoFocus(false);

    local search_button = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    search_button:SetNormalFontObject("GameFontNormalSmall")
    search_button:SetHighlightFontObject("GameFontHighlightSmall")
    search_button:SetDisabledFontObject("GameFontDisableSmall")
    search_button:SetHeight(BUTTON_HEIGHT)
    search_button:SetPoint("LEFT", search_input, "RIGHT")
    search_button:SetText("Поиск")
    search_button:SetWidth(80)
    search_button:SetScript(
        "OnClick",
        function(self, button, down)
            f:OpenFor(search_input:GetText())
        end)
    f:SetBackdrop(
        {
            bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
            edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
            tile = true,
            tileSize = 32,
            edgeSize = 32,
            insets = { left = 11, right = 12, top = 12, bottom = 11 }
        }
    )

    local sizer = CreateFrame("Button", nil, f)
    sizer:SetHeight(16)
    sizer:SetWidth(16)
    sizer:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
    sizer:SetScript(
        "OnMouseDown",
        function(self) self:GetParent():StartSizing("BOTTOMRIGHT") end)
    sizer:SetScript(
        "OnMouseUp", function(self) self:GetParent():StopMovingOrSizing() end)

    local line1 = sizer:CreateTexture(nil, "BACKGROUND")
    line1:SetWidth(14)
    line1:SetHeight(14)
    line1:SetPoint("BOTTOMRIGHT", -8, 8)
    line1:SetTexture("Interface\\Tooltips\\UI-Tooltip-Border")
    local x = 0.1 * 14 / 17
    line1:SetTexCoord(0.05 - x, 0.5, 0.05, 0.5 + x, 0.05, 0.5 - x, 0.5 + x, 0.5)

    local line2 = sizer:CreateTexture(nil, "BACKGROUND")
    line2:SetWidth(8)
    line2:SetHeight(8)
    line2:SetPoint("BOTTOMRIGHT", -8, 8)
    line2:SetTexture("Interface\\Tooltips\\UI-Tooltip-Border")
    local x = 0.1 * 8 / 17
    line2:SetTexCoord(0.05 - x, 0.5, 0.05, 0.5 + x, 0.05, 0.5 - x, 0.5 + x, 0.5)

    local cb = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    cb:SetPoint("TOPRIGHT", f, "TOPRIGHT", -2, -3)

    local export = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    export:SetNormalFontObject("GameFontNormalSmall")
    export:SetHighlightFontObject("GameFontHighlightSmall")
    export:SetDisabledFontObject("GameFontDisableSmall")
    export:SetHeight(BUTTON_HEIGHT)
    export:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 17, 13)
    export:SetText(L["Export"])
    export:SetWidth(export:GetTextWidth() + BUTTON_TEXT_PADDING)
    export:SetScript(
        "OnClick",
        function(self, button, down)
            EPGPExportImportFrame.export = true
            EPGPExportImportFrame:Hide()
            EPGPExportImportFrame:Show()
        end)

    local import = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    import:SetNormalFontObject("GameFontNormalSmall")
    import:SetHighlightFontObject("GameFontHighlightSmall")
    import:SetDisabledFontObject("GameFontDisableSmall")
    import:SetHeight(BUTTON_HEIGHT)
    import:SetPoint("LEFT", export, "RIGHT")
    import:SetText(L["Import"])
    import:SetWidth(import:GetTextWidth() + BUTTON_TEXT_PADDING)
    import:SetScript(
        "OnClick",
        function(self, button, down)
            EPGPExportImportFrame.export = false
            EPGPExportImportFrame:Hide()
            EPGPExportImportFrame:Show()
        end)

    local trim_log = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    trim_log:SetNormalFontObject("GameFontNormalSmall")
    trim_log:SetHighlightFontObject("GameFontHighlightSmall")
    trim_log:SetDisabledFontObject("GameFontDisableSmall")
    trim_log:SetHeight(BUTTON_HEIGHT)
    trim_log:SetPoint("CENTER", f, "CENTER")
    trim_log:SetPoint("BOTTOM", import, "BOTTOM")
    trim_log:SetText(L["Trim Log"])
    trim_log:SetWidth(import:GetTextWidth() + BUTTON_TEXT_PADDING)
    trim_log:SetScript(
        "OnClick",
        function(self, button, down)
            StaticPopup_Show("EPGP_TRIM_LOG")
        end)
    trim_log:SetScript(
        "OnEnter",
        function(self)
            GameTooltip_SetDefaultAnchor(GameTooltip, self)
            GameTooltip:AddLine(L["Trims log to only entries in the last month."])
            GameTooltip:AddLine(L["You cannot undo this action!"])
            GameTooltip:ClearAllPoints()
            GameTooltip:SetPoint("TOPLEFT", self, "TOPRIGHT")
            GameTooltip:Show()
        end)
    trim_log:SetScript("OnLeave", function() GameTooltip:Hide() end)

    local undo = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    undo:SetNormalFontObject("GameFontNormalSmall")
    undo:SetHighlightFontObject("GameFontHighlightSmall")
    undo:SetDisabledFontObject("GameFontDisableSmall")
    undo:SetHeight(BUTTON_HEIGHT)
    undo:SetText(L["Undo"])
    undo:SetWidth(undo:GetTextWidth() + BUTTON_TEXT_PADDING)
    undo:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -17, 13)
    undo:SetScript(
        "OnClick",
        function(self, value) EPGP:GetModule("log"):UndoLastAction(f.playerName) end)
    undo:SetScript(
        "OnUpdate",
        function(self, elapsed)
            self.epgpCheckElapsed = (self.epgpCheckElapsed or 0) + elapsed
            if self.epgpCheckElapsed < 0.5 then return end
            self.epgpCheckElapsed = 0
            if EPGP:GetModule("log"):CanUndo(f.playerName) then
                self:Enable()
            else
                self:Disable()
            end
        end)

    local redo = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    redo:SetNormalFontObject("GameFontNormalSmall")
    redo:SetHighlightFontObject("GameFontHighlightSmall")
    redo:SetDisabledFontObject("GameFontDisableSmall")
    redo:SetHeight(BUTTON_HEIGHT)
    redo:SetText(L["Redo"])
    redo:SetWidth(redo:GetTextWidth() + BUTTON_TEXT_PADDING)
    redo:SetPoint("RIGHT", undo, "LEFT")
    redo:SetScript(
        "OnClick",
        function(self, value) EPGP:GetModule("log"):RedoLastUndo(f.playerName) end)
    redo:SetScript(
        "OnUpdate",
        function(self, elapsed)
            self.epgpCheckElapsed = (self.epgpCheckElapsed or 0) + elapsed
            if self.epgpCheckElapsed < 0.5 then return end
            self.epgpCheckElapsed = 0
            if EPGP:GetModule("log"):CanRedo(f.playerName) then
                self:Enable()
            else
                self:Disable()
            end
        end)

    local scrollParent = CreateFrame("Frame", nil, f)
    scrollParent:SetPoint("TOP", t, "TOP", 0, -24)
    scrollParent:SetPoint("BOTTOM", redo, "TOP", 0, 0)
    scrollParent:SetPoint("LEFT", f, "LEFT", 10, 0)
    scrollParent:SetPoint("RIGHT", f, "RIGHT", -10, 0)
      
    scrollParent:SetBackdrop(
        {
            bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true,
            tileSize = 16,
            edgeSize = 16,
            insets = { left = 5, right = 5, top = 5, bottom = 5 }
        })
    scrollParent:SetBackdropBorderColor(TOOLTIP_DEFAULT_COLOR.r,
        TOOLTIP_DEFAULT_COLOR.g,
        TOOLTIP_DEFAULT_COLOR.b)
    scrollParent:SetBackdropColor(TOOLTIP_DEFAULT_BACKGROUND_COLOR.r,
        TOOLTIP_DEFAULT_BACKGROUND_COLOR.g,
        TOOLTIP_DEFAULT_BACKGROUND_COLOR.b)

    local font = "ChatFontSmall"
    local fontHeight = select(2, getglobal(font):GetFont())
    local recordHeight = fontHeight + 2
    local recordWidth = scrollParent:GetWidth() - 35
    local numLogRecordFrames = math.floor(
        (scrollParent:GetHeight() - 3) / recordHeight)
    local record = scrollParent:CreateFontString("EPGPPersonalLogRecordFrame1", "OVERLAY", font)
    record:SetHeight(recordHeight)
    record:SetWidth(recordWidth)
    record:SetNonSpaceWrap(false)
    record:SetPoint("TOPLEFT", scrollParent, "TOPLEFT", 5, -3)
    for i = 2, numLogRecordFrames do
        record = scrollParent:CreateFontString("EPGPPersonalLogRecordFrame" .. i, "OVERLAY", font)
        record:SetHeight(recordHeight)
        record:SetWidth(recordWidth)
        record:SetNonSpaceWrap(false)
        record:SetPoint("TOPLEFT", "EPGPPersonalLogRecordFrame" .. (i - 1), "BOTTOMLEFT")
    end

    f.records = {}
    local scrollBar = CreateFrame("ScrollFrame", "EPGPPersonalLogRecordScrollFrame",
        scrollParent, "FauxScrollFrameTemplateLight")
    scrollBar:SetWidth(scrollParent:GetWidth() - 35)
    scrollBar:SetHeight(scrollParent:GetHeight() - 10)
    scrollBar:SetPoint("TOPRIGHT", scrollParent, "TOPRIGHT", -28, -6)

    local function PersonalLogChanged()
        if not f:IsVisible() then
            return
        end
        local log = EPGP:GetModule("log")
        f.epgpLogRevision = log:GetLogRevision()
        local offset = FauxScrollFrame_GetOffset(scrollBar)
        f.records = log:GetPersonalLogRecords(f.playerName)
        local numRecords = #f.records
        local numDisplayedRecords = math.min(numLogRecordFrames, math.max(0, numRecords - offset))
        local recordWidth = scrollParent:GetWidth() - 35
        for i = 1, numLogRecordFrames do
            local record = getglobal("EPGPPersonalLogRecordFrame" .. i)
            record:SetWidth(recordWidth)
            local logIndex = i + offset - 1
            if logIndex < numRecords then
                record:SetText(f.records[logIndex + 1])
                record:SetJustifyH("LEFT")
                record:Show()
            else
                record:Hide()
            end
        end

        FauxScrollFrame_Update(
            scrollBar, numRecords, numDisplayedRecords, recordHeight)
    end

    f:SetScript("OnShow", PersonalLogChanged)
    f:SetScript("OnSizeChanged", PersonalLogChanged)
    f:SetScript("OnUpdate", function(self, elapsed)
        self.epgpLogElapsed = (self.epgpLogElapsed or 0) + elapsed
        if self.epgpLogElapsed < 1 then return end
        self.epgpLogElapsed = 0
        local revision = EPGP:GetModule("log"):GetLogRevision()
        if revision ~= self.epgpLogRevision then PersonalLogChanged() end
    end)
    scrollBar:SetScript(
        "OnVerticalScroll",
        function(self, value)
            FauxScrollFrame_OnVerticalScroll(scrollBar, value, recordHeight, PersonalLogChanged)
        end)
    EPGP:GetModule("log"):RegisterCallback("LogChanged", PersonalLogChanged)

    local _, _, _, attendanceEnabled = GetAddOnInfo("EPGP_Attendance")
    local epgpattisload = IsAddOnLoaded("EPGP_Attendance") or attendanceEnabled == true or attendanceEnabled == 1
  if epgpattisload then
    local epgpa = CreateFrame("Button", "EPGPATPersonal", f, "UIPanelButtonTemplate")
    epgpa:SetNormalFontObject("GameFontNormalSmall")
    epgpa:SetHighlightFontObject("GameFontHighlightSmall")
    epgpa:SetDisabledFontObject("GameFontDisableSmall")
    epgpa:SetText(L["EPGPATT"])
    epgpa:SetHeight(BUTTON_HEIGHT)
    epgpa:SetWidth(epgpa:GetTextWidth() + BUTTON_TEXT_PADDING)
    epgpa:ClearAllPoints()
    epgpa:SetPoint("RIGHT", import, "RIGHT",90,0)
    epgpa:SetScript(
        "OnClick",
        function(self, button, down)
          if (EPGPAttendance.frmTitleBar and EPGPAttendance.frmTitleBar:IsShown()) then
              EPGPAttendance:HideFrame();
          else
            EPGPAttendance:NavigatePage();
          end
        end)
  end
    function f:OpenFor(name)
        if type(name) ~= "string" or name == "" then
            name = UnitName("player")
        end
        self.playerName = name
        search_input:SetText(name)
        self.records = EPGP:GetModule("log"):GetPersonalLogRecords(name)
        scrollBar.offset = 0
        scrollBar:SetVerticalScroll(0)
        if not self:IsShown() then
            ToggleOnlySideFrame(self)
        else
            PersonalLogChanged()
        end
    end
end

local function CreateEPGPEPGraphFrame()
    local f = CreateFrame("Frame", "EPGPEPGraphFrame", EPGPFrame)
    table.insert(SIDEFRAMES, f)
    f:Hide()
    f:SetWidth(600)
    f:SetHeight(390)
    f:SetPoint("TOPLEFT", EPGPFrame, "TOPRIGHT", -37, -6)
    f:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 32, edgeSize = 32,
        insets = { left = 11, right = 12, top = 12, bottom = 11 }
    })
    f:SetBackdropColor(0, 0, 0, 1)

    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOP", f, "TOP", 0, -21)
    title:SetWidth(490)
    title:SetHeight(18)

    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -2, -3)

    local periods = {{"Это КД", "cd"}, {"7 дней", 7}, {"30 дней", 30}, {"90 дней", 90}, {"Всё", 0}}
    local periodButtons = {}
    f.period = 30
    for i, period in ipairs(periods) do
        local btn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
        btn:SetNormalFontObject("GameFontNormalSmall")
        btn:SetHighlightFontObject("GameFontHighlightSmall")
        btn:SetDisabledFontObject("GameFontDisableSmall")
        btn:SetHeight(22)
        btn:SetWidth(96)
        btn:SetPoint("TOPLEFT", f, "TOPLEFT", 38 + (i - 1) * 100, -48)
        btn:SetText(period[1])
        btn:SetScript("OnClick", function()
            f.period = period[2]
            f:Refresh()
        end)
        periodButtons[i] = btn
    end

    local balanceText = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    balanceText:SetPoint("TOPLEFT", f, "TOPLEFT", 36, -83)
    balanceText:SetWidth(176)
    balanceText:SetJustifyH("LEFT")
    local spentText = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    spentText:SetPoint("LEFT", balanceText, "RIGHT", 4, 0)
    spentText:SetWidth(176)
    spentText:SetJustifyH("LEFT")
    local changeText = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    changeText:SetPoint("LEFT", spentText, "RIGHT", 4, 0)
    changeText:SetWidth(155)
    changeText:SetJustifyH("LEFT")

    local chart = CreateFrame("Frame", nil, f)
    chart:SetPoint("TOPLEFT", f, "TOPLEFT", 28, -112)
    chart:SetWidth(544)
    chart:SetHeight(268)
    chart:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 12,
        insets = { left = 4, right = 4, top = 4, bottom = 4 }
    })
    chart:SetBackdropColor(0.06, 0.07, 0.08, 0.95)
    chart:SetBackdropBorderColor(0.47, 0.44, 0.32, 0.85)

    local barArea = CreateFrame("Frame", nil, chart)
    barArea:SetPoint("TOPLEFT", chart, "TOPLEFT", 51, -19)
    barArea:SetWidth(460)
    barArea:SetHeight(210)

    for _, y in ipairs({0, 52, 105, 158, 210}) do
        local line = barArea:CreateTexture(nil, "BACKGROUND")
        line:SetTexture(1, 1, 1, 0.12)
        line:SetHeight(1)
        line:SetPoint("TOPLEFT", barArea, "TOPLEFT", 0, -y)
        line:SetPoint("TOPRIGHT", barArea, "TOPRIGHT", 0, -y)
    end
    local zeroLine = barArea:CreateTexture(nil, "BACKGROUND")
    zeroLine:SetTexture(1, 1, 1, 0.45)
    zeroLine:SetHeight(1)
    zeroLine:SetPoint("LEFT", barArea, "LEFT", 0, 0)
    zeroLine:SetWidth(barArea:GetWidth())

    local upperAxis = chart:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    upperAxis:SetPoint("TOPRIGHT", barArea, "TOPLEFT", -6, 0)
    local zeroAxis = chart:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    zeroAxis:SetText("0")
    local lowerAxis = chart:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    lowerAxis:SetPoint("BOTTOMRIGHT", barArea, "BOTTOMLEFT", -6, 0)
    local firstDate = chart:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    firstDate:SetPoint("TOPLEFT", barArea, "BOTTOMLEFT", 0, -2)
    local lastDate = chart:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    lastDate:SetPoint("TOPRIGHT", barArea, "BOTTOMRIGHT", 0, -2)

    local emptyText = barArea:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    emptyText:SetPoint("CENTER", barArea, "CENTER", 0, 0)
    emptyText:SetText("Нет записей EP за выбранный период")

    local columns = {}
    local balancePoints = {}
    local spentPoints = {}
    local changePoints = {}
    local balanceLineSegments = {}
    local spentLineSegments = {}
    local changeLineSegments = {}
    local imagePath = "Interface\\AddOns\\EPGP\\images\\"

    local function HideSegments(pool)
        for i = 1, #pool do
            pool[i]:Hide()
        end
    end

    local function EnsureSegment(pool, index, r, g, b)
        local seg = pool[index]
        if not seg then
            seg = barArea:CreateTexture(nil, "BORDER")
            seg:SetTexture("Interface\\Buttons\\WHITE8X8")
            seg:SetVertexColor(r, g, b)
            seg:SetWidth(3)
            seg:SetHeight(3)
            pool[index] = seg
        end
        return seg
    end

    local function DrawSeries(pool, xPositions, yPositions, count, r, g, b)
        HideSegments(pool)
        local segIndex = 1
        for i = 1, count - 1 do
            local x1, y1 = xPositions[i], yPositions[i]
            local x2, y2 = xPositions[i + 1], yPositions[i + 1]
            if x1 and y1 and x2 and y2 then
                local dx = x2 - x1
                local dy = y2 - y1
                local steps = math.ceil(math.max(math.abs(dx), math.abs(dy)) / 2)
                if steps < 1 then
                    steps = 1
                end
                for step = 0, steps do
                    local seg = EnsureSegment(pool, segIndex, r, g, b)
                    local x = x1 + dx * (step / steps)
                    local y = y1 + dy * (step / steps)
                    seg:ClearAllPoints()
                    seg:SetPoint("CENTER", barArea, "TOPLEFT", x, -y)
                    seg:Show()
                    segIndex = segIndex + 1
                end
            end
        end
    end

    for i = 1, 48 do
        local col = CreateFrame("Button", nil, barArea)
        col:SetWidth(1)
        col:SetHeight(210)
        col:Hide()
        col:SetScript("OnEnter", function(self)
            local bucket = self.bucket
            if not bucket then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            local d = date("%d.%m.%Y", bucket.start)
            if date("%d.%m.%Y", bucket.finish) ~= d then
                d = d .. " - " .. date("%d.%m.%Y", bucket.finish)
            end
            GameTooltip:AddLine(d, 1, 0.82, 0)
            if type(bucket.balance) == "number" then
                GameTooltip:AddDoubleLine("Баланс EP", tostring(bucket.balance), 0.45, 1, 0.55, 1, 1, 1)
            else
                GameTooltip:AddLine("Текущий баланс EP недоступен", 1, 0.35, 0.35)
            end
            GameTooltip:AddDoubleLine("Получено EP", tostring(bucket.earned), 0.85, 0.85, 0.85, 1, 1, 1)
            GameTooltip:AddDoubleLine("Потрачено EP", tostring(bucket.spent), 1, 0.26, 0.26, 1, 1, 1)
            GameTooltip:AddDoubleLine("Изменение EP", string.format("%+d", bucket.change), 1, 0.65, 0.22, 1, 1, 1)
            GameTooltip:Show()
        end)
        col:SetScript("OnLeave", function() GameTooltip:Hide() end)
        columns[i] = col

        local balance = barArea:CreateTexture(nil, "ARTWORK")
        balance:SetTexture(imagePath .. "graphdot")
        balance:SetVertexColor(0.24, 0.85, 0.42)
        balance:SetWidth(10)
        balance:SetHeight(10)
        balance:Hide()
        balancePoints[i] = balance

        local loss = barArea:CreateTexture(nil, "ARTWORK")
        loss:SetTexture(imagePath .. "graphdot")
        loss:SetVertexColor(1.0, 0.26, 0.26)
        loss:SetWidth(10)
        loss:SetHeight(10)
        loss:Hide()
        spentPoints[i] = loss

        local change = barArea:CreateTexture(nil, "ARTWORK")
        change:SetTexture(imagePath .. "graphdot")
        change:SetVertexColor(1.0, 0.65, 0.22)
        change:SetWidth(10)
        change:SetHeight(10)
        change:Hide()
        changePoints[i] = change
    end
    function f:Refresh()
        if not self.playerName then return end
        title:SetText("График EP: " .. self.playerName)
        local buckets, earned, spent, currentEP = EPGP:GetModule("log"):GetEPGraphData(self.playerName, self.period)
        if type(currentEP) == "number" then
            balanceText:SetText(string.format("|cFF55DD77Баланс: %d|r", currentEP))
        else
            balanceText:SetText("|cFF55DD77Баланс: н/д|r")
        end
        spentText:SetText(string.format("|cFFFF4444Потрачено: %d|r", spent))
        changeText:SetText(string.format("|cFFFFA638Изменение: %+d|r", earned - spent))
        for i, button in ipairs(periodButtons) do
            if periods[i][2] == self.period then
                button:Disable()
            else
                button:Enable()
            end
        end

        local minimum, maximum = 0, 0
        for _, bucket in ipairs(buckets) do
            if type(bucket.balance) == "number" then
                minimum = math.min(minimum, bucket.balance)
                maximum = math.max(maximum, bucket.balance)
            end
            minimum = math.min(minimum, -bucket.spent, bucket.change)
            maximum = math.max(maximum, bucket.change)
        end
        local margin = math.max(1, (maximum - minimum) * 0.08)
        minimum = minimum - margin
        maximum = maximum + margin
        local function ToY(value)
            return 5 + (maximum - value) / (maximum - minimum) * 200
        end
        local zeroY = ToY(0)
        zeroLine:ClearAllPoints()
        zeroLine:SetPoint("TOPLEFT", barArea, "TOPLEFT", 0, -zeroY)
        zeroAxis:ClearAllPoints()
        zeroAxis:SetPoint("RIGHT", barArea, "TOPLEFT", -6, -zeroY)
        upperAxis:SetText(string.format("%+d", math.floor(maximum + 0.5)))
        lowerAxis:SetText(string.format("%+d", math.ceil(minimum - 0.5)))

        if earned == 0 and spent == 0 and type(currentEP) ~= "number" then
            emptyText:Show()
        else
            emptyText:Hide()
        end
        firstDate:SetText(#buckets > 0 and date("%d.%m.%Y", buckets[1].start) or "")
        lastDate:SetText(#buckets > 0 and date("%d.%m.%Y", buckets[#buckets].finish) or "")

        local count = #buckets
        local slot = barArea:GetWidth() / math.max(1, count)
        local xPositions = {}
        local balanceY = {}
        local spentY = {}
        local changeY = {}
        for i, col in ipairs(columns) do
            local bucket = buckets[i]
            if bucket then
                col.bucket = bucket
                col:ClearAllPoints()
                col:SetPoint("TOPLEFT", barArea, "TOPLEFT", (i - 1) * slot, 0)
                col:SetWidth(slot)
                col:Show()
                local x = (i - 0.5) * slot
                xPositions[i] = x
                if type(bucket.balance) == "number" then
                    balanceY[i] = ToY(bucket.balance)
                    balancePoints[i]:ClearAllPoints()
                    balancePoints[i]:SetPoint("CENTER", barArea, "TOPLEFT", x, -balanceY[i])
                    balancePoints[i]:Show()
                else
                    balancePoints[i]:Hide()
                end
                spentY[i] = ToY(-bucket.spent)
                changeY[i] = ToY(bucket.change)
                spentPoints[i]:ClearAllPoints()
                changePoints[i]:ClearAllPoints()
                spentPoints[i]:SetPoint("CENTER", barArea, "TOPLEFT", x, -spentY[i])
                changePoints[i]:SetPoint("CENTER", barArea, "TOPLEFT", x, -changeY[i])
                spentPoints[i]:Show()
                changePoints[i]:Show()
            else
                col.bucket = nil
                col:Hide()
                balancePoints[i]:Hide()
                spentPoints[i]:Hide()
                changePoints[i]:Hide()
            end
        end
        if count > 1 and type(currentEP) == "number" then
            DrawSeries(balanceLineSegments, xPositions, balanceY, count, 0.24, 0.85, 0.42)
        else
            HideSegments(balanceLineSegments)
        end
        if count > 1 then
            DrawSeries(spentLineSegments, xPositions, spentY, count, 1.0, 0.26, 0.26)
            DrawSeries(changeLineSegments, xPositions, changeY, count, 1.0, 0.65, 0.22)
        else
            HideSegments(spentLineSegments)
            HideSegments(changeLineSegments)
        end
    end

    f:SetScript("OnShow", function(self) self:Refresh() end)
    EPGP:GetModule("log"):RegisterCallback("LogChanged", function()
        if f:IsShown() then f:Refresh() end
    end)
    function f:OpenFor(name)
        if type(name) ~= "string" or name == "" then
            name = UnitName("player")
        end
        self.playerName = name
        if self:IsShown() then
            self:Refresh()
        else
            ToggleOnlySideFrame(self)
        end
    end
end

local function EPGPSideFrameGPDropDown_Initialize(dropDown)
    local parent = dropDown:GetParent()
    for i = 1, GP:GetNumRecentItems() do
        local info = UIDropDownMenu_CreateInfo()
        local itemLink = GP:GetRecentItemLink(i)
        info.text = itemLink
        info.arg1 = itemLink
        info.func = function(self, arg1)
            UIDropDownMenu_SetSelectedID(dropDown, self:GetID())
            local gp1, gp2 = GP:GetValue(itemLink)
            if not gp1 then
                parent.editBox:SetText("")
            elseif not gp2 then
                parent.editBox:SetText(tostring(gp1))
            else
                parent.editBox:SetText(L["%d or %d"]:format(gp1, gp2))
            end
            parent.editBox:SetFocus()
            parent.editBox:HighlightText()
        end
        UIDropDownMenu_AddButton(info)
    end
end

local function AddGPControls(frame)
    local reasonLabel =
    frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    reasonLabel:SetText(L["GP Reason"])
    reasonLabel:SetPoint("TOPLEFT")

    local dropDown = CreateFrame("Frame", "$parentGPControlDropDown",
        frame, "UIDropDownMenuTemplate")
    dropDown:EnableMouse(true)
    UIDropDownMenu_Initialize(dropDown, EPGPSideFrameGPDropDown_Initialize)
    UIDropDownMenu_SetWidth(dropDown, 150)
    UIDropDownMenu_JustifyText(dropDown, "LEFT")
    dropDown:SetPoint("TOPLEFT", reasonLabel, "BOTTOMLEFT")
    getglobal(dropDown:GetName() .. "Button"):SetScript(
        "OnEnter",
        function(self)
            local itemLink = UIDropDownMenu_GetText(self:GetParent())
            if itemLink then
                GameTooltip:SetOwner(self:GetParent(), "ANCHOR_RIGHT", 5)
                GameTooltip:SetHyperlink(itemLink)
            end
        end)
    dropDown:SetScript("OnLeave", function() GameTooltip:Hide() end)

    local label =
    frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    label:SetText(L["Value"])
    label:SetPoint("LEFT", reasonLabel)
    label:SetPoint("TOP", dropDown, "BOTTOM")

    local button = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    button:SetNormalFontObject("GameFontNormalSmall")
    button:SetHighlightFontObject("GameFontHighlightSmall")
    button:SetDisabledFontObject("GameFontDisableSmall")
    button:SetHeight(BUTTON_HEIGHT)
    button:SetText(L["Credit GP"])
    button:SetWidth(button:GetTextWidth() + BUTTON_TEXT_PADDING)
    button:SetPoint("RIGHT", dropDown, "RIGHT", -15, 0)
    button:SetPoint("TOP", label, "BOTTOM")

    local editBox = CreateFrame("EditBox", "$parentGPControlEditBox",
        frame, "InputBoxTemplate")
    editBox:SetFontObject("GameFontHighlightSmall")
    editBox:SetHeight(24)
    editBox:SetAutoFocus(false)
    editBox:SetPoint("LEFT", frame, "LEFT", 25, 0)
    editBox:SetPoint("RIGHT", button, "LEFT")
    editBox:SetPoint("TOP", label, "BOTTOM")

    button:SetScript(
        "OnUpdate",
        function(self)
            if EPGP:CanIncGPBy(UIDropDownMenu_GetText(dropDown),
                editBox:GetNumber()) then
                self:Enable()
            else
                self:Disable()
            end
        end)

    frame:SetHeight(
        reasonLabel:GetHeight() +
        dropDown:GetHeight() +
        label:GetHeight() +
        button:GetHeight())

    frame.reasonLabel = reasonLabel
    frame.dropDown = dropDown
    frame.label = label
    frame.button = button
    frame.editBox = editBox

    frame:SetScript(
        "OnShow",
        function(self)
            self.editBox:SetText("")
            UIDropDownMenu_ClearAll(self.dropDown)
        end)
end

local function EPGPSideFrameEPDropDown_Initialize(dropDown)
    local parent = dropDown:GetParent()
    local dungeons = { CalendarEventGetTextures(1) }
    for i = 1, #dungeons, 3 do
        if dungeons[i + 2] == 2 then
            local info = UIDropDownMenu_CreateInfo()
            info.text = dungeons[i]
            info.func = function(self)
                UIDropDownMenu_SetSelectedID(dropDown, self:GetID())
                parent.otherLabel:SetAlpha(0.25)
                parent.otherEditBox:SetAlpha(0.25)
                parent.otherEditBox:EnableKeyboard(false)
                parent.otherEditBox:EnableMouse(false)
                parent.otherEditBox:ClearFocus()
                local reason = UIDropDownMenu_GetText(dropDown)
                local last_award = EPGP.db.profile.last_awards[reason]
                if last_award then
                    parent.editBox:SetText(last_award)
                end
            end
            UIDropDownMenu_AddButton(info)
        end
    end

    local info = UIDropDownMenu_CreateInfo()
    info.text = L["Other"]
    info.func = function(self)
        UIDropDownMenu_SetSelectedID(dropDown, self:GetID())
        parent.otherLabel:SetAlpha(1)
        parent.otherEditBox:SetAlpha(1)
        parent.otherEditBox:EnableKeyboard(true)
        parent.otherEditBox:EnableMouse(true)
        parent.otherEditBox:SetFocus()
        local reason = parent.otherEditBox:GetText()
        local last_award = EPGP.db.profile.last_awards[reason]
        if last_award then
            parent.editBox:SetText(last_award)
        end
    end
    info.checked = false
    UIDropDownMenu_AddButton(info)
end

local function AddEPControls(frame, withRecurring)
    local reasonLabel =
    frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    reasonLabel:SetText(L["EP Reason"])
    reasonLabel:SetPoint("TOPLEFT")

    local dropDown = CreateFrame("Frame", "$parentEPControlDropDown",
        frame, "UIDropDownMenuTemplate")
    dropDown:EnableMouse(true)
    UIDropDownMenu_Initialize(dropDown, EPGPSideFrameEPDropDown_Initialize)
    UIDropDownMenu_SetWidth(dropDown, 150)
    UIDropDownMenu_JustifyText(dropDown, "LEFT")
    dropDown:SetPoint("TOPLEFT", reasonLabel, "BOTTOMLEFT")

    local otherLabel =
    frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    otherLabel:SetText(L["Other"])
    otherLabel:SetPoint("LEFT", reasonLabel)
    otherLabel:SetPoint("TOP", dropDown, "BOTTOM")

    local otherEditBox = CreateFrame("EditBox", "$parentEPControlOtherEditBox",
        frame, "InputBoxTemplate")
    otherEditBox:SetFontObject("GameFontHighlightSmall")
    otherEditBox:SetHeight(24)
    otherEditBox:SetAutoFocus(false)
    otherEditBox:SetPoint("LEFT", frame, "LEFT", 25, 0)
    otherEditBox:SetPoint("RIGHT", frame, "RIGHT", -15, 0)
    otherEditBox:SetPoint("TOP", otherLabel, "BOTTOM")
    otherEditBox:SetScript(
        "OnTextChanged",
        function(self)
            local last_award =
            EPGP.db.profile.last_awards[self:GetText()]
            if last_award then
                frame.editBox:SetText(last_award)
            end
        end)

    local label = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    label:SetText(L["Value"])
    label:SetPoint("LEFT", reasonLabel)
    label:SetPoint("TOP", otherEditBox, "BOTTOM")

    local button = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    button:SetNormalFontObject("GameFontNormalSmall")
    button:SetHighlightFontObject("GameFontHighlightSmall")
    button:SetDisabledFontObject("GameFontDisableSmall")
    button:SetHeight(BUTTON_HEIGHT)
    button:SetText(L["Award EP"])
    button:SetWidth(button:GetTextWidth() + BUTTON_TEXT_PADDING)
    button:SetPoint("RIGHT", otherEditBox, "RIGHT")
    button:SetPoint("TOP", label, "BOTTOM")

    local editBox = CreateFrame("EditBox", "$parentEPControlEditBox",
        frame, "InputBoxTemplate")
    editBox:SetFontObject("GameFontHighlightSmall")
    editBox:SetHeight(24)
    editBox:SetAutoFocus(false)
    editBox:SetPoint("LEFT", frame, "LEFT", 25, 0)
    editBox:SetPoint("RIGHT", button, "LEFT")
    editBox:SetPoint("TOP", label, "BOTTOM")

    local function EnabledStatus(self)
        local reason = UIDropDownMenu_GetText(dropDown)
        if reason == L["Other"] then
            reason = otherEditBox:GetText()
        end
        local amount = editBox:GetNumber()
        if EPGP:CanIncEPBy(reason, amount) then
            self:Enable()
        else
            self:Disable()
        end
    end

    button:SetScript("OnUpdate", EnabledStatus)

    if withRecurring then
      local recurring =
        CreateFrame("CheckButton", nil, frame, "UICheckButtonTemplate")
      recurring:SetWidth(20)
      recurring:SetHeight(20)
      recurring:SetPoint("TOP", editBox, "BOTTOMLEFT")
      recurring:SetPoint("LEFT", reasonLabel)
      recurring:SetScript(
        "OnUpdate",
        function (self)
          if EPGP:RunningRecurringEP() then
            self:Enable()
          else
            EnabledStatus(self)
          end
        end)
  
      local label =
        frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
      label:SetText(L["Recurring"])
      label:SetPoint("LEFT", recurring, "RIGHT")
  
      local timePeriod =
        frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
      timePeriod:SetJustifyH("RIGHT")
  
      local incButton = CreateFrame("Button", nil, frame)
      incButton:SetNormalTexture(
        "Interface\\MainMenuBar\\UI-MainMenu-ScrollUpButton-Up")
      incButton:SetPushedTexture(
        "Interface\\MainMenuBar\\UI-MainMenu-ScrollUpButton-Down")
      incButton:SetDisabledTexture(
        "Interface\\MainMenuBar\\UI-MainMenu-ScrollUpButton-Disabled")
      incButton:SetWidth(24)
      incButton:SetHeight(24)
  
      local decButton = CreateFrame("Button", nil, frame)
      decButton:SetNormalTexture(
        "Interface\\MainMenuBar\\UI-MainMenu-ScrollDownButton-Up")
      decButton:SetPushedTexture(
        "Interface\\MainMenuBar\\UI-MainMenu-ScrollDownButton-Down")
      decButton:SetDisabledTexture(
        "Interface\\MainMenuBar\\UI-MainMenu-ScrollDownButton-Disabled")
      decButton:SetWidth(24)
      decButton:SetHeight(24)
  
      decButton:SetPoint("RIGHT", -15, 0)
      decButton:SetPoint("TOP", recurring, "TOP")
      incButton:SetPoint("RIGHT", decButton, "LEFT", 8, 0)
      timePeriod:SetPoint("RIGHT", incButton, "LEFT")
  
      function frame:UpdateTimeControls()
        local period_mins = EPGP:RecurringEPPeriodMinutes()
        local fmt, val = SecondsToTimeAbbrev(period_mins * 60)
        timePeriod:SetText(fmt:format(val))
        recurring:SetChecked(EPGP:RunningRecurringEP())
        if period_mins == 1 or EPGP:RunningRecurringEP() then
          decButton:Disable()
        else
          decButton:Enable()
        end
        if EPGP:RunningRecurringEP() then
          incButton:Disable()
        else
          incButton:Enable()
        end
      end
  
      incButton:SetScript(
        "OnClick",
        function(self)
          local period_mins = EPGP:RecurringEPPeriodMinutes()
          EPGP:RecurringEPPeriodMinutes(period_mins + 1)
          self:GetParent():UpdateTimeControls()
        end)
  
      decButton:SetScript(
        "OnClick",
        function(self)
          local period_mins = EPGP:RecurringEPPeriodMinutes()
          EPGP:RecurringEPPeriodMinutes(period_mins - 1)
          self:GetParent():UpdateTimeControls()
        end)
  
      frame.recurring = recurring
      frame.incButton = incButton
      frame.decButton = decButton
    end
  
    frame:SetHeight(
      reasonLabel:GetHeight() +
      dropDown:GetHeight() +
      otherLabel:GetHeight() +
      otherEditBox:GetHeight() +
      label:GetHeight() +
      button:GetHeight() +
      (withRecurring and frame.recurring:GetHeight() or 0))
  
    frame.reasonLabel = reasonLabel
    frame.dropDown = dropDown
    frame.otherLabel = otherLabel
    frame.otherEditBox = otherEditBox
    frame.label = label
    frame.editBox = editBox
    frame.button = button
  
    frame:SetScript(
      "OnShow",
      function(self)
        self.editBox:SetText("")
        UIDropDownMenu_ClearAll(self.dropDown)
        self.otherLabel:SetAlpha(0.25)
        self.otherEditBox:SetAlpha(0.25)
        self.otherEditBox:EnableKeyboard(false)
        self.otherEditBox:EnableMouse(false)
        if self.UpdateTimeControls then
          self:UpdateTimeControls()
        end
      end)
  end
  
  local function AddEPControls2(frame, withRecurring)
    local reasonLabel =
      frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    reasonLabel:SetText("Причина GP")
    reasonLabel:SetPoint("TOPLEFT")
  
    local dropDown = CreateFrame("Frame", "$parentEPControlDropDown",
                                 frame, "UIDropDownMenuTemplate")
    dropDown:EnableMouse(true)
    UIDropDownMenu_Initialize(dropDown, EPGPSideFrameEPDropDown_Initialize)
    UIDropDownMenu_SetWidth(dropDown, 150)
    UIDropDownMenu_JustifyText(dropDown, "LEFT")
    dropDown:SetPoint("TOPLEFT", reasonLabel, "BOTTOMLEFT")
  
    local otherLabel =
      frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    otherLabel:SetText(L["Other"])
    otherLabel:SetPoint("LEFT", reasonLabel)
    otherLabel:SetPoint("TOP", dropDown, "BOTTOM")
  
    local otherEditBox = CreateFrame("EditBox", "$parentEPControlOtherEditBox",
                                     frame, "InputBoxTemplate")
    otherEditBox:SetFontObject("GameFontHighlightSmall")
    otherEditBox:SetHeight(24)
    otherEditBox:SetAutoFocus(false)
    otherEditBox:SetPoint("LEFT", frame, "LEFT", 25, 0)
    otherEditBox:SetPoint("RIGHT", frame, "RIGHT", -15, 0)
    otherEditBox:SetPoint("TOP", otherLabel, "BOTTOM")
    otherEditBox:SetScript(
      "OnTextChanged",
      function(self)
        local last_award =
          EPGP.db.profile.last_awards[self:GetText()]
        if last_award then
          frame.editBox:SetText(last_award)
        end
      end)
  
    local label = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    label:SetText(L["Value"])
    label:SetPoint("LEFT", reasonLabel)
    label:SetPoint("TOP", otherEditBox, "BOTTOM")
  
    local button = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    button:SetNormalFontObject("GameFontNormalSmall")
    button:SetHighlightFontObject("GameFontHighlightSmall")
    button:SetDisabledFontObject("GameFontDisableSmall")
    button:SetHeight(BUTTON_HEIGHT)
    button:SetText("Начислить GP")
    button:SetWidth(button:GetTextWidth() + BUTTON_TEXT_PADDING)
    button:SetPoint("RIGHT", otherEditBox, "RIGHT")
    button:SetPoint("TOP", label, "BOTTOM")
  
    local editBox = CreateFrame("EditBox", "$parentEPControlEditBox",
                                frame, "InputBoxTemplate")
    editBox:SetFontObject("GameFontHighlightSmall")
    editBox:SetHeight(24)
    editBox:SetAutoFocus(false)
    editBox:SetPoint("LEFT", frame, "LEFT", 25, 0)
    editBox:SetPoint("RIGHT", button, "LEFT")
    editBox:SetPoint("TOP", label, "BOTTOM")
  
    local function EnabledStatus(self)
      local reason = UIDropDownMenu_GetText(dropDown)
      if reason == L["Other"] then
        reason = otherEditBox:GetText()
      end
      local amount = editBox:GetNumber()
      if EPGP:CanIncGPBy(reason, amount) then
        self:Enable()
      else
        self:Disable()
      end
    end
    button:SetScript("OnUpdate", EnabledStatus)
  
    if withRecurring then
      local recurring =
        CreateFrame("CheckButton", nil, frame, "UICheckButtonTemplate")
      recurring:SetWidth(20)
      recurring:SetHeight(20)
      recurring:SetPoint("TOP", editBox, "BOTTOMLEFT")
      recurring:SetPoint("LEFT", reasonLabel)
      recurring:SetScript(
        "OnUpdate",
        function (self)
          if EPGP:RunningRecurringGP() then
            self:Enable()
          else
            EnabledStatus(self)
          end
        end)


        local label =
        frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        label:SetText(L["Recurring"])
        label:SetPoint("LEFT", recurring, "RIGHT")

        local timePeriod =
        frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        timePeriod:SetJustifyH("RIGHT")

        local incButton = CreateFrame("Button", nil, frame)
        incButton:SetNormalTexture(
            "Interface\\MainMenuBar\\UI-MainMenu-ScrollUpButton-Up")
        incButton:SetPushedTexture(
            "Interface\\MainMenuBar\\UI-MainMenu-ScrollUpButton-Down")
        incButton:SetDisabledTexture(
            "Interface\\MainMenuBar\\UI-MainMenu-ScrollUpButton-Disabled")
        incButton:SetWidth(24)
        incButton:SetHeight(24)

        local decButton = CreateFrame("Button", nil, frame)
        decButton:SetNormalTexture(
            "Interface\\MainMenuBar\\UI-MainMenu-ScrollDownButton-Up")
        decButton:SetPushedTexture(
            "Interface\\MainMenuBar\\UI-MainMenu-ScrollDownButton-Down")
        decButton:SetDisabledTexture(
            "Interface\\MainMenuBar\\UI-MainMenu-ScrollDownButton-Disabled")
        decButton:SetWidth(24)
        decButton:SetHeight(24)

        decButton:SetPoint("RIGHT", -15, 0)
        decButton:SetPoint("TOP", recurring, "TOP")
        incButton:SetPoint("RIGHT", decButton, "LEFT", 8, 0)
        timePeriod:SetPoint("RIGHT", incButton, "LEFT")

        function frame:UpdateTimeControls()
            local period_mins = EPGP:RecurringEPPeriodMinutes()
            local fmt, val = SecondsToTimeAbbrev(period_mins * 60)
            timePeriod:SetText(fmt:format(val))
            recurring:SetChecked(EPGP:RunningRecurringEP())
            if period_mins == 1 or EPGP:RunningRecurringEP() then
                decButton:Disable()
            else
                decButton:Enable()
            end
            if EPGP:RunningRecurringEP() then
                incButton:Disable()
            else
                incButton:Enable()
            end
        end

        incButton:SetScript(
            "OnClick",
            function(self)
                local period_mins = EPGP:RecurringEPPeriodMinutes()
                EPGP:RecurringEPPeriodMinutes(period_mins + 1)
                self:GetParent():UpdateTimeControls()
            end)

        decButton:SetScript(
            "OnClick",
            function(self)
                local period_mins = EPGP:RecurringEPPeriodMinutes()
                EPGP:RecurringEPPeriodMinutes(period_mins - 1)
                self:GetParent():UpdateTimeControls()
            end)

        frame.recurring = recurring
        frame.incButton = incButton
        frame.decButton = decButton
    end

    frame:SetHeight(
        reasonLabel:GetHeight() +
        dropDown:GetHeight() +
        otherLabel:GetHeight() +
        otherEditBox:GetHeight() +
        label:GetHeight() +
        button:GetHeight() +
        (withRecurring and frame.recurring:GetHeight() or 0))

    frame.reasonLabel = reasonLabel
    frame.dropDown = dropDown
    frame.otherLabel = otherLabel
    frame.otherEditBox = otherEditBox
    frame.label = label
    frame.editBox = editBox
    frame.button = button

    frame:SetScript(
        "OnShow",
        function(self)
            self.editBox:SetText("")
            UIDropDownMenu_ClearAll(self.dropDown)
            self.otherLabel:SetAlpha(0.25)
            self.otherEditBox:SetAlpha(0.25)
            self.otherEditBox:EnableKeyboard(false)
            self.otherEditBox:EnableMouse(false)
            if self.UpdateTimeControls then
                self:UpdateTimeControls()
            end
        end)
end

local function CreateEPGPSideFrame(self)
    local f = CreateFrame("Frame", "EPGPSideFrame", EPGPFrame)
    table.insert(SIDEFRAMES, f)
    f:EnableMouse(true)

    f:Hide()
    f:SetWidth(225)
    f:SetHeight(255)
    f:SetPoint("TOPLEFT", EPGPFrame, "TOPRIGHT", -33, -20)

    local h = f:CreateTexture(nil, "ARTWORK")
    h:SetTexture("Interface\\DialogFrame\\UI-DialogBox-Header")
    h:SetWidth(300)
    h:SetHeight(68)
    h:SetPoint("TOP", -9, 12)

    f.title = f:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    f.title:SetPoint("TOP", h, "TOP", 0, -15)

    local t = f:CreateTexture(nil, "OVERLAY")
    t:SetTexture("Interface\\DialogFrame\\UI-DialogBox-Corner")
    t:SetWidth(32)
    t:SetHeight(32)
    t:SetPoint("TOPRIGHT", f, "TOPRIGHT", -6, -7)

    f:SetBackdrop(
        {
            bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
            edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
            tile = true,
            tileSize = 32,
            edgeSize = 32,
            insets = { left = 11, right = 12, top = 12, bottom = 11 }
        })

    local cb = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    cb:SetPoint("TOPRIGHT", f, "TOPRIGHT", -2, -3)

    local gpFrame = CreateFrame("Frame", nil, f)
    gpFrame:EnableMouse(true)
    gpFrame:SetPoint("TOPLEFT", f, "TOPLEFT", 15, -30)
    gpFrame:SetPoint("TOPRIGHT", f, "TOPRIGHT", -15, -30)
    AddGPControls(gpFrame)
    gpFrame.button:SetScript(
        "OnClick",
        function(self)
            EPGP:IncGPBy(f.name,
                UIDropDownMenu_GetText(gpFrame.dropDown),
                gpFrame.editBox:GetNumber())
        end)

    local epFrame = CreateFrame("Frame", nil, f)
    epFrame:EnableMouse(true)
    epFrame:SetPoint("TOPLEFT", gpFrame, "BOTTOMLEFT", 0, -15)
    epFrame:SetPoint("TOPRIGHT", gpFrame, "BOTTOMRIGHT", 0, -15)
    AddEPControls(epFrame)
    epFrame.button:SetScript(
        "OnClick",
        function(self)
            local reason = UIDropDownMenu_GetText(epFrame.dropDown)
            if reason == L["Other"] then
                reason = epFrame.otherEditBox:GetText()
            end
            local amount = epFrame.editBox:GetNumber()
            EPGP:IncEPBy(f.name, reason, amount)
        end)

    f:SetScript(
        "OnShow",
        function(self)
            self.title:SetText(self.name)
        end)
end

local function CreateEPGPSideFrame2()
    local f = CreateFrame("Frame", "EPGPSideFrame2", EPGPFrame)
    table.insert(SIDEFRAMES, f)
    f:EnableMouse(true)

    f:Hide()
    f:SetWidth(225)
    f:SetHeight(165)
    f:SetPoint("BOTTOMLEFT", EPGPFrame, "BOTTOMRIGHT", -33, 72)

    f:SetBackdrop(
        {
            bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
            edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
            tile = true,
            tileSize = 32,
            edgeSize = 32,
            insets = { left = 11, right = 12, top = 12, bottom = 11 }
        })

    local cb = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    cb:SetPoint("TOPRIGHT", f, "TOPRIGHT", -2, -3)

    local epFrame = CreateFrame("Frame", nil, f)
    epFrame:EnableMouse(true)
    epFrame:SetPoint("TOPLEFT", f, "TOPLEFT", 15, -15)
    epFrame:SetPoint("TOPRIGHT", f, "TOPRIGHT", -15, -15)
    AddEPControls(epFrame, true)
    epFrame.button:SetScript(
        "OnClick",
        function(self)
            local reason = UIDropDownMenu_GetText(epFrame.dropDown)
            if reason == L["Other"] then
                reason = epFrame.otherEditBox:GetText()
            end
            local amount = epFrame.editBox:GetNumber()
            if EPGP:CanMassAwardEP() then
                EPGP:IncMassEPBy(reason, amount)
            end
        end)
    epFrame.button:SetScript("OnUpdate", function(self)
        local reason = UIDropDownMenu_GetText(epFrame.dropDown)
        if reason == L["Other"] then
            reason = epFrame.otherEditBox:GetText()
        end
        if EPGP:CanQueueMassEP(reason, epFrame.editBox:GetNumber()) then
            self:Enable()
        else
            self:Disable()
        end
    end)

    epFrame.recurring:SetScript("OnUpdate", function(self)
        local reason = UIDropDownMenu_GetText(epFrame.dropDown)
        if reason == L["Other"] then
            reason = epFrame.otherEditBox:GetText()
        end
        if EPGP:RunningRecurringEP() or
            (EPGP:CanQueueMassEP(reason, epFrame.editBox:GetNumber())) then
            self:Enable()
        else
            self:Disable()
        end
    end)
    epFrame.recurring:SetScript(
        "OnClick",
        function(self)
            if not EPGP:RunningRecurringEP() then
                if not EPGP:CanMassAwardEP() then
                    return
                end
                local reason = UIDropDownMenu_GetText(epFrame.dropDown)
                if reason == L["Other"] then
                    reason = epFrame.otherEditBox:GetText()
                end
                local amount = epFrame.editBox:GetNumber()
                EPGP:StartRecurringEP(reason, amount)
            else
                EPGP:StopRecurringEP()
            end
            self:GetParent():UpdateTimeControls()
        end)
end
local function CreateEPGPSideFrame3()
    local f = CreateFrame("Frame", "EPGPSideFrame3", EPGPFrame)
    table.insert(SIDEFRAMES, f)
    f:EnableMouse(true)
  
    f:Hide()
    f:SetWidth(225)
    f:SetHeight(165)
    f:SetPoint("BOTTOMLEFT", EPGPFrame, "BOTTOMRIGHT", -33, 72)
  
    f:SetBackdrop(
      {
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true,
        tileSize = 32,
        edgeSize = 32,
        insets = { left=11, right=12, top=12, bottom=11 }
      })
  
    local cb = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    cb:SetPoint("TOPRIGHT", f, "TOPRIGHT", -2, -3)
  
    local epFrame = CreateFrame("Frame", nil, f)
    epFrame:EnableMouse(true)
    epFrame:SetPoint("TOPLEFT", f, "TOPLEFT", 15, -15)
    epFrame:SetPoint("TOPRIGHT", f, "TOPRIGHT", -15, -15)
    AddEPControls2(epFrame, true)
    epFrame.button:SetScript(
      "OnClick",
      function(self)
        local reason = UIDropDownMenu_GetText(epFrame.dropDown)
        if reason == L["Other"] then
          reason = epFrame.otherEditBox:GetText()
        end
        local amount = epFrame.editBox:GetNumber()
        EPGP:IncMassGPBy(reason, amount)
      end)
  
    epFrame.recurring:SetScript(
      "OnClick",
      function(self)
        if not EPGP:RunningRecurringGP() then
          local reason = UIDropDownMenu_GetText(epFrame.dropDown)
          if reason == L["Other"] then
            reason = epFrame.otherEditBox:GetText()
          end
          local amount = epFrame.editBox:GetNumber()
          EPGP:StartRecurringGP(reason, amount)
        else
          EPGP:StopRecurringEP()
        end
        self:GetParent():UpdateTimeControls()
      end)
  end

local function CreateEPGPBossAwardFrame()
    if EPGPBossAwardFrame then return end
    local f = CreateFrame("Frame", "EPGPBossAwardFrame", EPGPFrame)
    EPGPBossAwardFrame = f
    table.insert(SIDEFRAMES, f)
    f:Hide()
    f:EnableMouse(true)
    f:SetWidth(384)
    f:SetHeight(512)
    f:SetPoint("TOPLEFT", EPGPFrame, "TOPRIGHT", -33, -20)

    local h = f:CreateTexture(nil, "ARTWORK")
    h:SetTexture("Interface\\DialogFrame\\UI-DialogBox-Header")
    h:SetWidth(340)
    h:SetHeight(68)
    h:SetPoint("TOP", -9, 12)

    local title=f:CreateFontString(nil,"ARTWORK","GameFontNormal")
    title:SetPoint("TOP",h,"TOP",0,-15)
    title:SetText("Начисление за боссов")

    local t = f:CreateTexture(nil, "OVERLAY")
    t:SetTexture("Interface\\DialogFrame\\UI-DialogBox-Corner")
    t:SetWidth(32)
    t:SetHeight(32)
    t:SetPoint("TOPRIGHT", f, "TOPRIGHT", -6, -7)

    f:SetBackdrop({
       bgFile="Interface\\DialogFrame\\UI-DialogBox-Background",
       edgeFile="Interface\\DialogFrame\\UI-DialogBox-Border",
       tile=true, tileSize=32, edgeSize=32,
       insets={left=11,right=12,top=12,bottom=11}})
    f:SetBackdropColor(0, 0, 0, 0.94)
    f:SetBackdropBorderColor(0.65, 0.5, 0.28, 1)

    local close=CreateFrame("Button",nil,f,"UIPanelCloseButton")
    close:SetPoint("TOPRIGHT",f,"TOPRIGHT",-2,-3)

    local sectionsByKey = {}
    for _,section in ipairs(EPGPBL_BossRewards or {}) do
      sectionsByKey[section.key] = section
    end
    local columns = {
      {"bc25", "icc25", "za10"},
      {"rs25", "icc25h", "kara10h"},
    }
    for columnIndex,keys in ipairs(columns) do
      local left = columnIndex == 1 and 16 or 201
      local cursor = 37
      for _,key in ipairs(keys) do
        local section = sectionsByKey[key]
        if section then
          local header = f:CreateFontString(nil,"ARTWORK","GameFontNormalSmall")
          header:SetPoint("TOPLEFT",f,"TOPLEFT",left,-cursor)
          header:SetWidth(166)
          header:SetHeight(16)
          header:SetJustifyH("CENTER")
          header:SetText(section.title)
          cursor = cursor + 17
          for _,boss in ipairs(section.bosses) do
            local b = CreateFrame("Button",nil,f,"UIPanelButtonTemplate")
            b:SetNormalFontObject("GameFontNormalSmall")
            b:SetWidth(166)
            b:SetHeight(16)
            b:SetPoint("TOPLEFT",f,"TOPLEFT",left,-cursor)
            b:SetText(boss[1] .. " - " .. boss[2])
            b:SetScript("OnClick",function()
              if not EPGP:IncMassEPBy(boss[1],boss[2]) then
                EPGP:Print("Не удалось начать начисление за "..boss[1])
              end
            end)
            cursor = cursor + 16
          end
          cursor = cursor + 5
        end
      end
    end
end

local function CreateEPGPQuickActions(award)
    local toggle=CreateFrame("Button",nil,award:GetParent(),"UIPanelButtonTemplate")
    toggle:SetWidth(18)
    toggle:SetHeight(20)
    toggle:SetText("v")
    toggle:SetPoint("BOTTOMLEFT",award,"TOPLEFT",0,3)

    local panel=CreateFrame("Frame","EPGPQuickActionsFrame",EPGPFrame)
    panel:SetWidth(325)
    panel:SetHeight(44)
    panel:SetPoint("TOPLEFT",award,"BOTTOMLEFT",0,-7)
    panel:EnableMouse(true)
    panel:Hide()
    panel:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true,
        tileSize = 32,
        edgeSize = 32,
        insets = { left = 11, right = 12, top = 12, bottom = 11 }
    })

    panel:SetBackdropColor(0, 0, 0, 0.94)
    panel:SetBackdropBorderColor(0.65, 0.5, 0.28, 1)
    local actions={
      {"Отмена", 8, 58, function(name)
         if not name then return false end
         local log=EPGP:GetModule("log")
         if log:CanUndo(name) then log:UndoLastAction(name); return true end
       end},
      {"Повторить", 70, 58, function(name)
         if not name then return false end
         local log=EPGP:GetModule("log")
         if log:CanRedo(name) then log:RedoLastUndo(name); return true end
       end},
      {"-50", 132, 44, function(name)
         return name and EPGP:QueueEPBy(name,"слак/масло/фласка",-50)
       end},
      {"-100", 180, 44, function(name)
         return name and EPGP:QueueEPBy(name,"вайп",-100)
       end},
      {"Пунктуальность", 228, 89, function()
         return EPGP:IncMassEPBy("Пунктуальность",50)
       end},
    }
    for _,item in ipairs(actions) do
      local b=CreateFrame("Button",nil,panel,"UIPanelButtonTemplate")
      b:SetWidth(item[3]); b:SetHeight(20)
      b:SetPoint("TOPLEFT",panel,"TOPLEFT",item[2],-12)
      b:SetText(item[1])
      b:SetScript("OnClick",function()
        local ok,done=pcall(item[4], EPGPSideFrame and EPGPSideFrame.name)
        if not ok or not done then
          EPGP:Print("Действие не выполнено: выберите игрока и проверьте доступность операции.")
        end
      end)
    end
    toggle:SetScript("OnClick",function()
       if panel:IsShown() then panel:Hide() else panel:Show() end
    end)
end

local function CreateEPGPFrameStandings()
    -- Make the show everyone checkbox
    local f = CreateFrame("Frame", nil, EPGPFrame)
    f:SetHeight(28)
    f:SetPoint("TOPRIGHT", EPGPFrame, "TOPRIGHT", -42, -38)

    local tr = f:CreateTexture(nil, "BACKGROUND")
    tr:SetTexture("Interface\\ClassTrainerFrame\\UI-ClassTrainer-FilterBorder")
    tr:SetWidth(12)
    tr:SetHeight(28)
    tr:SetPoint("TOPRIGHT")
    tr:SetTexCoord(0.90625, 1, 0, 1)

    local tl = f:CreateTexture(nil, "BACKGROUND")
    tl:SetTexture("Interface\\ClassTrainerFrame\\UI-ClassTrainer-FilterBorder")
    tl:SetWidth(12)
    tl:SetHeight(28)
    tl:SetPoint("TOPLEFT")
    tl:SetTexCoord(0, 0.09375, 0, 1)

    local tm = f:CreateTexture(nil, "BACKGROUND")
    tm:SetTexture("Interface\\ClassTrainerFrame\\UI-ClassTrainer-FilterBorder")
    tm:SetHeight(28)
    tm:SetPoint("RIGHT", tr, "LEFT")
    tm:SetPoint("LEFT", tl, "RIGHT")
    tm:SetTexCoord(0.09375, 0.90625, 0, 1)

    local cb = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
    cb:SetWidth(20)
    cb:SetHeight(20)
    cb:SetPoint("RIGHT", f, "RIGHT", -8, 0)
    cb:SetScript(
        "OnShow",
        function(self)
            self:SetChecked(EPGP:StandingsShowEveryone())
        end)
    cb:SetScript(
        "OnClick",
        function(self)
            EPGP:StandingsShowEveryone(not not self:GetChecked())
        end)
    local t = cb:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    t:SetText(L["Show everyone"])
    t:SetPoint("RIGHT", cb, "LEFT", 0, 2)
    f:SetWidth(t:GetStringWidth() + 4 * tl:GetWidth() + cb:GetWidth())

    local function HideWhileNotInRaid(self)
        if UnitInRaid("player") then
            self:Show()
        else
            self:Hide()
        end
    end

    f:RegisterEvent("RAID_ROSTER_UPDATE")
    f:SetScript("OnEvent", HideWhileNotInRaid)
    f:SetScript("OnShow", HideWhileNotInRaid)

    -- Make the log frame
    CreateEPGPLogFrame()
    CreateEPGPPersonalLogFrame()
    CreateEPGPEPGraphFrame()

    -- Make the side frame
    CreateEPGPSideFrame()

    -- Make the second side frame
    CreateEPGPSideFrame2()
    CreateEPGPBossAwardFrame()

    -- Make the main frame
    local main = CreateFrame("Frame", nil, EPGPFrame)
    main:SetWidth(325)
    main:SetHeight(358)
    main:SetPoint("TOPLEFT", EPGPFrame, 19, -72)

    local award = CreateFrame("Button", nil, main, "UIPanelButtonTemplate")
    award:SetNormalFontObject("GameFontNormalSmall")
    award:SetHighlightFontObject("GameFontHighlightSmall")
    award:SetDisabledFontObject("GameFontDisableSmall")
    award:SetHeight(BUTTON_HEIGHT)
    award:SetPoint("BOTTOMLEFT")
    award:SetText(L["Mass EP Award"])
    award:SetWidth(award:GetTextWidth() + BUTTON_TEXT_PADDING)
    award:RegisterEvent("RAID_ROSTER_UPDATE")
    award:SetScript(
        "OnClick",
        function()
            ToggleOnlySideFrame(EPGPSideFrame2)
        end)
    award:SetScript("OnUpdate", function(self)
        if EPGP:CanMassAwardEP() then
            self:Enable()
        else
            self:Disable()
        end
    end)
    CreateEPGPQuickActions(award)
    local bossToggle=CreateFrame("Button",nil,EPGPFrame,"UIPanelButtonTemplate")
    bossToggle:SetWidth(18)
    bossToggle:SetHeight(20)
    bossToggle:SetText(">")
    bossToggle:SetPoint("TOP",EPGPFrame.closeButton,"BOTTOM",0,-3)
    bossToggle:SetScript("OnClick",function() ToggleOnlySideFrame(EPGPBossAwardFrame) end)
    local log = CreateFrame("Button", nil, main, "UIPanelButtonTemplate")
    log:SetNormalFontObject("GameFontNormalSmall")
    log:SetHighlightFontObject("GameFontHighlightSmall")
    log:SetDisabledFontObject("GameFontDisableSmall")
    log:SetHeight(BUTTON_HEIGHT)
    log:SetPoint("BOTTOMRIGHT")
    log:SetText(GUILD_BANK_LOG)
    log:SetWidth(log:GetTextWidth() + BUTTON_TEXT_PADDING)
    log:SetScript(
        "OnClick",
        function(self, button, down)
            ToggleOnlySideFrame(EPGPLogFrame)
        end)

    local personalLog = CreateFrame("Button", nil, main, "UIPanelButtonTemplate")
    personalLog:SetNormalFontObject("GameFontNormalSmall")
    personalLog:SetHighlightFontObject("GameFontHighlightSmall")
    personalLog:SetDisabledFontObject("GameFontDisableSmall")
    personalLog:SetHeight(BUTTON_HEIGHT)
    personalLog:SetWidth(log:GetWidth())
    personalLog:SetText("ЛЖ")
    personalLog:SetPoint("BOTTOMRIGHT", log, "TOPRIGHT", 0, 4)
    personalLog:SetScript("OnClick", function()
        local name
        if EPGPSideFrame.name then
            name = EPGPSideFrame.name
        elseif UnitExists("target") and UnitIsPlayer("target") then
            name = UnitName("target")
        end
        name = name or UnitName("player")
        EPGPPersonalLogFrame:OpenFor(name)
    end)

    local epGraph = CreateFrame("Button", nil, main, "UIPanelButtonTemplate")
    epGraph:SetNormalFontObject("GameFontNormalSmall")
    epGraph:SetHighlightFontObject("GameFontHighlightSmall")
    epGraph:SetDisabledFontObject("GameFontDisableSmall")
    epGraph:SetHeight(BUTTON_HEIGHT)
    epGraph:SetWidth(46)
    epGraph:SetText("Гр")
    epGraph:SetPoint("RIGHT", personalLog, "LEFT", -4, 0)
    epGraph:SetScript("OnClick", function()
        local name
        if EPGPSideFrame.name then
            name = EPGPSideFrame.name
        elseif UnitExists("target") and UnitIsPlayer("target") then
            name = UnitName("target")
        end
        EPGPEPGraphFrame:OpenFor(name or UnitName("player"))
    end)

    local decay = CreateFrame("Button", nil, main, "UIPanelButtonTemplate")
    decay:SetNormalFontObject("GameFontNormalSmall")
    decay:SetHighlightFontObject("GameFontHighlightSmall")
    decay:SetDisabledFontObject("GameFontDisableSmall")
    decay:SetHeight(BUTTON_HEIGHT)
    decay:SetPoint("RIGHT", log, "LEFT")
    decay:SetText(L["Decay"])
    decay:SetWidth(decay:GetTextWidth() + BUTTON_TEXT_PADDING)
    decay:SetScript(
        "OnClick",
        function(self, button, down)
            StaticPopup_Show("EPGP_DECAY_EPGP", EPGP:GetDecayPercent())
        end)
    decay:SetScript(
        "OnUpdate",
        function(self)
            if EPGP:CanDecayEPGP() then
                self:Enable()
            else
                self:Enable()
            end
        end)

    local fontHeight = select(2, GameFontNormal:GetFont())

    local recurringTime = main:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    recurringTime:SetHeight(fontHeight)
    recurringTime:SetJustifyH("CENTER")
    recurringTime:SetPoint("LEFT", award, "RIGHT")
    recurringTime:SetPoint("RIGHT", decay, "LEFT")
    recurringTime:Hide()
    function recurringTime:StartRecurringAward()
        self:Show()
    end

    function recurringTime:ResumeRecurringAward()
        self:Show()
    end

    function recurringTime:StopRecurringAward()
        self:Hide()
    end

    function recurringTime:RecurringAwardUpdate(
      event_type, reason, amount, time_left)
        local fmt, val = SecondsToTimeAbbrev(time_left)
        self:SetFormattedText(L["Next award in "] .. fmt, val)
    end

    EPGP.RegisterCallback(recurringTime, "StartRecurringAward")
    EPGP.RegisterCallback(recurringTime, "ResumeRecurringAward")
    EPGP.RegisterCallback(recurringTime, "StopRecurringAward")
    EPGP.RegisterCallback(recurringTime, "RecurringAwardUpdate")

    -- Make the status text
    local statusText = main:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    statusText:SetHeight(fontHeight)
    statusText:SetJustifyH("CENTER")
    statusText:SetPoint("CENTER", main, "TOP", -67, 20)

    function statusText:TextUpdate()
        local name = UnitName("player")
        local ep = name and EPGP:GetEPGP(name) or 0
        self:SetFormattedText("Ваше ЕП: |cFFFFFFFF%d|r", ep or 0)
    end

    EPGP.RegisterCallback(statusText, "StandingsChanged", "TextUpdate")

    -- Make the mode text
    local modeText = main:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    modeText:SetHeight(fontHeight)
    modeText:SetJustifyH("CENTER")
    modeText:SetPoint("BOTTOMLEFT", award, "TOPLEFT", 0, fontHeight)
    modeText:SetPoint("BOTTOMRIGHT", log, "TOPRIGHT", 0, fontHeight)

    function modeText:TextUpdate()
        local mode
        if UnitInRaid("player") then
            mode = "|cFFFF0000" .. RAID .. "|r"
        else
            mode = "|cFF00FF00" .. GUILD .. "|r"
        end
        self:SetFormattedText("%s (%s)", mode,
            "|cFFFFFFFF" .. EPGP:GetNumMembersInAwardList() .. "|r")
    end

    EPGP.RegisterCallback(modeText, "StandingsChanged", "TextUpdate")

    -- Make the table frame
    local tabl = CreateFrame("Frame", nil, main)
    tabl:SetPoint("TOPLEFT")
    tabl:SetPoint("TOPRIGHT")
    tabl:SetPoint("BOTTOM", modeText, "TOP")
    -- Also hook the status texts to update on show
    tabl:SetScript(
        "OnShow",
        function(self)
            statusText:TextUpdate()
            modeText:TextUpdate()
        end)

    -- Populate the table
    CreateTable(tabl,
        { "Ник", "ЕП" },
        { 0, 64 },
        { "LEFT", "RIGHT" },
        27) -- The scrollBarWidth

    -- Make the scrollbar
    local rowFrame = tabl.rowFrame
    rowFrame.needUpdate = true
    local scrollBar = CreateFrame("ScrollFrame", "EPGPScrollFrame",
        rowFrame, "FauxScrollFrameTemplateLight")
    scrollBar:SetWidth(rowFrame:GetWidth())
    scrollBar:SetPoint("TOPRIGHT", rowFrame, "TOPRIGHT", 0, -2)
    scrollBar:SetPoint("BOTTOMRIGHT")

    -- Make all our rows have a check on them and setup the OnClick
    -- handler for each row.
    for i, r in ipairs(rowFrame.rows) do
        r.check = CreateFrame("Frame", nil, r)
        r.check:SetWidth(34)
        r.check:SetHeight(16)
        r.check:SetPoint("RIGHT", r.cells[2], "LEFT", -6, 0)
        r.check:SetBackdrop({
            bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = false, edgeSize = 10,
            insets = { left = 2, right = 2, top = 2, bottom = 2 }
        })
        r.check:SetBackdropColor(0.28, 0.16, 0.06, 0.85)
        r.check:SetBackdropBorderColor(1.0, 0.54, 0.18, 0.95)
        local standbyText = r.check:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        standbyText:SetPoint("CENTER", r.check, "CENTER", 0, 0)
        standbyText:SetText("Зам")
        standbyText:SetTextColor(1.0, 0.67, 0.23)
        r.check.label = standbyText
        r.raidCheck = CreateFrame("Frame", nil, r)
        r.raidCheck:SetWidth(36)
        r.raidCheck:SetHeight(16)
        r.raidCheck:SetPoint("RIGHT", r.cells[2], "LEFT", -6, 0)
        r.raidCheck:SetBackdrop({
            bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = false, edgeSize = 10,
            insets = { left = 2, right = 2, top = 2, bottom = 2 }
        })
        r.raidCheck:SetBackdropColor(0.10, 0.24, 0.18, 0.85)
        r.raidCheck:SetBackdropBorderColor(0.32, 0.85, 0.56, 0.95)
        local raidText = r.raidCheck:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        raidText:SetPoint("CENTER", r.raidCheck, "CENTER", 0, 0)
        raidText:SetText("Рейд")
        raidText:SetTextColor(0.54, 1.0, 0.67)
        r.raidCheck.label = raidText
        r.excludeCheck = CreateFrame("Frame", nil, r)
        r.excludeCheck:SetWidth(30)
        r.excludeCheck:SetHeight(16)
        r.excludeCheck:SetBackdrop({bgFile="Interface\\Tooltips\\UI-Tooltip-Background",
          edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",
          tile=false,edgeSize=10,
          insets={left=2,right=2,top=2,bottom=2}})
        r.excludeCheck:SetBackdropColor(0.35,0.07,0.07,0.9)
        r.excludeCheck:SetBackdropBorderColor(1,0.18,0.18,0.95)
        local exText=r.excludeCheck:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
        exText:SetPoint("CENTER",r.excludeCheck,"CENTER",0,0)
        exText:SetText("Иск")
        exText:SetTextColor(1,0.35,0.35)
        r.nameWidth = r.cells[1]:GetWidth() - 44
        r.cells[1]:SetWidth(r.nameWidth)
        r.cells[2]:ClearAllPoints()
        r.cells[2]:SetPoint("RIGHT", r, "RIGHT", -5, 0)

        r:RegisterForClicks("LeftButtonDown", "MiddleButtonDown")
        r:SetScript(
            "OnClick",
            function(self, value)
                if value == "MiddleButton" and IsControlKeyDown() and IsShiftKeyDown() then
                    EPGP:ToggleExcludeMember(self.name)
                elseif IsShiftKeyDown() and value == "LeftButton" then
                    if EPGP:IsMemberInExtrasList(self.name) then
                        EPGP:DeSelectMember(self.name)
                    else
                        EPGP:SelectMember(self.name)
                    end
                else
                    if EPGPSideFrame.name ~= self.name then
                        self:LockHighlight()
                        EPGPSideFrame:Hide()
                        EPGPSideFrame.name = self.name
                        rowFrame.needUpdate = true
                    end
                    ToggleOnlySideFrame(EPGPSideFrame)
                end
            end)

        r:SetScript(
            "OnEnter",
            function(self)
                GameTooltip_SetDefaultAnchor(GameTooltip, self)
                GameTooltip:AddLine(GS:GetRank(self.name))
                if EPGP:GetNumAlts(self.name) > 0 then
                    GameTooltip:AddLine("\n" .. L["Alts"])
                    for i = 1, EPGP:GetNumAlts(self.name) do
                        GameTooltip:AddLine(EPGP:GetAlt(self.name, i), 1, 1, 1)
                    end
                end
                GameTooltip:ClearAllPoints()
                GameTooltip:SetPoint("TOPLEFT", self, "TOPRIGHT")
                GameTooltip:Show()
            end)
        r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end

    -- Hook up the headers
    tabl.headers[1]:SetScript(
        "OnClick", function(self) EPGP:StandingsSort("NAME") end)
    tabl.headers[2]:SetScript(
        "OnClick", function(self) EPGP:StandingsSort("EP") end)

    -- Install the update function on rowFrame.
    local function UpdateStandings()
    if not rowFrame.needUpdate then return end

    local offset = FauxScrollFrame_GetOffset(EPGPScrollFrame)
    local numMembers = EPGP:GetNumMembers()
    local numDisplayedMembers = math.min(#rowFrame.rows, numMembers - offset)
    local minEP = EPGP:GetMinEP()
    for i = 1, #rowFrame.rows do
        local row = rowFrame.rows[i]
        local j = i + offset
        if j <= numMembers then
            row.name = EPGP:GetMember(j)
            row.cells[1]:SetText(row.name)
            row.cells[1]:SetFontObject(GameFontHighlightSmall)
            local c = RAID_CLASS_COLORS[EPGP:GetClass(row.name)]
            row.cells[1]:SetTextColor(c.r, c.g, c.b)
            local ep = EPGP:GetEPGP(row.name)
            row.cells[2]:SetText(ep)
            row.check:Hide()
            row.raidCheck:Hide()
            row.excludeCheck:Hide()
            local isExtra = EPGP:IsMemberInExtrasList(row.name)
            local inRaid = UnitInRaid(row.name)
            local isExcluded=EPGP:IsMemberExcluded(row.name)
            local anchor=row.cells[2]
            local count=0
            if isExcluded then
                row.excludeCheck:ClearAllPoints()
                row.excludeCheck:SetPoint("RIGHT",anchor,"LEFT",-5,0)
                row.excludeCheck:Show()
                anchor=row.excludeCheck
                count=count+1
            end
            if inRaid then
                row.raidCheck:ClearAllPoints()
                row.raidCheck:SetPoint("RIGHT",anchor,"LEFT",-3,0)
                row.raidCheck:Show()
                anchor=row.raidCheck
                count=count+1
            end
            if isExtra then
                row.check:ClearAllPoints()
                row.check:SetPoint("RIGHT",anchor,"LEFT",-3,0)
                row.check:Show()
                count=count+1
            end
            row.cells[1]:SetWidth(math.max(60,row.nameWidth-count*33))
            row:SetAlpha(ep < minEP and 0.6 or 1)
            row:Show()
        else
            row:Hide()
        end
        -- Fix the highlighting of the rows
        if row.name == EPGPSideFrame.name then
            row:LockHighlight()
        else
            row:UnlockHighlight()
        end
    end

    FauxScrollFrame_Update(EPGPScrollFrame, numMembers, numDisplayedMembers,
        rowFrame.rowHeight, nil, nil, nil, nil,
        nil, nil, true)
    EPGPSideFrame:SetScript(
        "OnHide",
        function(self)
            rowFrame.needUpdate = true
            UpdateStandings()
        end)
    rowFrame.needUpdate = nil
end

    rowFrame:SetScript("OnUpdate", UpdateStandings)
    EPGP.RegisterCallback(rowFrame, "StandingsChanged",
        function() rowFrame.needUpdate = true end)
    rowFrame:SetScript("OnShow", UpdateStandings)
    scrollBar:SetScript(
        "OnVerticalScroll",
        function(self, value)
            rowFrame.needUpdate = true
            FauxScrollFrame_OnVerticalScroll(
                self, value, rowFrame.rowHeight, UpdateStandings)
        end)
end

function mod:OnEnable()
    if not EPGPFrame then
        CreateEPGPFrame()
        CreateEPGPFrameStandings()
        CreateEPGPExportImportFrame()
    end

    HideUIPanel(EPGPFrame)
    EPGPFrame:SetScript("OnShow", GuildRoster)
end
