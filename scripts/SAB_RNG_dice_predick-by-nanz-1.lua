--[[
  VEXORIA SAB RNG PREDICTION (tracker jalan di belakang layar)
  Tampilan hanya: 6 kotak warna + tab tebakan warna. Tracker (pencatat hasil, statistik, tebakan) tetap bekerja
  di belakang layar dan menyimpan datanya lintas server.

  Tombol di tab:  LOCK = kunci posisi tab (tidak bisa digeser),  -  dan  +  = perkecil / perbesar tab.
  Perintah konsol (opsional):  _G.SABDiceReset()  hapus data,  _G.SABDiceCopy()  salin ringkasan data.
]]

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local LP = Players.LocalPlayer

-- ===== PENGATURAN =====
local REMOTE_FILTER = ""      -- contoh: "RollDice" (kosong = pantau semua remote)
local COLORS = {              -- 6 warna Dadu Warna (nama sesuai tampilan game) + alias untuk deteksi teks
    {name = "kuning", rgb = Color3.fromRGB(255, 205, 0),  alias = {"yellow"}},
    {name = "merah",  rgb = Color3.fromRGB(225, 45, 45),  alias = {"red"}},
    {name = "biru",   rgb = Color3.fromRGB(45, 110, 225), alias = {"blue"}},
    {name = "ungu",   rgb = Color3.fromRGB(150, 70, 200), alias = {"purple"}},
    {name = "oranye", rgb = Color3.fromRGB(255, 140, 20), alias = {"orange", "jingga"}},
    {name = "hijau",  rgb = Color3.fromRGB(60, 185, 80),  alias = {"green"}},
}
-- ===== BAHASA OTOMATIS (sesuai negara pengguna) =====
-- Negara diambil dari LocalizationService:GetCountryRegionForPlayerAsync; kalau gagal, dipakai LocaleId pemain.
-- Paksa bahasa manual: isi LANG_OVERRIDE dengan "id","en","es","pt","fr","de","tr","vi","ru","ja","ko".
local LANG_OVERRIDE = ""
local COUNTRY_LANG = {
    ID = "id",
    US = "en", GB = "en", AU = "en", CA = "en", NZ = "en", IE = "en", IN = "en", PH = "en", SG = "en", ZA = "en", MY = "en",
    ES = "es", MX = "es", AR = "es", CO = "es", CL = "es", PE = "es", VE = "es", EC = "es", UY = "es", BO = "es", PY = "es", GT = "es", DO = "es", CR = "es", PA = "es",
    BR = "pt", PT = "pt",
    FR = "fr", BE = "fr", LU = "fr", SN = "fr", CI = "fr",
    DE = "de", AT = "de", CH = "de",
    TR = "tr", VN = "vi",
    RU = "ru", UA = "ru", BY = "ru", KZ = "ru",
    JP = "ja", KR = "ko",
}
local LOCALE_LANG = {id = "id", en = "en", es = "es", pt = "pt", fr = "fr", de = "de", tr = "tr", vi = "vi", ru = "ru", ja = "ja", ko = "ko"}
local I18N = {
    id = {active = "DICE AKTIF", opp = "profil %s (%d ronde)", wait = "MENUNGGU DICE...", seen = "warna terdeteksi: %d/%d", win = "WIN", lose = "LOSE", pick = "PILIH: %s  (dice aktif)",
          acc = "akurasi nyata %.0f%% dari %d tebakan", nodata = "belum ada data (acak)", pattern = "pola+terbaru, setelah %s", trend = "pola terbaru+total",
          lock = "LOCK", locked = "LOCKED",
          colors = {kuning = "kuning", merah = "merah", biru = "biru", ungu = "ungu", oranye = "oranye", hijau = "hijau"}},
    en = {active = "DICE ACTIVE", opp = "profile %s (%d rounds)", wait = "WAITING FOR DICE...", seen = "colors detected: %d/%d", win = "WIN", lose = "LOSE", pick = "PICK: %s  (dice active)",
          acc = "real accuracy %.0f%% of %d guesses", nodata = "no data yet (random)", pattern = "pattern+recent, after %s", trend = "recent trend+total",
          lock = "LOCK", locked = "LOCKED",
          colors = {kuning = "yellow", merah = "red", biru = "blue", ungu = "purple", oranye = "orange", hijau = "green"}},
    es = {active = "DADO ACTIVO", opp = "perfil de %s (%d rondas)", wait = "ESPERANDO EL DADO...", seen = "colores detectados: %d/%d", win = "GANAR", lose = "PERDER", pick = "ELIGE: %s  (dado activo)",
          acc = "precisión real %.0f%% de %d intentos", nodata = "aún sin datos (aleatorio)", pattern = "patrón+reciente, tras %s", trend = "tendencia reciente+total",
          lock = "BLOQ", locked = "BLOQUEADO",
          colors = {kuning = "amarillo", merah = "rojo", biru = "azul", ungu = "morado", oranye = "naranja", hijau = "verde"}},
    pt = {active = "DADO ATIVO", opp = "perfil de %s (%d rodadas)", wait = "AGUARDANDO O DADO...", seen = "cores detectadas: %d/%d", win = "VENCER", lose = "PERDER", pick = "ESCOLHA: %s  (dado ativo)",
          acc = "precisão real %.0f%% de %d palpites", nodata = "sem dados ainda (aleatório)", pattern = "padrão+recente, após %s", trend = "tendência recente+total",
          lock = "TRAVAR", locked = "TRAVADO",
          colors = {kuning = "amarelo", merah = "vermelho", biru = "azul", ungu = "roxo", oranye = "laranja", hijau = "verde"}},
    fr = {active = "DÉ ACTIF", opp = "profil de %s (%d manches)", wait = "EN ATTENTE DU DÉ...", seen = "couleurs détectées : %d/%d", win = "GAGNER", lose = "PERDRE", pick = "CHOISIR : %s  (dé actif)",
          acc = "précision réelle %.0f%% sur %d essais", nodata = "pas encore de données (aléatoire)", pattern = "motif+récent, après %s", trend = "tendance récente+total",
          lock = "VERROU", locked = "VERROUILLÉ",
          colors = {kuning = "jaune", merah = "rouge", biru = "bleu", ungu = "violet", oranye = "orange", hijau = "vert"}},
    de = {active = "WÜRFEL AKTIV", opp = "Profil %s (%d Runden)", wait = "WARTE AUF DEN WÜRFEL...", seen = "Farben erkannt: %d/%d", win = "GEWINN", lose = "VERLUST", pick = "WÄHLE: %s  (Würfel aktiv)",
          acc = "echte Trefferquote %.0f%% bei %d Tipps", nodata = "noch keine Daten (zufällig)", pattern = "Muster+aktuell, nach %s", trend = "aktueller Trend+gesamt",
          lock = "SPERRE", locked = "GESPERRT",
          colors = {kuning = "gelb", merah = "rot", biru = "blau", ungu = "lila", oranye = "orange", hijau = "grün"}},
    tr = {active = "ZAR AKTİF", opp = "%s profili (%d tur)", wait = "ZAR BEKLENİYOR...", seen = "algılanan renk: %d/%d", win = "KAZAN", lose = "KAYBET", pick = "SEÇ: %s  (zar aktif)",
          acc = "gerçek doğruluk %.0f%% / %d tahmin", nodata = "henüz veri yok (rastgele)", pattern = "desen+son, %s sonrası", trend = "son eğilim+toplam",
          lock = "KİLİT", locked = "KİLİTLİ",
          colors = {kuning = "sarı", merah = "kırmızı", biru = "mavi", ungu = "mor", oranye = "turuncu", hijau = "yeşil"}},
    vi = {active = "XÚC XẮC ĐANG CHẠY", opp = "hồ sơ %s (%d ván)", wait = "ĐANG CHỜ XÚC XẮC...", seen = "màu phát hiện: %d/%d", win = "THẮNG", lose = "THUA", pick = "CHỌN: %s  (xúc xắc đang chạy)",
          acc = "độ chính xác thực %.0f%% trên %d lần đoán", nodata = "chưa có dữ liệu (ngẫu nhiên)", pattern = "mẫu+gần đây, sau %s", trend = "xu hướng gần đây+tổng",
          lock = "KHÓA", locked = "ĐÃ KHÓA",
          colors = {kuning = "vàng", merah = "đỏ", biru = "xanh dương", ungu = "tím", oranye = "cam", hijau = "xanh lá"}},
    ru = {active = "КОСТЬ АКТИВНА", opp = "профиль %s (%d раундов)", wait = "ОЖИДАНИЕ КОСТИ...", seen = "найдено цветов: %d/%d", win = "ПОБЕДА", lose = "ПОРАЖЕНИЕ", pick = "ВЫБОР: %s  (кость активна)",
          acc = "реальная точность %.0f%% из %d прогнозов", nodata = "данных пока нет (случайно)", pattern = "шаблон+недавние, после %s", trend = "недавний тренд+всего",
          lock = "ЗАМОК", locked = "ЗАКРЫТО",
          colors = {kuning = "жёлтый", merah = "красный", biru = "синий", ungu = "фиолетовый", oranye = "оранжевый", hijau = "зелёный"}},
    ja = {active = "サイコロ中", opp = "%s のプロフィール（%d戦）", wait = "サイコロ待機中...", seen = "検出した色: %d/%d", win = "勝ち", lose = "負け", pick = "選択: %s  (サイコロ中)",
          acc = "実際の精度 %.0f%%（%d回）", nodata = "データなし（ランダム）", pattern = "パターン+直近、%s の後", trend = "直近の傾向+全体",
          lock = "ロック", locked = "ロック中",
          colors = {kuning = "黄", merah = "赤", biru = "青", ungu = "紫", oranye = "オレンジ", hijau = "緑"}},
    ko = {active = "주사위 진행 중", opp = "%s 프로필 (%d라운드)", wait = "주사위 대기 중...", seen = "감지된 색: %d/%d", win = "승리", lose = "패배", pick = "선택: %s  (주사위 진행 중)",
          acc = "실제 정확도 %.0f%% (%d회)", nodata = "데이터 없음 (무작위)", pattern = "패턴+최근, %s 이후", trend = "최근 추세+전체",
          lock = "잠금", locked = "잠김",
          colors = {kuning = "노랑", merah = "빨강", biru = "파랑", ungu = "보라", oranye = "주황", hijau = "초록"}},
}
local function detectLang()
    if LANG_OVERRIDE ~= "" and I18N[LANG_OVERRIDE] then return LANG_OVERRIDE end
    local ok, country = pcall(function() return game:GetService("LocalizationService"):GetCountryRegionForPlayerAsync(LP) end)
    if ok and type(country) == "string" and COUNTRY_LANG[country:upper()] then return COUNTRY_LANG[country:upper()] end
    local ok2, locale = pcall(function() return LP.LocaleId end)
    if ok2 and type(locale) == "string" then
        local code = locale:lower():match("^(%a+)")
        if code and LOCALE_LANG[code] then return LOCALE_LANG[code] end
    end
    return "en"
end
local LANG = detectLang()
local function T(key) return (I18N[LANG] and I18N[LANG][key]) or I18N.en[key] end
local function dn(colorName) return (I18N[LANG] and I18N[LANG].colors[colorName]) or colorName end

local WEAK_ATTRIBUTION = true   -- true: hasil warna tanpa petunjuk pemain tetap dicatat ke lawan yang sedang terdeteksi di jendela dice
local RELOAD_URL = ""   -- opsional: isi URL raw script ini agar otomatis jalan lagi setiap pindah server (butuh queue_on_teleport)
local MIN_SAMPLES = 1         -- minimal lemparan tercatat sebelum tebakan dari data dipakai (sebelum itu: tebakan acak)
local DEDUPE_SECONDS = 0.35   -- abaikan hasil identik yang datang terlalu rapat

-- ===== STATE =====
local S = {total = 0, counts = {}, since = {}, history = {}, streakName = nil, streak = 0, log = {}, showLog = false, lastKey = "", lastT = 0, trans = {}, prev = nil, inDice = false, colorsSeen = 0, recent = {}, servers = {}, roundGuess = nil, hits = 0, attempts = 0, sumP = 0, lastPred = nil, lastPredP = 0, hist = {}, remotes = {}, armHit = {}, armMiss = {}, shown = {}, opps = {}, opp = nil, oppUntil = 0, ui = {scale = 1, locked = false, x = nil, y = nil}}
for _, c in ipairs(COLORS) do S.counts[c.name] = 0; S.since[c.name] = nil end

-- ===== STATISTIK LINTAS SERVER =====
-- Client Roblox hanya bisa melihat dice di server yang sedang ditempati. Supaya data tetap terkumpul dari SEMUA
-- server yang pernah kamu masuki, statistik disimpan ke file (writefile) dan dimuat lagi saat script jalan di server baru.
local HttpService = game:GetService("HttpService")
local DATA_FILE = "SABDiceTracker_data.json"
local function saveData()
    if not writefile then return end
    pcall(function()
        writefile(DATA_FILE, HttpService:JSONEncode({
            total = S.total, counts = S.counts, since = S.since, trans = S.trans, prev = S.prev,
            recent = S.recent, servers = S.servers, streakName = S.streakName, streak = S.streak,
            hits = S.hits, attempts = S.attempts, sumP = S.sumP, hist = S.hist, remotes = S.remotes, armHit = S.armHit, armMiss = S.armMiss, opps = S.opps, ui = S.ui,
        }))
    end)
end
local function loadData()
    if not (isfile and readfile and isfile(DATA_FILE)) then return end
    pcall(function()
        local d = HttpService:JSONDecode(readfile(DATA_FILE))
        if type(d) ~= "table" then return end
        S.total = tonumber(d.total) or 0
        for name in pairs(S.counts) do S.counts[name] = tonumber(d.counts and d.counts[name]) or 0; S.since[name] = tonumber(d.since and d.since[name]) end
        if type(d.trans) == "table" then
            for a, row in pairs(d.trans) do
                if S.counts[a] ~= nil and type(row) == "table" then
                    S.trans[a] = {}
                    for b, n in pairs(row) do if S.counts[b] ~= nil then S.trans[a][b] = tonumber(n) or 0 end end
                end
            end
        end
        S.prev = (d.prev and S.counts[d.prev] ~= nil) and d.prev or nil
        S.streakName = (d.streakName and S.counts[d.streakName] ~= nil) and d.streakName or nil
        S.streak = tonumber(d.streak) or 0
        S.hits, S.attempts, S.sumP = tonumber(d.hits) or 0, tonumber(d.attempts) or 0, tonumber(d.sumP) or 0
        if type(d.hist) == "table" then for _, n in ipairs(d.hist) do if S.counts[n] ~= nil then S.hist[#S.hist + 1] = n end end end
        if type(d.remotes) == "table" then for k, v in pairs(d.remotes) do S.remotes[tostring(k)] = tonumber(v) or 0 end end
        if type(d.armHit) == "table" then for k, v in pairs(d.armHit) do if S.counts[k] ~= nil then S.armHit[k] = tonumber(v) or 0 end end end
        if type(d.armMiss) == "table" then for k, v in pairs(d.armMiss) do if S.counts[k] ~= nil then S.armMiss[k] = tonumber(v) or 0 end end end
        if type(d.opps) == "table" then
            for k, v in pairs(d.opps) do
                if type(v) == "table" then
                    local pr = {n = tostring(v.n or k), c = {}, t = {}, total = tonumber(v.total) or 0, ts = tonumber(v.ts) or 0,
                                last = (v.last and S.counts[v.last] ~= nil) and v.last or nil}
                    for cn, cnt in pairs(v.c or {}) do if S.counts[cn] ~= nil then pr.c[cn] = tonumber(cnt) or 0 end end
                    for a, row in pairs(v.t or {}) do
                        if S.counts[a] ~= nil and type(row) == "table" then
                            pr.t[a] = {}
                            for b, cnt in pairs(row) do if S.counts[b] ~= nil then pr.t[a][b] = tonumber(cnt) or 0 end end
                        end
                    end
                    S.opps[tostring(k)] = pr
                end
            end
        end
        if type(d.ui) == "table" then
            S.ui.scale = math.clamp(tonumber(d.ui.scale) or 1, 0.5, 2.5)
            S.ui.locked = d.ui.locked == true
            S.ui.x, S.ui.y = tonumber(d.ui.x), tonumber(d.ui.y)
        end
        if type(d.recent) == "table" then for _, n in ipairs(d.recent) do if S.counts[n] ~= nil then S.recent[#S.recent + 1] = n end end end
        if type(d.servers) == "table" then for k, v in pairs(d.servers) do S.servers[tostring(k)] = true end end
    end)
end
loadData()
S.servers[game.JobId ~= "" and game.JobId or "studio"] = true
local function serverCount() local n = 0; for _ in pairs(S.servers) do n += 1 end; return n end

local function nearestColorName(col)
    local best, bd = nil, math.huge
    for _, c in ipairs(COLORS) do
        local d = (col.R - c.rgb.R) ^ 2 + (col.G - c.rgb.G) ^ 2 + (col.B - c.rgb.B) ^ 2
        if d < bd then bd, best = d, c.name end
    end
    return best
end

local function wordFind(l, word)
    local init = 1
    while true do
        local a, b = l:find(word, init, true)
        if not a then return false end
        local before = a > 1 and l:sub(a - 1, a - 1) or ""
        local after = l:sub(b + 1, b + 1)
        if not before:match("%w") and not after:match("%w") then return true end
        init = b + 1
    end
end

local function detect(v, depth)
    depth = depth or 0
    if depth > 3 then return nil end
    local t = typeof(v)
    if t == "Color3" then return nearestColorName(v) end
    if t == "string" then
        local l = v:lower()
        for _, c in ipairs(COLORS) do
            if l:find(c.name, 1, true) then return c.name end
            for _, al in ipairs(c.alias or {}) do if l:find(al, 1, true) then return c.name end end
            local local_ = dn(c.name):lower()
            if local_ ~= c.name and wordFind(l, local_) then return c.name end
        end
    elseif t == "table" then
        for _, x in pairs(v) do local r = detect(x, depth + 1); if r then return r end end
    end
    return nil
end

local MIN_TRANS = 5
local DECAY = 0.85   -- makin kecil = makin fokus ke lemparan terbaru
-- ===== METODE TEBAK BARU: THOMPSON SAMPLING + ROTASI =====
-- Tiap warna dianggap satu "lengan". Peluang menangnya dimodelkan Beta(a, b): prior dari estimator pola (P) +
-- hasil NYATA tebakan sebelumnya untuk warna itu (kena/meleset). Tiap ronde diambil satu sampel dari tiap warna
-- dan dipilih yang tertinggi, sehingga tebakan berganti-ganti dan warna yang sering meleset otomatis ditinggalkan.
-- Aturan tambahan: 2 tebakan terakhir yang ditampilkan dikecualikan, jadi tebakan TIDAK PERNAH sama dua ronde berturut-turut.
-- ===== PROFIL LAWAN (pemain yang pernah dilawan) =====
-- Tiap lawan disimpan per UserId: warna yang biasa dipilih + pola "setelah warna X, pilih Y". Dipakai lagi saat bertemu lawan yang sama.
local function updateProfile(plr, color)
    local key = tostring(plr.UserId)
    local pr = S.opps[key]
    if not pr then pr = {n = plr.Name, c = {}, t = {}, total = 0}; S.opps[key] = pr end
    pr.n, pr.ts = plr.Name, os.time()
    if pr.last then
        pr.t[pr.last] = pr.t[pr.last] or {}
        pr.t[pr.last][color] = (pr.t[pr.last][color] or 0) + 1
    end
    pr.last = color
    pr.c[color] = (pr.c[color] or 0) + 1
    pr.total += 1
    local n, oldK, oldT = 0, nil, math.huge        -- simpan maksimal 150 lawan terakhir
    for k, v in pairs(S.opps) do n += 1; if (v.ts or 0) < oldT then oldT, oldK = v.ts or 0, k end end
    if n > 150 and oldK then S.opps[oldK] = nil end
end

local function gauss()
    local u1, u2 = math.max(math.random(), 1e-9), math.random()
    return math.sqrt(-2 * math.log(u1)) * math.cos(2 * math.pi * u2)
end
local function pickRotating(P)
    local excl = {}
    for _, nm in ipairs(S.shown) do excl[nm] = true end
    local best, bestScore = nil, -math.huge
    for _, c in ipairs(COLORS) do
        local nm = c.name
        if not excl[nm] then
            local p = P and P[nm] or (1 / #COLORS)
            local a = 1 + 4 * p + (S.armHit[nm] or 0)
            local b = 1 + 4 * (1 - p) + (S.armMiss[nm] or 0)
            local mean = a / (a + b)
            local sd = math.sqrt(a * b / ((a + b) ^ 2 * (a + b + 1)))
            local theta = mean + sd * gauss()
            if theta > bestScore then bestScore, best = theta, nm end
        end
    end
    best = best or COLORS[math.random(#COLORS)].name
    table.insert(S.shown, best)
    while #S.shown > 2 do table.remove(S.shown, 1) end
    return best
end

local function computeGuess()
    if S.total < MIN_SAMPLES then
        if not S.randGuess then S.randGuess = pickRotating(nil); S.randSecond = nil end
        if not S.randSecond or S.randSecond == S.randGuess then
            repeat S.randSecond = COLORS[math.random(#COLORS)].name until S.randSecond ~= S.randGuess
        end
        return S.randGuess, 100 / #COLORS, T("nodata"), S.randSecond, 100 / #COLORS
    end
    if S.roundGuess then return S.roundGuess.name, S.roundGuess.pct, S.roundGuess.how, S.roundGuess.second, S.roundGuess.pct2 end
    -- Peluang tiap warna = campuran 3 estimator dengan smoothing Laplace (tidak ada peluang 0%):
    --   (a) frekuensi total, (b) frekuensi TERBARU (bobot meluruh), (c) transisi dari warna terakhir.
    -- Bobot (c) naik seiring jumlah data transisi (makin banyak data = makin dipercaya).
    local n = #COLORS
    local rec, mk = {}, {}
    local recSum, w = 0, 1
    for _, c in ipairs(COLORS) do rec[c.name] = 0; mk[c.name] = 0 end
    for i = #S.recent, 1, -1 do rec[S.recent[i]] += w; recSum += w; w *= DECAY end
    local mkSum, t = 0, S.prev and S.trans[S.prev]
    if t then for name, cnt in pairs(t) do if mk[name] ~= nil then mk[name] = cnt; mkSum += cnt end end end
    local wm = 0.5 * mkSum / (mkSum + 10)
    local wr = 0.3
    local wg = 1 - wm - wr
    local P, maxP = {}, 0
    for _, c in ipairs(COLORS) do
        local nm = c.name
        local pg = (S.counts[nm] + 1) / (S.total + n)
        local pr = (rec[nm] + 0.5) / (recSum + 0.5 * n)
        local pm = (mk[nm] + 1) / (mkSum + n)
        P[nm] = wg * pg + wr * pr + wm * pm
        if P[nm] > maxP then maxP = P[nm] end
    end
    local oppRound
    if S.opp then
        local pr = S.opps[tostring(S.opp.id)]
        oppRound = pr
        if pr and pr.total >= 3 then
            local tr, trSum = pr.last and pr.t[pr.last], 0
            if tr then for _, v in pairs(tr) do trSum += v end end
            for _, c in ipairs(COLORS) do
                local nm = c.name
                local pf = ((pr.c[nm] or 0) + 1) / (pr.total + n)
                local pt = (tr and trSum >= 3) and (((tr[nm] or 0) + 1) / (trSum + n)) or pf
                P[nm] = 0.65 * (0.5 * pf + 0.5 * pt) + 0.35 * P[nm]
            end
        end
    end
    S.lastP = {}
    for k, v in pairs(P) do S.lastP[k] = v end
    local pick = pickRotating(P)
    -- kalibrasi persen dengan akurasi NYATA tebakan sebelumnya: kalau model terlalu optimis/pesimis, angka disesuaikan
    local pct = P[pick] * 100
    local ratio = 1
    -- warna kedua = peluang tertinggi di luar tebakan utama
    local second, secondP = nil, -1
    for _, c in ipairs(COLORS) do if c.name ~= pick and P[c.name] > secondP then second, secondP = c.name, P[c.name] end end
    if S.attempts >= 10 then
        local avgP = S.sumP / S.attempts                    -- rata-rata peluang yang dulu diklaim model (0..1)
        local actual = S.hits / S.attempts                  -- yang benar-benar kena
        local k = S.attempts / (S.attempts + 30)            -- makin banyak uji, makin dipercaya
        ratio = 1 + k * (actual / math.max(avgP, 0.01) - 1)
        pct = math.clamp(pct * ratio, 1, 95)
    end
    local pct2 = math.clamp(secondP * 100 * ratio, 1, 95)
    S.roundGuess = {name = pick, pct = pct, second = second, pct2 = pct2, how = S.opp and T("opp"):format(S.opp.name, oppRound and oppRound.total or 0) or (mkSum >= MIN_TRANS and T("pattern"):format(dn(S.prev)) or T("trend"))}
    S.lastPred, S.lastPredP = pick, P[pick]
    return S.roundGuess.name, S.roundGuess.pct, S.roundGuess.how, S.roundGuess.second, S.roundGuess.pct2
end
local function biasReport()
    local n = #COLORS
    if S.total < 30 then return ("Bias: data %d/30"):format(S.total), 0 end
    local e, chi, topName, topN = S.total / n, 0, nil, -1
    for _, c in ipairs(COLORS) do
        local o = S.counts[c.name]
        chi += (o - e) ^ 2 / e
        if o > topN then topName, topN = c.name, o end
    end
    if chi >= 15.09 then return ("Bias: ADA (99%%) %s %.0f%%"):format(topName, topN / S.total * 100), chi end
    if chi >= 11.07 then return ("Bias: kemungkinan (95%%) %s %.0f%%"):format(topName, topN / S.total * 100), chi end
    return "Bias: tidak ada (acak murni)", chi
end

local function rgbOf(name)
    for _, c in ipairs(COLORS) do if c.name == name then return c.rgb end end
    return Color3.fromRGB(60, 60, 70)
end

-- ===== LATAR GAMBAR (logo VX Vexoria, disematkan di script) =====
-- Gambar disimpan ke file lewat writefile lalu dipakai dengan getcustomasset (butuh executor yang mendukung keduanya).
local BG_B64 = table.concat({
    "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"
})
local function b64decode(data)
    local fn = (crypt and crypt.base64decode) or (crypt and crypt.base64 and crypt.base64.decode) or base64_decode or base64decode
        or (syn and syn.crypt and syn.crypt.base64 and syn.crypt.base64.decode)
    if fn then local ok, r = pcall(fn, data); if ok and type(r) == "string" and #r > 100 then return r end end
    local chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    local map = {}
    for i = 1, 64 do map[chars:sub(i, i)] = i - 1 end
    local out, buf, bits = {}, 0, 0
    for i = 1, #data do
        local v = map[data:sub(i, i)]
        if v then
            buf = buf * 64 + v; bits += 6
            if bits >= 8 then
                bits -= 8
                local p2 = 2 ^ bits
                out[#out + 1] = string.char(math.floor(buf / p2) % 256)
                buf = buf % p2
            end
        end
    end
    return table.concat(out)
end
local function loadBackground()
    if not (writefile and getcustomasset) then return nil end
    local ok, asset = pcall(function()
        local path = "VexoriaSABRNG_bg.jpg"
        if not (isfile and isfile(path)) then writefile(path, b64decode(BG_B64)) end
        return getcustomasset(path)
    end)
    return ok and asset or nil
end

-- ===== UI: tab polos (tanpa warna) + satu kotak di tengah berisi 2 kotak warna tebakan + persen di bawahnya =====
local parent = (gethui and gethui()) or game:GetService("CoreGui")
pcall(function() local old = parent:FindFirstChild("SABDiceTracker"); if old then old:Destroy() end end)
local gui = Instance.new("ScreenGui"); gui.Name = "SABDiceTracker"; gui.ResetOnSpawn = false; gui.DisplayOrder = 999
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling; gui.Parent = parent

local BASE_W, BASE_H = 300, 262
local DARK = Color3.fromRGB(20, 20, 26)
local frame = Instance.new("Frame", gui)
frame.Size = UDim2.fromOffset(BASE_W, BASE_H)
frame.Position = (S.ui.x and S.ui.y) and UDim2.fromOffset(S.ui.x, S.ui.y) or UDim2.new(0.5, -BASE_W / 2, 0.5, -BASE_H / 2)
frame.BackgroundColor3 = DARK; frame.BackgroundTransparency = 0; frame.BorderSizePixel = 0
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)
local uiScale = Instance.new("UIScale", frame); uiScale.Scale = S.ui.scale

-- latar gambar logo VX (grayscale, di bawah semua elemen)
do
    local asset = loadBackground()
    if asset then
        local bg = Instance.new("ImageLabel", frame)
        bg.Name = "Background"; bg.Size = UDim2.fromScale(1, 1); bg.BackgroundTransparency = 1; bg.ZIndex = 0
        bg.Image = asset; bg.ScaleType = Enum.ScaleType.Crop; bg.ImageTransparency = 0.6
        Instance.new("UICorner", bg).CornerRadius = UDim.new(0, 10)
    end
end

local function saveUI()
    S.ui.x, S.ui.y = frame.AbsolutePosition.X, frame.AbsolutePosition.Y
    saveData()
end

-- judul + baris tombol (judul = pegangan geser)
local titleLbl = Instance.new("TextLabel", frame)
titleLbl.Size = UDim2.new(1, -12, 0, 18); titleLbl.Position = UDim2.fromOffset(6, 5); titleLbl.BackgroundTransparency = 1
titleLbl.Font = Enum.Font.GothamBlack; titleLbl.TextSize = 13; titleLbl.TextXAlignment = Enum.TextXAlignment.Center
titleLbl.Text = "VEXORIA SAB RNG PREDICTION"; titleLbl.TextColor3 = Color3.new(1, 1, 1)
local dragLbl = Instance.new("TextLabel", frame)
dragLbl.Size = UDim2.new(1, -124, 0, 22); dragLbl.Position = UDim2.fromOffset(10, 28); dragLbl.BackgroundTransparency = 1
dragLbl.Font = Enum.Font.GothamBold; dragLbl.TextSize = 11; dragLbl.TextXAlignment = Enum.TextXAlignment.Left
dragLbl.Text = "x1.0"; dragLbl.TextColor3 = Color3.new(1, 1, 1)

local function mkBtn(text, w, xFromRight)
    local b = Instance.new("TextButton", frame)
    b.Size = UDim2.fromOffset(w, 22); b.Position = UDim2.new(1, -xFromRight, 0, 28)
    b.BackgroundColor3 = Color3.fromRGB(45, 45, 58); b.TextColor3 = Color3.new(1, 1, 1)
    b.Font = Enum.Font.GothamBold; b.TextSize = 11; b.Text = text; b.BorderSizePixel = 0; b.AutoButtonColor = true
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 5)
    local st = Instance.new("UIStroke", b); st.Thickness = 1; st.Transparency = 0.5; st.Color = Color3.fromRGB(90, 90, 110)
    return b
end
local plusBtn  = mkBtn("+", 26, 36)
local minusBtn = mkBtn("-", 26, 66)
local lockBtn  = mkBtn("LOCK", 56, 126)

-- kotak di tengah
local panel = Instance.new("Frame", frame)
panel.Size = UDim2.new(1, -24, 0, 196); panel.Position = UDim2.fromOffset(12, 58)
panel.BackgroundColor3 = Color3.fromRGB(0, 0, 0); panel.BackgroundTransparency = 0.3; panel.BorderSizePixel = 0
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 8)
local panelStroke = Instance.new("UIStroke", panel); panelStroke.Thickness = 1.5; panelStroke.Color = Color3.fromRGB(90, 90, 110); panelStroke.Transparency = 0.3

local statusLbl = Instance.new("TextLabel", panel)
statusLbl.Size = UDim2.new(1, -12, 0, 18); statusLbl.Position = UDim2.fromOffset(6, 6); statusLbl.BackgroundTransparency = 1
statusLbl.Font = Enum.Font.GothamBold; statusLbl.TextSize = 11; statusLbl.TextColor3 = Color3.fromRGB(220, 220, 230)
statusLbl.RichText = true; statusLbl.Text = T("wait")

-- 2 kotak warna: masing-masing 1 kotak = 1 warna, persen di bawahnya
local slots = {}
for i = 1, 2 do
    local x = (i == 1) and 22 or 150
    local box = Instance.new("Frame", panel)
    box.Size = UDim2.fromOffset(96, 96); box.Position = UDim2.fromOffset(x, 32)
    box.BackgroundColor3 = Color3.fromRGB(35, 35, 42); box.BorderSizePixel = 0
    Instance.new("UICorner", box).CornerRadius = UDim.new(0, 10)
    local st = Instance.new("UIStroke", box); st.Thickness = 2; st.Color = Color3.fromRGB(90, 90, 110); st.Transparency = 0.2
    local nameLbl = Instance.new("TextLabel", box)
    nameLbl.Size = UDim2.fromScale(1, 1); nameLbl.BackgroundTransparency = 1; nameLbl.Font = Enum.Font.GothamBold
    nameLbl.TextSize = 15; nameLbl.TextWrapped = true; nameLbl.Text = "?"; nameLbl.TextColor3 = Color3.fromRGB(150, 150, 165)
    local pctLbl = Instance.new("TextLabel", panel)
    pctLbl.Size = UDim2.fromOffset(96, 34); pctLbl.Position = UDim2.fromOffset(x, 134); pctLbl.BackgroundTransparency = 1
    pctLbl.Font = Enum.Font.GothamBlack; pctLbl.TextSize = 26; pctLbl.Text = "--%"; pctLbl.TextColor3 = Color3.fromRGB(150, 150, 165)
    slots[i] = {box = box, stroke = st, name = nameLbl, pct = pctLbl}
end

local infoLbl = Instance.new("TextLabel", panel)
infoLbl.Size = UDim2.new(1, -12, 0, 22); infoLbl.Position = UDim2.fromOffset(6, 170); infoLbl.BackgroundTransparency = 1
infoLbl.Font = Enum.Font.Gotham; infoLbl.TextSize = 10; infoLbl.TextWrapped = true; infoLbl.TextColor3 = Color3.fromRGB(180, 180, 195); infoLbl.Text = ""

local rerollBtn = Instance.new("TextButton", panel)
rerollBtn.Size = UDim2.fromScale(1, 1); rerollBtn.BackgroundTransparency = 1; rerollBtn.Text = ""; rerollBtn.ZIndex = 5

local function lum(c) return 0.299 * c.R + 0.587 * c.G + 0.114 * c.B end

local function render()
    local g, pct, how, g2, pct2 = computeGuess()
    local active = g and g2 and S.inDice
    dragLbl.Text = ("x%.1f"):format(S.ui.scale)
    lockBtn.Text = S.ui.locked and T("locked") or T("lock")
    lockBtn.BackgroundColor3 = S.ui.locked and Color3.fromRGB(170, 40, 40) or Color3.fromRGB(45, 45, 58)
    local picks = {{g, pct}, {g2, pct2}}
    for i, sl in ipairs(slots) do
        local nm, pc = picks[i][1], picks[i][2]
        if active and nm then
            local col = rgbOf(nm)
            local tc = (lum(col) > 0.55) and Color3.fromRGB(15, 15, 20) or Color3.new(1, 1, 1)
            sl.box.BackgroundColor3 = col
            sl.name.Text = dn(nm):upper(); sl.name.TextColor3 = tc
            sl.stroke.Color = Color3.new(1, 1, 1)
            sl.pct.Text = ("%d%%"):format(math.clamp(math.floor(pc + 0.5), 1, 99)); sl.pct.TextColor3 = Color3.new(1, 1, 1)
        else
            sl.box.BackgroundColor3 = Color3.fromRGB(35, 35, 42)
            sl.name.Text = "?"; sl.name.TextColor3 = Color3.fromRGB(150, 150, 165)
            sl.stroke.Color = Color3.fromRGB(90, 90, 110)
            sl.pct.Text = "--%"; sl.pct.TextColor3 = Color3.fromRGB(150, 150, 165)
        end
    end
    if active then
        statusLbl.Text = "<font color='#7CFC9A'>" .. T("active") .. "</font>"
        local line = S.attempts > 0 and T("acc"):format(S.hits / S.attempts * 100, S.attempts) or ("(" .. how .. ")")
        if S.opp then line = T("opp"):format(S.opp.name, (S.opps[tostring(S.opp.id)] or {total = 0}).total) .. "  |  " .. line end
        infoLbl.Text = line
    else
        statusLbl.Text = T("wait")
        infoLbl.Text = T("seen"):format(S.colorsSeen or 0, #COLORS)
    end
end

-- ===== EFEK SILAU =====
-- 1) bingkai perak berputar, 2) kilau diagonal yang menyapu tab tiap ~3 detik, 3) 9 kilau bintang yang berkedip di posisi acak,
-- 4) kotak warna tebakan berdenyut bercahaya saat dice aktif. Semua berjalan di RenderStepped dan berhenti saat tab dihapus.
do
    local RunService = game:GetService("RunService")

    local borderStroke = Instance.new("UIStroke", frame)
    borderStroke.Thickness = 3; borderStroke.Color = Color3.new(1, 1, 1); borderStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    local borderGrad = Instance.new("UIGradient", borderStroke)
    borderGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
        ColorSequenceKeypoint.new(0.25, Color3.fromRGB(95, 95, 110)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 255, 255)),
        ColorSequenceKeypoint.new(0.75, Color3.fromRGB(95, 95, 110)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 255, 255)),
    })

    local fxHost = Instance.new("Frame", frame)
    fxHost.Name = "FX"; fxHost.Size = UDim2.fromScale(1, 1); fxHost.BackgroundTransparency = 1
    fxHost.ClipsDescendants = true; fxHost.ZIndex = 15; fxHost.Active = false

    local shine = Instance.new("Frame", fxHost)
    shine.AnchorPoint = Vector2.new(0.5, 0.5); shine.Size = UDim2.new(0.22, 0, 1.9, 0); shine.Position = UDim2.fromScale(-0.6, 0.5)
    shine.Rotation = 20; shine.BackgroundColor3 = Color3.new(1, 1, 1); shine.BorderSizePixel = 0; shine.ZIndex = 16; shine.Active = false
    local shineGrad = Instance.new("UIGradient", shine)
    shineGrad.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.3), NumberSequenceKeypoint.new(1, 1),
    })

    local sparks = {}
    local function mkBar(parent, w, h, rot)
        local b = Instance.new("Frame", parent)
        b.AnchorPoint = Vector2.new(0.5, 0.5); b.Position = UDim2.fromScale(0.5, 0.5); b.Size = UDim2.fromOffset(w, h)
        b.Rotation = rot; b.BackgroundColor3 = Color3.new(1, 1, 1); b.BorderSizePixel = 0; b.ZIndex = 18; b.Active = false
        return b
    end
    for i = 1, 9 do
        local f = Instance.new("Frame", fxHost)
        f.AnchorPoint = Vector2.new(0.5, 0.5); f.Size = UDim2.fromOffset(18, 18); f.BackgroundTransparency = 1; f.ZIndex = 18; f.Active = false
        local sc = Instance.new("UIScale", f); sc.Scale = 0
        local bars = {mkBar(f, 18, 2, 0), mkBar(f, 2, 18, 0), mkBar(f, 11, 1, 45), mkBar(f, 11, 1, -45), mkBar(f, 5, 5, 45)}
        sparks[i] = {f = f, sc = sc, bars = bars, t0 = math.random() * 4, period = 1.3 + math.random() * 1.7, cycle = -1}
    end

    local conn
    conn = RunService.RenderStepped:Connect(function()
        if not gui.Parent then conn:Disconnect(); return end
        local t = os.clock()
        borderGrad.Rotation = (t * 120) % 360
        -- sapuan kilau: 1.4 dtk menyapu, lalu jeda
        local ph = (t % 3.4) / 1.4
        shine.Position = UDim2.fromScale(ph <= 1 and (-0.25 + 1.5 * ph) or -0.8, 0.5)
        -- kilau bintang berkedip
        for _, sp in ipairs(sparks) do
            local x = (t + sp.t0) / sp.period
            local cyc = math.floor(x)
            if cyc ~= sp.cycle then
                sp.cycle = cyc
                sp.f.Position = UDim2.fromScale(0.06 + math.random() * 0.88, 0.06 + math.random() * 0.88)
            end
            local p = x - cyc
            local inten = math.sin(p * math.pi) ^ 2
            sp.sc.Scale = 0.15 + 1.1 * inten
            sp.f.Rotation = p * 90
            for _, b in ipairs(sp.bars) do b.BackgroundTransparency = 1 - inten end
        end
        -- denyut cahaya kotak tebakan saat dice aktif + denyut halus bingkai kotak tengah
        local pulse = 0.5 + 0.5 * math.sin(t * 4)
        for _, sl in ipairs(slots) do
            if S.inDice then
                sl.stroke.Thickness = 2 + 3 * pulse
                sl.stroke.Transparency = 0.45 * (1 - pulse)
            else
                sl.stroke.Thickness = 2; sl.stroke.Transparency = 0.2
            end
        end
        panelStroke.Transparency = 0.5 - 0.35 * (0.5 + 0.5 * math.sin(t * 2))
    end)
end

-- ketuk kotak saat dice aktif = ronde diacak ulang (mis. pilihan sama dengan lawan) -> tebakan baru
rerollBtn.Activated:Connect(function()
    if S.inDice then S.roundGuess, S.randGuess = nil, nil; render() end
end)

-- LOCK, -, +
lockBtn.Activated:Connect(function() S.ui.locked = not S.ui.locked; saveUI(); render() end)
local function setScale(v)
    S.ui.scale = math.clamp(math.floor(v * 10 + 0.5) / 10, 0.5, 2.5)
    uiScale.Scale = S.ui.scale
    saveUI(); render()
end
plusBtn.Activated:Connect(function() setScale(S.ui.scale + 0.1) end)
minusBtn.Activated:Connect(function() setScale(S.ui.scale - 0.1) end)

-- geser tab (dinonaktifkan saat LOCK)
do
    local dragging, startPos, startFrame
    local function begin(i)
        if S.ui.locked then return end
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging, startPos, startFrame = true, i.Position, frame.Position
        end
    end
    frame.InputBegan:Connect(begin)
    dragLbl.InputBegan:Connect(begin)
    titleLbl.InputBegan:Connect(begin)
    UIS.InputChanged:Connect(function(i)
        if dragging and not S.ui.locked and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - startPos
            frame.Position = UDim2.new(startFrame.X.Scale, startFrame.X.Offset + d.X, startFrame.Y.Scale, startFrame.Y.Offset + d.Y)
        end
    end)
    UIS.InputEnded:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
            dragging = false; saveUI()
        end
    end)
end

-- perintah konsol opsional (tab statistik sudah dihapus, tracker tetap jalan di belakang layar)
_G.SABDiceReset = function()
    S.total, S.streakName, S.streak, S.history, S.log, S.trans, S.prev, S.randGuess = 0, nil, 0, {}, {}, {}, nil, nil
    S.hits, S.attempts, S.sumP, S.lastPred, S.hist, S.remotes, S.recent, S.roundGuess = 0, 0, 0, nil, {}, {}, {}, nil
    S.armHit, S.armMiss, S.shown, S.randGuess, S.opps, S.opp = {}, {}, {}, nil, {}, nil
    S.servers = {[game.JobId ~= "" and game.JobId or "studio"] = true}
    for _, c in ipairs(COLORS) do S.counts[c.name] = 0; S.since[c.name] = nil end
    saveData(); render()
end
-- Untuk membaca cara kerja dice: log remote bertanda waktu + isi teks jendela dice saat mulai/selesai.
_G.SABDiceDump = function()
    local parts = {"== VEXORIA SAB RNG DUMP ==", ("lang=%s total=%d akurasi=%d/%d"):format(LANG, S.total, S.hits, S.attempts), "-- snapshot jendela dice --"}
    for _, x in ipairs(S.snaps or {}) do parts[#parts + 1] = x end
    parts[#parts + 1] = "-- remote masuk (terbaru di bawah) --"
    for _, x in ipairs(S.log) do parts[#parts + 1] = x end
    local text = table.concat(parts, "\n")
    if setclipboard then pcall(setclipboard, text) end
    return text
end
_G.SABDiceCopy = function()
    local parts = {("total=%d server=%d akurasi_tebakan=%d/%d"):format(S.total, serverCount(), S.hits, S.attempts)}
    for _, c in ipairs(COLORS) do parts[#parts + 1] = ("%s=%d"):format(c.name, S.counts[c.name]) end
    parts[#parts + 1] = (biasReport())
    local rs = {}
    for k, v in pairs(S.remotes) do rs[#rs + 1] = k .. "x" .. v end
    parts[#parts + 1] = "remote_pembawa_hasil: " .. (#rs > 0 and table.concat(rs, ",") or "-")
    parts[#parts + 1] = "urutan_hasil: " .. table.concat(S.hist, ",")
    local text = table.concat(parts, "\n")
    if setclipboard then pcall(setclipboard, text) end
    return text
end

-- ===== PENCATATAN =====
local function record(name, remoteName, ref)
    local now = tick()
    local fromScreen = (remoteName == "layar")
    local win = (S.lastSrc ~= nil and S.lastSrc ~= fromScreen) and 2 or DEDUPE_SECONDS   -- remote & layar untuk ronde yang sama tidak dihitung dobel
    if name == S.lastKey and now - S.lastT < win then return end
    S.lastKey, S.lastT, S.lastSrc = name, now, fromScreen
    if S.prev then
        S.trans[S.prev] = S.trans[S.prev] or {}
        S.trans[S.prev][name] = (S.trans[S.prev][name] or 0) + 1
    end
    S.prev = name
    if S.lastPred then
        S.attempts += 1; S.sumP += S.lastPredP
        if S.lastPred == name then S.hits += 1; S.armHit[S.lastPred] = (S.armHit[S.lastPred] or 0) + 1
        else S.armMiss[S.lastPred] = (S.armMiss[S.lastPred] or 0) + 1 end
        S.lastPred = nil
    end
    local who
    if ref and ref ~= LP then who = ref
    elseif ref == nil and WEAK_ATTRIBUTION and S.opp and tick() <= S.oppUntil then who = Players:GetPlayerByUserId(S.opp.id) end
    if who then updateProfile(who, name) end
    S.total += 1
    S.randGuess, S.roundGuess = nil, nil
    S.recent[#S.recent + 1] = name
    S.hist[#S.hist + 1] = name
    if #S.hist > 500 then table.remove(S.hist, 1) end
    if remoteName then S.remotes[remoteName] = (S.remotes[remoteName] or 0) + 1 end
    if #S.recent > 30 then table.remove(S.recent, 1) end
    S.counts[name] += 1
    S.since[name] = S.total
    if S.streakName == name then S.streak += 1 else S.streakName, S.streak = name, 1 end
    saveData()
    render()
end

local function brief(v, depth)
    local t = typeof(v)
    if t == "string" then return '"' .. v:sub(1, 40) .. '"' end
    if t == "number" or t == "boolean" or t == "nil" then return tostring(v) end
    if t == "Color3" then return ("rgb(%d,%d,%d)"):format(v.R * 255, v.G * 255, v.B * 255) end
    if t == "Instance" then return v.ClassName .. ":" .. v.Name end
    if t == "table" and depth < 2 then
        local out, n = {}, 0
        for k, x in pairs(v) do
            n += 1; if n > 8 then out[#out + 1] = "..."; break end
            out[#out + 1] = tostring(k) .. "=" .. brief(x, depth + 1)
        end
        return "{" .. table.concat(out, ",") .. "}"
    end
    return t
end
local function summarize(args)
    local out = {}
    for i, v in ipairs(args) do
        out[#out + 1] = brief(v, 0)
        if i >= 6 then break end
    end
    return table.concat(out, " | ")
end
local T0 = tick()

local function referencedPlayer(args)
    local byName = {}
    for _, p in ipairs(Players:GetPlayers()) do byName[p.Name:lower()] = p; byName[p.DisplayName:lower()] = p end
    local found = {}
    local function check(v, depth)
        local t = typeof(v)
        if t == "Instance" then
            if v:IsA("Player") then found[v] = true
            elseif v:IsA("Model") then local p = Players:GetPlayerFromCharacter(v); if p then found[p] = true end end
        elseif t == "number" and v > 1000 and v == math.floor(v) then
            local ok, p = pcall(Players.GetPlayerByUserId, Players, v); if ok and p then found[p] = true end
        elseif t == "string" and #v >= 3 and #v <= 30 then
            local p = byName[v:lower()]; if p then found[p] = true end
        elseif t == "table" and depth < 2 then
            for _, x in pairs(v) do check(x, depth + 1) end
        end
    end
    for _, v in ipairs(args) do check(v, 0) end
    local me
    for p in pairs(found) do if p ~= LP then return p else me = p end end
    return me
end

local hooked = setmetatable({}, {__mode = "k"})
local function hook(remote)
    if hooked[remote] or not (remote:IsA("RemoteEvent") or remote:IsA("UnreliableRemoteEvent")) then return end
    if REMOTE_FILTER ~= "" and remote.Name ~= REMOTE_FILTER then return end
    hooked[remote] = true
    remote.OnClientEvent:Connect(function(...)
        local args = {...}
        S.log[#S.log + 1] = ("%.1fs %s: %s"):format(tick() - T0, remote.Name, summarize(args))
        if #S.log > 120 then table.remove(S.log, 1) end
        local name = detect(args)
        if name then record(name, remote.Name, referencedPlayer(args)) elseif S.showLog then render() end
    end)
end

local RS = game:GetService("ReplicatedStorage")
for _, d in ipairs(RS:GetDescendants()) do hook(d) end
RS.DescendantAdded:Connect(hook)
for _, d in ipairs(workspace:GetDescendants()) do hook(d) end
workspace.DescendantAdded:Connect(hook)


-- ===== DETEKSI "SEDANG DICE" lewat 6 TOMBOL WARNA =====
-- Dice dianggap MULAI saat ke-6 tulisan warna (KUNING, MERAH, BIRU, UNGU, ORANYE, HIJAU) tampil bersamaan di layar,
-- dan dianggap SELESAI saat keenamnya sudah tidak tampil lagi.
local PG = LP:WaitForChild("PlayerGui")
local colorLabels = setmetatable({}, {__mode = "k"})   -- label -> nama warna
local function normText(t) return (tostring(t or ""):lower():gsub("[^%a]", "")) end
local EXACT = {}     -- teks tombol (dinormalisasi) -> nama warna internal, dari SEMUA bahasa
for _, c in ipairs(COLORS) do
    EXACT[normText(c.name)] = c.name
    for _, al in ipairs(c.alias or {}) do local k = normText(al); if k ~= "" then EXACT[k] = c.name end end
    for _, lang in pairs(I18N) do local k = normText(lang.colors[c.name]); if k ~= "" and #k >= 3 then EXACT[k] = EXACT[k] or c.name end end
end
local function colorOfText(text)
    local clean = normText(text)
    if clean == "" then return nil end
    return EXACT[clean]
end
-- Cadangan bebas bahasa: 6 kotak berwarna kuning/merah/biru/ungu/oranye/hijau sejajar dalam satu baris
-- (dipakai otomatis kalau teks tombol game memakai bahasa/aksara yang tidak ada di daftar, mis. Rusia/Jepang/Korea).
local boxCands = setmetatable({}, {__mode = "k"})   -- objek GUI -> nama warna terdekat
local function paletteMatch(col)
    local best, bd = nil, math.huge
    for _, c in ipairs(COLORS) do
        local d = math.sqrt((col.R - c.rgb.R) ^ 2 + (col.G - c.rgb.G) ^ 2 + (col.B - c.rgb.B) ^ 2)
        if d < bd then bd, best = d, c.name end
    end
    return (bd < 0.3) and best or nil
end
local function trackLabel(o)
    if o:IsDescendantOf(gui) then return end   -- abaikan elemen milik tracker sendiri
    if (o:IsA("TextLabel") or o:IsA("TextButton")) and not o:GetAttribute("diceTracked") then
        o:SetAttribute("diceTracked", true)
        colorLabels[o] = colorOfText(o.Text)
        o:GetPropertyChangedSignal("Text"):Connect(function() colorLabels[o] = colorOfText(o.Text) end)
    end
    if (o:IsA("Frame") or o:IsA("TextButton") or o:IsA("ImageButton") or o:IsA("TextLabel")) and not o:GetAttribute("diceBox") then
        o:SetAttribute("diceBox", true)
        local function upd() boxCands[o] = (o.BackgroundTransparency < 0.5) and paletteMatch(o.BackgroundColor3) or nil end
        upd()
        o:GetPropertyChangedSignal("BackgroundColor3"):Connect(upd)
    end
end
local function shown(o, ignoreText)
    if not o.Parent or o.AbsoluteSize.X < 2 or o.AbsoluteSize.Y < 2 then return false end
    if not ignoreText and (o:IsA("TextLabel") or o:IsA("TextButton")) and o.TextTransparency >= 1 then return false end
    local x = o
    while x and x ~= PG do
        if x:IsA("GuiObject") then
            if not x.Visible then return false end
            if x:IsA("CanvasGroup") and x.GroupTransparency >= 1 then return false end
        end
        if x:IsA("ScreenGui") and not x.Enabled then return false end
        x = x.Parent
    end
    return x == PG
end
local function rowCount()
    local vis = {}
    for o, nm in pairs(boxCands) do
        if nm and o.Parent then
            local sz = o.AbsoluteSize
            if sz.X >= 24 and sz.X <= 220 and sz.Y >= 24 and sz.Y <= 220 and shown(o, true) then
                vis[#vis + 1] = {nm = nm, y = o.AbsolutePosition.Y, w = sz.X}
            end
        end
    end
    local best, bestY = 0, nil
    for _, a in ipairs(vis) do
        local names, n = {}, 0
        for _, b in ipairs(vis) do
            if math.abs(a.y - b.y) < 10 and math.abs(a.w - b.w) < 10 and not names[b.nm] then names[b.nm] = true; n += 1 end
        end
        if n > best then best, bestY = n, a.y end
    end
    return best, bestY
end
S.snaps = {}
local function snapshot(phase, root)
    if not root or not root.Parent then return end
    local texts, seenT = {}, {}
    for _, d in ipairs(root:GetDescendants()) do
        if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text ~= "" and shown(d) and not seenT[d.Text] then
            seenT[d.Text] = true; texts[#texts + 1] = d.Text:gsub("[\r\n]+", " ")
        end
    end
    S.snaps[#S.snaps + 1] = ("[%.1fs] %s (%s): %s"):format(tick() - T0, phase, root.Name, table.concat(texts, " || "))
    if #S.snaps > 12 then table.remove(S.snaps, 1) end
end
local function trimName(t) local x = t:gsub("^[@%s]+", ""); x = x:gsub("%s+$", ""); return x end
-- lawan = SATU-SATUNYA pemain lain di server yang namanya tampil di jendela dice (nama/display name atau foto profilnya)
local function findOpponent(root)
    if not root or not root.Parent then return nil end
    local byName = {}
    for _, p in ipairs(Players:GetPlayers()) do if p ~= LP then byName[p.Name:lower()] = p; byName[p.DisplayName:lower()] = p end end
    local hits, n = {}, 0
    for _, d in ipairs(root:GetDescendants()) do
        local p
        if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text ~= "" then
            p = byName[trimName(d.Text):lower()]
        elseif d:IsA("ImageLabel") or d:IsA("ImageButton") then
            local img = tostring(d.Image)
            local id = tonumber(img:match("[?&]id=(%d+)") or img:match("users/(%d+)"))
            if id and id ~= LP.UserId then p = Players:GetPlayerByUserId(id) end
        end
        if p and not hits[p] and shown(d, true) then hits[p] = true; n += 1 end
    end
    if n == 1 then return next(hits) end
    return nil
end
-- ===== BACA HASIL DARI LAYAR =====
-- Setelah ronde dibuka, kotak pilihan (kiri = kamu, kanan = lawan) berubah dari "?"/centang menjadi kotak berwarna.
-- Script membaca dua kotak berwarna itu (di luar baris 6 tombol): warna kotak kanan = pilihan lawan dicatat sebagai hasil;
-- kalau kedua warna sama, ronde diacak ulang (tebakan baru, tidak dicatat).
local function readPicks(root, rowY)
    if not root or not root.Parent then return nil end
    local c = {}
    for o, nm in pairs(boxCands) do
        if nm and o.Parent and o:IsDescendantOf(root) then
            local sz, pos = o.AbsoluteSize, o.AbsolutePosition
            if sz.X >= 24 and sz.X <= 160 and sz.Y >= 24 and sz.Y <= 160 and math.abs(sz.X - sz.Y) <= sz.X * 0.5
                and (not rowY or pos.Y < rowY - 20) and shown(o, true) then
                local dup = false
                for _, q in ipairs(c) do if math.abs(q.x - pos.X) < 8 and math.abs(q.y - pos.Y) < 8 then dup = true; break end end
                if not dup then c[#c + 1] = {nm = nm, x = pos.X, y = pos.Y} end
            end
        end
    end
    if #c ~= 2 then return nil end
    table.sort(c, function(a, b) return a.x < b.x end)
    return c[1].nm, c[2].nm
end
local function scanAll() for _, d in ipairs(PG:GetDescendants()) do trackLabel(d) end end
scanAll()
PG.DescendantAdded:Connect(trackLabel)
task.spawn(function()
    local lastScan, lastRow, rowN, diceRoot, lastOpp = tick(), 0, 0, nil, 0
    local rowY, lastPick, lastPickSeen, pickSig, pickSince, pickDone = nil, 0, 0, nil, 0, false
    while gui.Parent do
        if tick() - lastScan > 2 then lastScan = tick(); pcall(scanAll) end   -- jaring pengaman bila ada objek yang terlewat
        local seen, count = {}, 0
        for o, nm in pairs(colorLabels) do
            if nm and not seen[nm] and shown(o) then seen[nm] = true; count += 1; diceRoot = o:FindFirstAncestorOfClass("ScreenGui") or diceRoot end
        end
        if tick() - lastRow > 0.3 then lastRow = tick(); local ok, n, y = pcall(rowCount); rowN = ok and n or 0; if ok and y then rowY = y end end
        local best = math.max(count, rowN)
        local active = best >= #COLORS
        local oppChanged = false
        if active then
            if tick() - lastOpp > 1.5 then
                lastOpp = tick()
                local ok, plr = pcall(findOpponent, diceRoot)
                if ok and plr and (not S.opp or S.opp.id ~= plr.UserId) then
                    S.opp = {id = plr.UserId, name = plr.Name}; S.roundGuess, S.randGuess = nil, nil; oppChanged = true
                end
            end
            S.oppUntil = tick() + 4            -- masa tenggang agar hasil yang datang setelah jendela tutup tetap dicatat ke lawan ini
        elseif S.opp and tick() > S.oppUntil then
            S.opp = nil; S.roundGuess = nil; oppChanged = true
        end
        if oppChanged then render() end
        -- baca dua kotak pilihan dari layar (ronde dibuka)
        if diceRoot and tick() - lastPick > 0.2 then
            lastPick = tick()
            local ok, l, r = pcall(readPicks, diceRoot, rowY)
            if ok and l and r then
                lastPickSeen = tick()
                local sig = l .. ">" .. r
                if sig ~= pickSig then pickSig, pickSince, pickDone = sig, tick(), false
                elseif not pickDone and tick() - pickSince >= 0.25 then
                    pickDone = true
                    if l == r then
                        S.roundGuess, S.randGuess = nil, nil; render()      -- warna sama = acak ulang
                    else
                        record(r, "layar", S.opp and Players:GetPlayerByUserId(S.opp.id) or nil)
                    end
                end
            elseif pickSig and tick() - lastPickSeen > 0.6 then
                pickSig, pickDone = nil, false
            end
        end
        if active ~= S.inDice or best ~= S.colorsSeen then
            if active and not S.inDice then S.roundGuess, S.randGuess = nil, nil; pickSig, pickDone = nil, false; pcall(snapshot, "MULAI", diceRoot) end
            if (not active) and S.inDice then
                local root = diceRoot
                task.delay(0.4, function() pcall(snapshot, "SELESAI+0.4s", root) end)
                task.delay(1.5, function() pcall(snapshot, "SELESAI+1.5s", root) end)
            end
            S.inDice, S.colorsSeen = active, best
            render()
        end
        task.wait(0.1)
    end
end)

if RELOAD_URL ~= "" and queue_on_teleport then
    pcall(queue_on_teleport, ('loadstring(game:HttpGet("%s"))()'):format(RELOAD_URL))
end

render()
print("[VEXORIA SAB RNG PREDICTION] aktif. Bahasa: " .. LANG)
