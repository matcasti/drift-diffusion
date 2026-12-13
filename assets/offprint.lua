-- Separata en PDF (Typst): adapta a papel lo que en la web es interactivo o de
-- navegación. Solo actúa en formato typst; en HTML no toca nada.
--   * quita la navegación de series, los interactivos y la portada
--   * epígrafe, «A little history» y notas al margen pasan a las funciones
--     dd-epigraph, dd-history y dd-note de assets/typst/typst-template.typ
--   * los enlaces internos (../otra-entrada/index.qmd) apuntan al sitio web

local SITE = "https://driftdiffusion.com/"

local function is_typst()
  return quarto and quarto.doc and quarto.doc.is_format("typst")
end

-- también las salidas de texto de R (en la web acompañan al código plegado; en
-- papel, sin el código, quedan sueltas). Figuras y tablas sí se conservan.
local drop = { ["dd-series-top"] = true, ["dd-series-nav"] = true, ["dd-live"] = true,
               ["dd-hero"] = true, ["dd-play"] = true, ["cell-output-stdout"] = true,
               ["cell-output-stderr"] = true }

local function has(el, cls)
  for _, c in ipairs(el.classes) do if c == cls then return true end end
  return false
end

local function raw(s) return pandoc.RawBlock("typst", s) end

local function inner_blocks(div, cls)
  for _, b in ipairs(div.content) do
    if b.t == "Div" and has(b, cls) then return b.content end
  end
  return pandoc.Blocks({})
end

local function Div(el)
  for cls, _ in pairs(drop) do
    if has(el, cls) then return {} end
  end
  if has(el, "dd-epigraph") then
    local out = pandoc.Blocks({ raw("#dd-epigraph([") })
    out:extend(inner_blocks(el, "dd-epi-q"))
    out:insert(raw("], ["))
    out:extend(inner_blocks(el, "dd-epi-src"))
    out:insert(raw("])"))
    return out
  end
  if has(el, "dd-history") then
    local out = pandoc.Blocks({ raw("#dd-history[") })
    for _, b in ipairs(el.content) do
      if not (b.t == "Div" and has(b, "dd-history-h")) then out:insert(b) end
    end
    out:insert(raw("]"))
    return out
  end
  if has(el, "dd-note") then
    local out = pandoc.Blocks({ raw("#dd-note[") })
    out:extend(el.content)
    out:insert(raw("]"))
    return out
  end
end

local function Link(el)
  local t = el.target
  local slug = t:match("^%.%./([%w%-]+)/index%.qmd") or t:match("^%.%./([%w%-]+)/?$")
  if slug then el.target = SITE .. "posts/" .. slug .. "/"; return el end
  local page = t:match("^%.%./%.%./([%w%-]+)%.qmd$") or t:match("^/([%w%-]+)%.qmd$")
  if page then el.target = SITE .. (page == "index" and "" or (page .. ".html")); return el end
end

-- Matemáticas: Typst ya espacia bien las relaciones; los ajustes finos de KaTeX
-- (\;, \!, \bigl…) se traducen mal, así que se quitan o se simplifican.
local function Math(el)
  local t = el.text
  t = t:gsub("\\;", " "):gsub("\\!", "")
  t = t:gsub("\\[bB]igg?[lr]%s*", "")
  el.text = t
  return el
end

if is_typst() then
  return { { Div = Div, Link = Link, Math = Math } }
end
return {}
