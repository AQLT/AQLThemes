--[[
  Espaces insécables (typographie française).

  Remplace l'espace entre deux mots par une espace insécable :

    - entre un nombre et un symbole ou une unité : 14 %, 25 €, 3 km, 10 h ;
    - dans les nombres écrits avec une espace : 1 000, 12 345,6 ;
    - après « et avant » ;
    - après certaines abréviations : p. 12, n° 3, M. Dupont, et une initiale
      suivie d'un nom : A. Quartier-la-Tente ;
    - avant ; : ! ? si lang: fr (espace fine insécable avant ; ! ?).
      En LaTeX, babel-french ne s'en charge pas : Quarto le charge avec
      shorthands=off, ce qui désactive son espacement automatique.

  Pandoc convertit l'espace insécable (U+00A0) en ~ pour LaTeX et la garde
  telle quelle en HTML : le filtre fonctionne avec tous les formats.
  Le code (`...`), les formules et les blocs de code ne sont pas modifiés.

  Désactivé par défaut. Pour l'activer avec aqlt-beamer et aqlt-revealjs :

    aqlt:
      nbsp: true

  Avec un autre format (pdf, html...), ajouter aussi le filtre :

    filters:
      - aqlt
]]

local NBSP = "\u{00A0}"
local NNBSP = "\u{202F}" -- espace fine insécable

local enabled = false -- activé par aqlt: nbsp: true
local french = false -- ponctuation haute seulement si lang: fr

-- Unités et symboles qui suivent un nombre
local UNITS = {}
for _, u in ipairs({
  "%", "‰", "€", "$", "£", "¥", "°", "°C", "pp", "pt", "pts",
  "k€", "M€", "Md€", "Mds", "Md", "M",
  "mm", "cm", "m", "km", "m²", "km²", "m³", "ha",
  "mg", "g", "kg", "t",
  "ms", "s", "min", "h",
  "ml", "cl", "l", "L",
  "Ko", "Mo", "Go", "To", "Hz", "kHz", "MHz", "GHz", "W", "kW", "MW", "kWh",
}) do
  UNITS[u] = true
end

-- Abréviations suivies d'un mot (ou d'un nombre) qu'on ne sépare pas
local ABBREV = {}
for _, a in ipairs({
  "p.", "pp.", "n°", "N°", "art.", "chap.", "vol.", "fig.", "tab.", "éq.",
  "M.", "MM.", "Mme", "Mmes", "Mlle", "Dr", "Pr",
}) do
  ABBREV[a] = true
end

-- Ponctuation finale à ignorer pour reconnaître une unité : « 14 %), »
local function strip_trailing(s)
  return (s:gsub("[%)%]%.,;:!?»]+$", ""))
end

local function starts_with(s, prefix)
  return s:sub(1, #prefix) == prefix
end

local function ends_with(s, suffix)
  return suffix == "" or s:sub(-#suffix) == suffix
end

-- Faut-il une espace insécable entre prev et next (deux Str) ?
-- Renvoie le caractère à insérer, ou nil.
local function nbsp_between(prev, next)
  -- « texte »
  if ends_with(prev, "«") or starts_with(next, "»") then
    return NBSP
  end
  -- 1 000 ; 12 345,6 ; -1 234
  if prev:match("^[%-%+%(]?%d%d?%d?$") and next:match("^%d%d%d") and not next:match("^%d%d%d%d") then
    return NBSP
  end
  -- nombre suivi d'une unité : 14 % ; 0,5 km ; -25 %
  if prev:match("%d$") and UNITS[strip_trailing(next)] then
    return NBSP
  end
  -- p. 12 ; n° 3 ; M. Dupont
  if ABBREV[prev:gsub("^[%(%[]", "")] then
    return NBSP
  end
  -- initiale suivie d'un nom : A. Quartier
  if prev:match("^%u%.$") and next:match("^%u") then
    return NBSP
  end
  -- ponctuation haute (désactivée dans babel-french par Quarto)
  if french then
    local c = next:match("^[;!?:]")
    if c then
      return c == ":" and NBSP or NNBSP
    end
  end
  return nil
end

local function read_meta(meta)
  local lang = meta.lang and pandoc.utils.stringify(meta.lang) or ""
  french = lang:match("^fr") ~= nil
  local opts = meta.aqlt
  if type(opts) == "table" then
    local v = opts.nbsp
    if v ~= nil then
      if type(v) == "boolean" then
        enabled = v
      else
        enabled = pandoc.utils.stringify(v) == "true"
      end
    end
  end
end

local function fix_inlines(inlines)
  if not enabled then
    return nil
  end
  local changed = false
  for i = 2, #inlines - 1 do
    local sp = inlines[i]
    if sp.t == "Space" or sp.t == "SoftBreak" then
      local prev, next = inlines[i - 1], inlines[i + 1]
      if prev.t == "Str" and next.t == "Str" then
        local char = nbsp_between(prev.text, next.text)
        if char then
          inlines[i] = pandoc.Str(char)
          changed = true
        end
      end
    end
  end
  if changed then
    return inlines
  end
end

return {
  { Meta = read_meta },
  { Inlines = fix_inlines },
}
