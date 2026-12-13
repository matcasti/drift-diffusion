-- Cabecera de artículo y línea «Cite as», al estilo de una revista.
-- Lee el front matter de cada entrada (solo las que tienen `date`):
--   article-type  (por defecto «Original Article»)
--   keywords      (lista; Quarto la muestra en el encabezado)
--   received / accepted (fechas opcionales)
-- Volumen = año − 2025 en romanos; número = mes. Sin mantenimiento a mano.
-- sitio.html mueve el bloque generado dentro del encabezado del título.

local months = { "January", "February", "March", "April", "May", "June", "July",
  "August", "September", "October", "November", "December" }
local romans = { "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X",
  "XI", "XII", "XIII", "XIV", "XV" }

local function str(x)
  if x == nil then return nil end
  local t = pandoc.utils.stringify(x)
  if t == "" then return nil end
  return t
end

local function esc(t)
  return (t:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

local function parse_date(t)
  local y, m, d = t:match("^(%d%d%d%d)-(%d%d?)-(%d%d?)")
  if y then return tonumber(y), tonumber(m), tonumber(d) end
  -- «23 November 2026» (formato de fecha de la separata en PDF)
  local d2, mon2, y2 = t:match("^(%d+)%s+(%a+)%s+(%d%d%d%d)")
  if mon2 then
    for i, name in ipairs(months) do
      if name:lower() == mon2:lower() then return tonumber(y2), i, tonumber(d2) end
    end
  end
  local mon, dd, yy = t:match("^(%a+)%s+(%d+),%s*(%d%d%d%d)")
  if mon then
    for i, name in ipairs(months) do
      if name:lower() == mon:lower() then return tonumber(yy), i, tonumber(dd) end
    end
  end
  return nil
end

local function pretty(t)
  local y, m, d = parse_date(t)
  if not y then return t end
  return string.format("%d %s %d", d, months[m], y)
end

local function authors(meta)
  local a = meta.author
  if a == nil then return nil end
  if pandoc.utils.type(a) == "List" then
    local out = {}
    for _, item in ipairs(a) do
      local nm = item.name or item
      out[#out + 1] = str(nm.literal or nm)
    end
    return table.concat(out, ", ")
  end
  return str(a)
end

function Pandoc(doc)
  local meta = doc.meta
  local date = str(meta.date)
  if not date then return nil end
  local y, m = parse_date(date)
  if not y then return nil end

  local vol = romans[y - 2025] or tostring(y - 2025)
  local kind = str(meta["article-type"]) or "Original Article"

  -- Separata en PDF (Typst): los datos de la cabecera y de la cita pasan como
  -- metadatos a la plantilla assets/typst/typst-template.typ
  if quarto and quarto.doc and quarto.doc.is_format("typst") then
    local path = quarto.doc.input_file or ""
    local slug = path:match("posts/([^/]+)/index%.qmd$")
    local url = slug and ("https://driftdiffusion.com/posts/" .. slug .. "/") or "https://driftdiffusion.com/"
    local who = authors(meta) or ""
    meta["dd-author"] = pandoc.MetaString(who)
    meta["dd-affiliation"] = pandoc.MetaInlines(pandoc.Inlines({pandoc.Str("Escuela de Medicina, Universidad de Magallanes, Punta Arenas, Chile")}))
    meta["dd-jline"] = pandoc.MetaString(string.format("%s. Vol. %s. No. %d. %s %d", kind, vol, m, months[m], y))
    meta["dd-slug"] = pandoc.MetaString(slug or "")
    meta["dd-cite"] = pandoc.MetaInlines(pandoc.Inlines({
      pandoc.Str(who .. " (" .. y .. "). "), pandoc.Emph(pandoc.Inlines(pandoc.utils.stringify(meta.title))),
      pandoc.Str(". Drift & Diffusion, " .. (y - 2025) .. "(" .. m .. "). " .. url)}))
    doc.meta = meta
    return doc
  end

  local rows = {}
  local function row(label, value)
    if value then
      rows[#rows + 1] = '<p><span class="dd-lbl">' .. label .. '.</span> ' .. esc(value) .. '</p>'
    end
  end

  local rec, acc = str(meta.received), str(meta.accepted)
  if rec then row("Received", pretty(rec)) end
  if acc then row("Accepted", pretty(acc)) end

  local front = string.format(
    '<div class="dd-jfront"><p class="dd-jline"><span class="dd-seg">%s</span> <span class="dd-sep">·</span> <span class="dd-seg">Vol.&nbsp;%s</span> <span class="dd-sep">·</span> <span class="dd-seg">No.&nbsp;%d</span> <span class="dd-sep">·</span> <span class="dd-seg">%s&nbsp;%d</span></p>%s</div>',
    esc(kind), vol, m, months[m], y,
    #rows > 0 and ('<div class="dd-jmeta">' .. table.concat(rows) .. '</div>') or '')
  table.insert(doc.blocks, 1, pandoc.RawBlock("html", front))

  local title = str(meta.title) or ""
  local who = authors(meta)
  -- BibTeX: apellido(s) = última palabra del nombre; URL a partir de la ruta del archivo
  local bib_author = who or ""
  local first, last = bib_author:match("^(.-)%s+(%S+)$")
  if first then bib_author = last .. ", " .. first end
  local path = (quarto and quarto.doc and quarto.doc.input_file) or ""
  local slug = path:match("posts/([^/]+)/index%.qmd$")
  local url = slug and ("https://driftdiffusion.com/posts/" .. slug .. "/") or "https://driftdiffusion.com/"
  local key = (last and last:lower():gsub("[^%a]", "") or "dd") .. tostring(y) .. (slug and slug:gsub("[^%a]", ""):sub(1, 12) or "")
  local bib = string.format(
    "@article{%s,\n  author  = {%s},\n  title   = {%s},\n  journal = {Drift \\& Diffusion},\n  volume  = {%d},\n  number  = {%d},\n  year    = {%d},\n  url     = {%s}\n}",
    key, bib_author, title, y - 2025, m, y, url)
  local cite = string.format(
    '<div class="dd-cite"><p><span class="dd-lbl">Cite as</span> %s(%d). <em>%s</em>. Drift &amp; Diffusion, %d(%d).</p>' ..
    '<p class="dd-cite-actions"><button type="button" class="dd-act" data-copy="bibtex">Copy BibTeX</button>' ..
    (slug and '<a class="dd-act" href="index.pdf" download>Download the PDF offprint</a>' or '') .. '</p>' ..
    '<pre class="dd-bibtex" hidden>%s</pre></div>',
    who and (esc(who) .. " ") or "", y, esc(title), y - 2025, m, esc(bib))
  table.insert(doc.blocks, pandoc.RawBlock("html", cite))
  return doc
end
