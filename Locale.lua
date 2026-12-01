-- Enemy Tracker: localisation. English is complete and the fallback; Russian
-- overrides it. The language follows the game client unless chosen in the
-- options or with /et lang; ET.L is filled in place, so modules may keep a
-- reference to it.
local _, ET = ...

local EN = {
    ALERT_TITLE = "Nemesis detected!",
    ALERT_CLICK = "Click to target",
    ALERT_COMBAT = "In combat: click after combat to target",
    ALERT_UNTARGETABLE = "Targeting unavailable",
    TEST_NAME = "Testname",

    COUNTER = "Nemeses nearby: %d",
    COUNTER_TIP = "Click to see who is detected right now; click a name there to target them.",
    NEARBY_TITLE = "Detected right now",
    NEARBY_EMPTY = "Nobody detected",
    NEARBY_HINT = "Click a name to target",
    NEARBY_COMBAT = "In combat: targeting works again after combat",
    NEARBY_MORE = "+%d more",
    NEARBY_NOW = "now",
    NEARBY_AGO = "%ds ago",
    SRC_nameplate = "nameplate",
    SRC_target = "your target",
    SRC_mouseover = "mouseover",
    SRC_focus = "focus",
    SRC_group = "group",
    SRC_combatlog = "combat log",

    NEVER = "never",
    JUST_NOW = "just now",
    OWN_FACTION = "Your faction: no alerts, \"last seen\" is not shown.",
    MIN_AGO = "%d min ago",
    HOURS_AGO = "%d h ago",

    ADDED = "%s added to the blacklist.",
    ALREADY = "%s is already in the blacklist.",
    CONFIRM_UNSEEN = "%s has not been seen in this session (nearby, in your group or in chat), so the name cannot be confirmed. Check the spelling.\n\nAdd anyway?",
    INVALID_NAME = "Invalid character name: \"%s\". Enter the full name: First Surname (2-12 letters each).",
    NO_TARGET = "Target a player first (or use /et add First Surname).",
    TARGET_NOT_PLAYER = "Your target is not a player.",
    CANT_ADD_SELF = "You cannot add yourself.",
    REMOVED = "%s removed from the blacklist.",
    NOT_FOUND = "%s is not in the blacklist.",
    STATS_CLEARED = "Statistics for %s cleared.",
    CONFIRM_REMOVE = "Remove %s from the blacklist?\nAll statistics for this player will be deleted.",
    CONFIRM_CLEAR = "Clear kill statistics for %s?\n(The player stays in the blacklist; \"last seen\" is kept.)",
    SCAN_ON = "Scanning enabled.",
    SCAN_OFF = "Scanning disabled.",
    UNLOCKED = "Frames unlocked: drag the alert and counter anchors, then type /et lock.",
    LOCKED = "Frames locked.",
    POS_RESET = "Positions reset.",
    DEBUG_ON = "Debug logging enabled.",
    DEBUG_OFF = "Debug logging disabled.",
    COMBAT_BLOCKED = "Not possible in combat; try again after combat.",
    KILLED_BY = "%s killed you (recorded).",
    YOU_KILLED = "You killed %s (recorded).",
    LIST_HEADER = "Blacklist (%d):",
    LIST_EMPTY = "The blacklist is empty.",
    GROUP_CREATED = "Group created: %s. Give this ID to people you trust; with it they can join and see the shared list.",
    GROUP_JOINED = "Joined group %s. Lists are exchanged with members who are online.",
    GROUP_CHECKING = "Looking for group %s...",
    GROUP_NO_ANSWER = "Group %s: %d player(s) in its channel, but nobody answered. They may lack the addon or run an old version; the group is kept.",
    GROUP_CHECKING_SHORT = "checking...",
    GROUP_NOT_FOUND = "Group %s not found: nobody from it is online. Check the ID, or try again when a member is in the game.",
    GROUP_LEFT = "Left group %s.",
    GROUP_BAD_ID = "Not a valid group ID: \"%s\" (expected ET-XXXX-XXXX-XXXX). Check it for typos.",
    GROUP_ALREADY = "You are already in group %s.",
    GROUP_NOT_MEMBER = "You are not in group %s.",
    GROUP_LIMIT = "You can be in at most %d groups (each uses a chat channel slot).",
    GROUP_JOIN_FAILED = "Could not open the channel for group %s. Leave a chat channel and /reload.",
    GROUP_NONE = "You are not in any group. /et group create, or /et group join ID.",
    GROUP_LIST_HEADER = "Your groups:",
    GROUP_OWNER = "(created by you)",
    GROUP_ONLINE = "connected",
    GROUP_CONNECTING = "connecting...",
    GROUPS_TITLE = "Enemy Tracker - Groups",
    GROUPS_HINT = "Members share names, factions and descriptions. Click an ID and press Ctrl+C to copy it.",
    GROUP_SLOT_INFO = "%s · listed: %d · online: %d",
    GROUP_SLOT_EMPTY = "free slot",
    BTN_GROUPS = "Groups",
    BTN_CREATE_GROUP = "Create group",
    BTN_JOIN = "Join",
    GROUP_ID_LABEL = "Join a group by ID",
    YES = "Yes",
    NO = "No",
    OPT_LANGUAGE = "Language",
    LANG_auto = "Auto (game)",
    LANG_enUS = "English",
    LANG_ruRU = "Русский",
    LANG_SET = "Language: %s.",
    LANG_RELOAD = "Reload the interface so every window shows the new language?",
    LANG_USAGE = "Usage: /et lang auto | en | ru",
    BTN_RELOAD = "Reload",
    BTN_LATER = "Later",
    DESC_HINT = "Only what they did in the game: no insults and no personal information. Your groups see it.",
    BTN_LEAVE = "Leave",
    BTN_ADD_TO_MINE = "Add to my list",
    FROM_GROUP = "from a group",
    SHARED_BY = "Shared by %s",
    TOTAL_SHARED = "Mine: %d   From groups: %d   Shown: %d",
    DESC_SAVED = "Description for %s saved.",
    DESC_CLEARED = "Description for %s cleared.",
    SURNAME_CONFIRM = "Enemy Tracker: your blacklist has \"%s\" without a surname (saved by an older version).\nIs this player %s?",
    SURNAME_COMPLETED = "%s: surname added, statistics kept.",
    SURNAME_REJECTED = "%s will no longer be matched with \"%s\".",
    NO_SURNAME = "(no surname)",

    HELP = {
        "/et add [First Surname] - add player (no name = current target)",
        "/et remove First Surname - remove player (asks for confirmation)",
        "/et clear First Surname - clear kill statistics of a player",
        "/et note First Surname [text] - set the player's description (no text = clear)",
        "/et group [create | join ID | leave ID | list] - shared groups (no argument = window)",
        "/et lang auto | en | ru - addon language",
        "/et list - print the blacklist",
        "/et show - open the dashboard",
        "/et on | off | toggle - enable/disable scanning",
        "/et unlock | lock - move alerts and counter",
        "/et resetpos - reset frame positions",
        "/et test - show a test alert",
        "/et options - open settings",
        "/et debug - toggle diagnostic logging",
    },

    -- Dashboard
    DASH_TITLE = "Nemeses",
    COL_NAME = "Name",
    COL_KILLED_ME = "Killed me",
    COL_I_KILLED = "I killed",
    COL_LAST_SEEN = "Last seen",
    COL_ADDED = "Added",
    COL_DETECTIONS = "Seen",
    SEARCH = "Search by name",
    PH_NAME = "First Surname",
    PH_DESCRIPTION = "What did they do?",
    BTN_ADD = "Add",
    BTN_ADD_TARGET = "Add target",
    BTN_CLEAR = "Clear stats",
    BTN_REMOVE = "Remove",
    BTN_SAVE = "Save",
    DESCRIPTION = "Description",
    SCANNING = "Scanning",
    STATS_NOTE = "Kills count your (or your pet's) killing blows; deaths, the killing blow in your death recap, by a player you saw.",
    KILLER_ASK = "%s has killed you %d times in a short while.\nAdd them to your list?",
    OPT_COMBATLOG_UNAVAILABLE = "(not available on this client)",

    -- Minimap
    MINIMAP_TIP_LEFT = "Left-click: dashboard",
    MINIMAP_TIP_RIGHT = "Right-click: settings",
    MINIMAP_TIP_DRAG = "Drag: move button",

    -- Context menu
    MENU_ADD = "Add to Enemy Tracker",
    MENU_REMOVE = "Remove from Enemy Tracker",

    -- Options
    OPT_SCAN = "Enable scanning",
    OPT_VISUAL = "Visual alerts",
    OPT_SOUND = "Sound alerts",
    OPT_ALERT_MODE = "Alert about:",
    LOOKS_LINE = "Level %s %s",
    LOOKS_GUILD = "<%s>",
    ALERT_MODE_enemies = "Enemies only",
    ALERT_MODE_all = "Everyone",
    ALERT_MODE_none = "Nobody",
    OPT_SCALE = "Alert size",
    OPT_AUTOHIDE = "Auto-hide alert after (sec, 0 = never)",
    OPT_SOUND_CHOICE = "Sound:",
    OPT_CHANNEL = "Sound channel:",
    OPT_TEST_SOUND = "Test sound",
    OPT_TEST_ALERT = "Test alert",
    OPT_VOLUME_NOTE = "WoW cannot set the volume of a single sound. The alert plays on the selected channel; " ..
        "its loudness follows that channel's volume in Game Menu > System > Sound (currently %d%%).",
    OPT_COUNTER = "Show nearby counter",
    OPT_FLAGS = "Red flag next to blacklisted players in chat and tooltips",
    OPT_PLATE_MARKS = "Flag over listed players' nameplates",
    OPT_OLD_UI = "Old interface (flat dark windows)",
    STYLE_RELOAD = "Reload the interface to switch the windows' look?",
    FLAG_TOOLTIP = "Enemy Tracker: in your blacklist",
    FLAG_NO_DESCRIPTION = "In your blacklist (no description).",
    OPT_MINIMAP = "Show minimap button",
    OPT_COMBATLOG = "Use combat log as a detection source",
    OPT_GROUP = "Use group members and their targets as a detection source",
    OPT_LOCK = "Lock frames (uncheck to move alerts and counter)",
    OPT_RESETPOS = "Reset positions",
    OPT_DEBUG = "Diagnostic logging",
    OPT_NOTE_HEADER = "Description note",
    OPT_NOTE = "Show the description when an enemy is detected",
    OPT_NOTE_CORNER = "Corner:",
    OPT_NOTE_SCALE = "Note size",
    OPT_NOTE_DURATION = "Show for (sec, 0 = until clicked)",
    OPT_TEST_NOTE = "Test note",
    NOTE_TEST_TEXT = "Example: camps the flight master in Crossroads.",
    CORNER_BOTTOMRIGHT = "Bottom right",
    CORNER_BOTTOMLEFT = "Bottom left",
    CORNER_TOPRIGHT = "Top right",
    CORNER_TOPLEFT = "Top left",
    OPT_DETECTION_NOTE = "Detection uses nameplates (enable enemy/friendly nameplates), target, mouseover, focus, " ..
        "group members and their targets, and nearby combat log events. Players the client does not report " ..
        "cannot be detected.",

    CHANNEL_Master = "Master",
    CHANNEL_SFX = "Effects",
    CHANNEL_Music = "Music",
    CHANNEL_Ambience = "Ambience",
    CHANNEL_Dialog = "Dialog",

    SOUND_RAID_WARNING = "Raid warning",
    SOUND_READY_CHECK = "Ready check",
    SOUND_RAID_BOSS_EMOTE_WARNING = "Boss emote",
    SOUND_ALARM_CLOCK_WARNING_3 = "Alarm clock",
    SOUND_PVP_THROUGH_QUEUE = "PvP queue pop",
    SOUND_IG_PLAYER_INVITE = "Invite",
    SOUND_TELL_MESSAGE = "Whisper",

    MOVER_ALERTS = "Enemy Tracker alerts",
    MOVER_COUNTER = "Counter",
}

local RU = {
    ALERT_TITLE = "Обнаружен заклятый враг!",
    ALERT_CLICK = "Нажмите, чтобы взять в цель",
    ALERT_COMBAT = "В бою: нажмите после боя, чтобы взять в цель",
    ALERT_UNTARGETABLE = "Выбор цели недоступен",
    TEST_NAME = "Тестовый",

    COUNTER = "Врагов рядом: %d",
    COUNTER_TIP = "Нажмите, чтобы увидеть, кто обнаружен сейчас; нажмите на имя в списке, чтобы взять в цель.",
    NEARBY_TITLE = "Обнаружены сейчас",
    NEARBY_EMPTY = "Никого не обнаружено",
    NEARBY_HINT = "Нажмите на имя, чтобы взять в цель",
    NEARBY_COMBAT = "В бою: выбор цели заработает после боя",
    NEARBY_MORE = "и ещё %d",
    NEARBY_NOW = "сейчас",
    NEARBY_AGO = "%d с назад",
    SRC_nameplate = "табличка",
    SRC_target = "ваша цель",
    SRC_mouseover = "под курсором",
    SRC_focus = "фокус",
    SRC_group = "группа",
    SRC_combatlog = "журнал боя",

    NEVER = "никогда",
    JUST_NOW = "только что",
    OWN_FACTION = "Ваша фракция: без уведомлений, «замечен» не показывается.",
    MIN_AGO = "%d мин назад",
    HOURS_AGO = "%d ч назад",

    ADDED = "%s добавлен в чёрный список.",
    ALREADY = "%s уже в чёрном списке.",
    CONFIRM_UNSEEN = "%s не встречался в этой сессии (рядом, в группе или в чате), поэтому имя нельзя подтвердить. Проверьте написание.\n\nВсё равно добавить?",
    INVALID_NAME = "Некорректное имя персонажа: «%s». Введите полное имя: Имя Фамилия (по 2-12 букв).",
    NO_TARGET = "Сначала выберите игрока целью (или /et add Имя Фамилия).",
    TARGET_NOT_PLAYER = "Цель не является игроком.",
    CANT_ADD_SELF = "Нельзя добавить самого себя.",
    REMOVED = "%s удалён из чёрного списка.",
    NOT_FOUND = "%s нет в чёрном списке.",
    STATS_CLEARED = "Статистика %s очищена.",
    CONFIRM_REMOVE = "Удалить %s из чёрного списка?\nВся статистика по игроку будет удалена.",
    CONFIRM_CLEAR = "Очистить статистику убийств %s?\n(Игрок останется в списке; «замечен» сохранится.)",
    SCAN_ON = "Сканирование включено.",
    SCAN_OFF = "Сканирование выключено.",
    UNLOCKED = "Рамки разблокированы: перетащите якоря уведомлений и счётчика, затем /et lock.",
    LOCKED = "Рамки заблокированы.",
    POS_RESET = "Положение сброшено.",
    DEBUG_ON = "Диагностический лог включён.",
    DEBUG_OFF = "Диагностический лог выключен.",
    COMBAT_BLOCKED = "Недоступно в бою; повторите после боя.",
    KILLED_BY = "%s убил вас (засчитано).",
    YOU_KILLED = "Вы убили %s (засчитано).",
    LIST_HEADER = "Чёрный список (%d):",
    LIST_EMPTY = "Чёрный список пуст.",
    GROUP_CREATED = "Группа создана: %s. Дайте этот ID тем, кому доверяете: по нему можно войти и видеть общий список.",
    GROUP_JOINED = "Вы вошли в группу %s. Списки передаются между участниками онлайн.",
    GROUP_CHECKING = "Ищу группу %s...",
    GROUP_NO_ANSWER = "Группа %s: в её канале %d игрок(ов), но никто не ответил. Возможно, у них нет аддона или старая версия; группа сохранена.",
    GROUP_CHECKING_SHORT = "проверка...",
    GROUP_NOT_FOUND = "Группа %s не найдена: никого из неё нет онлайн. Проверьте ID или попробуйте, когда кто-то из участников будет в игре.",
    GROUP_LEFT = "Вы вышли из группы %s.",
    GROUP_BAD_ID = "Неверный ID группы: «%s» (ожидается ET-XXXX-XXXX-XXXX). Проверьте, нет ли опечатки.",
    GROUP_ALREADY = "Вы уже в группе %s.",
    GROUP_NOT_MEMBER = "Вы не состоите в группе %s.",
    GROUP_LIMIT = "Можно состоять не более чем в %d группах (каждая занимает слот канала чата).",
    GROUP_JOIN_FAILED = "Не удалось открыть канал группы %s. Выйдите из какого-нибудь канала чата и сделайте /reload.",
    GROUP_NONE = "Вы не состоите в группах. /et group create или /et group join ID.",
    GROUP_LIST_HEADER = "Ваши группы:",
    GROUP_OWNER = "(создана вами)",
    GROUP_ONLINE = "подключена",
    GROUP_CONNECTING = "подключение...",
    GROUPS_TITLE = "Enemy Tracker - группы",
    GROUPS_HINT = "Участники делятся именами, фракциями и описаниями. Щёлкните по ID и нажмите Ctrl+C, чтобы скопировать.",
    GROUP_SLOT_INFO = "%s · в списке: %d · онлайн: %d",
    GROUP_SLOT_EMPTY = "свободный слот",
    BTN_GROUPS = "Группы",
    BTN_CREATE_GROUP = "Создать группу",
    BTN_JOIN = "Вступить",
    GROUP_ID_LABEL = "Вступить в группу по ID",
    YES = "Да",
    NO = "Нет",
    OPT_LANGUAGE = "Язык",
    LANG_auto = "Авто (как в игре)",
    LANG_SET = "Язык: %s.",
    LANG_RELOAD = "Перезагрузить интерфейс, чтобы все окна были на новом языке?",
    LANG_USAGE = "Использование: /et lang auto | en | ru",
    BTN_RELOAD = "Перезагрузить",
    BTN_LATER = "Позже",
    DESC_HINT = "Только о том, что игрок делал в игре: без оскорблений и личных данных. Это видят ваши группы.",
    BTN_LEAVE = "Выйти",
    BTN_ADD_TO_MINE = "В мой список",
    FROM_GROUP = "из группы",
    SHARED_BY = "Добавил(а): %s",
    TOTAL_SHARED = "Мои: %d   Из групп: %d   Показано: %d",
    DESC_SAVED = "Описание %s сохранено.",
    DESC_CLEARED = "Описание %s очищено.",
    SURNAME_CONFIRM = "Enemy Tracker: в чёрном списке есть «%s» без фамилии (сохранено старой версией).\nЭто игрок %s?",
    SURNAME_COMPLETED = "%s: фамилия добавлена, статистика сохранена.",
    SURNAME_REJECTED = "%s больше не будет сопоставляться с «%s».",
    NO_SURNAME = "(без фамилии)",

    HELP = {
        "/et add [Имя Фамилия] - добавить игрока (без имени - текущая цель)",
        "/et remove Имя Фамилия - удалить игрока (с подтверждением)",
        "/et clear Имя Фамилия - очистить статистику игрока",
        "/et note Имя Фамилия [текст] - описание игрока (без текста - очистить)",
        "/et group [create | join ID | leave ID | list] - общие группы (без аргумента - окно)",
    "/et lang auto | en | ru - язык аддона",
        "/et list - вывести чёрный список",
        "/et show - открыть Dashboard",
        "/et on | off | toggle - включить/выключить сканирование",
        "/et unlock | lock - перемещение уведомлений и счётчика",
        "/et resetpos - сбросить положение рамок",
        "/et test - тестовое уведомление",
        "/et options - открыть настройки",
        "/et debug - вкл/выкл диагностический лог",
    },

    DASH_TITLE = "заклятые враги",
    COL_NAME = "Имя",
    COL_KILLED_ME = "Убил меня",
    COL_I_KILLED = "Я убил",
    COL_LAST_SEEN = "Замечен",
    COL_ADDED = "Добавлен",
    COL_DETECTIONS = "Обнаруж.",
    SEARCH = "Поиск по имени",
    PH_NAME = "Имя Фамилия",
    PH_DESCRIPTION = "Что он сделал?",
    BTN_ADD = "Добавить",
    BTN_ADD_TARGET = "Добавить цель",
    BTN_CLEAR = "Очистить стат.",
    BTN_REMOVE = "Удалить",
    BTN_SAVE = "Сохранить",
    DESCRIPTION = "Описание",
    SCANNING = "Сканирование",
    STATS_NOTE = "Убийства: ваш смертельный удар (или питомца). Смерти: смертельный удар из окна «причина смерти», от игрока, которого вы видели.",
    KILLER_ASK = "%s убил вас %d раза за короткое время.\nДобавить его в список?",
    OPT_COMBATLOG_UNAVAILABLE = "(недоступно в этом клиенте)",

    MINIMAP_TIP_LEFT = "ЛКМ: Dashboard",
    MINIMAP_TIP_RIGHT = "ПКМ: настройки",
    MINIMAP_TIP_DRAG = "Перетаскивание: переместить кнопку",

    MENU_ADD = "Добавить в Enemy Tracker",
    MENU_REMOVE = "Удалить из Enemy Tracker",

    OPT_SCAN = "Включить сканирование",
    OPT_VISUAL = "Визуальные уведомления",
    OPT_SOUND = "Звуковые уведомления",
    OPT_ALERT_MODE = "Оповещать о:",
    LOOKS_LINE = "Уровень %s, %s",
    LOOKS_GUILD = "<%s>",
    ALERT_MODE_enemies = "Только враги",
    ALERT_MODE_all = "Все",
    ALERT_MODE_none = "Никто",
    OPT_SCALE = "Размер уведомления",
    OPT_AUTOHIDE = "Скрывать уведомление через (сек, 0 = никогда)",
    OPT_SOUND_CHOICE = "Звук:",
    OPT_CHANNEL = "Звуковой канал:",
    OPT_TEST_SOUND = "Проверить звук",
    OPT_TEST_ALERT = "Тест уведомления",
    OPT_VOLUME_NOTE = "WoW не позволяет задать громкость отдельного звука. Уведомление играет в выбранном " ..
        "канале; громкость определяется громкостью канала в Меню > Система > Звук (сейчас %d%%).",
    OPT_COUNTER = "Показывать счётчик врагов рядом",
    OPT_FLAGS = "Красный флажок у игроков из списка в чате и подсказках",
    OPT_PLATE_MARKS = "Флажок над табличкой игроков из списка",
    OPT_OLD_UI = "Старый интерфейс (плоские тёмные окна)",
    STYLE_RELOAD = "Перезагрузить интерфейс, чтобы сменить оформление окон?",
    FLAG_TOOLTIP = "Enemy Tracker: в вашем чёрном списке",
    FLAG_NO_DESCRIPTION = "В вашем чёрном списке (без описания).",
    OPT_MINIMAP = "Показывать кнопку у мини-карты",
    OPT_COMBATLOG = "Использовать журнал боя как источник обнаружения",
    OPT_GROUP = "Использовать членов группы и их цели как источник обнаружения",
    OPT_LOCK = "Заблокировать рамки (снимите, чтобы перемещать)",
    OPT_RESETPOS = "Сбросить положение",
    OPT_DEBUG = "Диагностический лог",
    OPT_NOTE_HEADER = "Заметка с описанием",
    OPT_NOTE = "Показывать описание при обнаружении врага",
    OPT_NOTE_CORNER = "Угол:",
    OPT_NOTE_SCALE = "Размер заметки",
    OPT_NOTE_DURATION = "Показывать (сек, 0 = до клика)",
    OPT_TEST_NOTE = "Тест заметки",
    NOTE_TEST_TEXT = "Пример: караулит распорядителя полётов в Перекрёстке.",
    CORNER_BOTTOMRIGHT = "Справа внизу",
    CORNER_BOTTOMLEFT = "Слева внизу",
    CORNER_TOPRIGHT = "Справа вверху",
    CORNER_TOPLEFT = "Слева вверху",
    OPT_DETECTION_NOTE = "Источники: таблички имён (включите их), цель, mouseover, фокус, члены группы и их " ..
        "цели, журнал боя поблизости. Игроков, о которых клиент не сообщает, обнаружить нельзя.",

    CHANNEL_Master = "Общий",
    CHANNEL_SFX = "Эффекты",
    CHANNEL_Music = "Музыка",
    CHANNEL_Ambience = "Окружение",
    CHANNEL_Dialog = "Диалоги",

    SOUND_RAID_WARNING = "Объявление рейду",
    SOUND_READY_CHECK = "Проверка готовности",
    SOUND_RAID_BOSS_EMOTE_WARNING = "Эмоция босса",
    SOUND_ALARM_CLOCK_WARNING_3 = "Будильник",
    SOUND_PVP_THROUGH_QUEUE = "Очередь PvP",
    SOUND_IG_PLAYER_INVITE = "Приглашение",
    SOUND_TELL_MESSAGE = "Шёпот",

    MOVER_ALERTS = "Уведомления Enemy Tracker",
    MOVER_COUNTER = "Счётчик",
}

local LOCALES = { enUS = EN, ruRU = RU }
ET._locales = LOCALES -- for tests
ET.LANGUAGES = { "auto", "enUS", "ruRU" }

local L = {}
ET.L = L

-- Language actually used for a setting ("auto" = the game client's).
function ET.ResolveLanguage(setting)
    if LOCALES[setting] then return setting end
    return LOCALES[GetLocale()] and GetLocale() or "enUS"
end

-- Refills ET.L for the given setting. Text already on screen keeps the old
-- language until it is drawn again (a /reload redraws everything).
function ET.ApplyLanguage(setting)
    local code = ET.ResolveLanguage(setting)
    wipe(L)
    for k, v in pairs(EN) do L[k] = v end
    if code ~= "enUS" then
        for k, v in pairs(LOCALES[code]) do L[k] = v end
    end
    ET.language = code
end

ET.ApplyLanguage("auto") -- until the saved setting is known

-- Runs before every other module's DB_READY handler (Locale loads second),
-- so the options panel and all later frames are built in the chosen language.
ET:On("DB_READY", function()
    ET.ApplyLanguage(ET.db.settings and ET.db.settings.language)
end)

-- Shows one of our popups with buttons in the addon's language rather than
-- the client's.
function ET:ShowPopup(which, text, text2, data, button1, button2)
    local d = StaticPopupDialogs[which]
    d.button1, d.button2 = button1 or L.YES, button2 or L.NO
    return StaticPopup_Show(which, text, text2, data)
end

StaticPopupDialogs["ENEMYTRACKER_RELOAD"] = {
    text = "%s",
    OnAccept = function() ReloadUI() end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

-- Sets the addon language ("auto", "enUS", "ruRU"). Messages switch at once;
-- windows already drawn switch after a reload, which the popup offers.
function ET:SetLanguage(setting)
    if setting ~= "auto" and not LOCALES[setting] then return false end
    self.db.settings.language = setting
    ET.ApplyLanguage(setting)
    self:Fire("SETTINGS_CHANGED", "language")
    self:Print(string.format(L.LANG_SET, L["LANG_" .. setting]))
    self:ShowPopup("ENEMYTRACKER_RELOAD", L.LANG_RELOAD, nil, nil, L.BTN_RELOAD, L.BTN_LATER)
    return true
end
