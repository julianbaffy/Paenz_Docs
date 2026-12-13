--[[
formular.lua – ausfüllbare PDF-Formularfelder aus Markdown

Wird vom Makefile bei jedem Build geladen (--lua-filter). Die LaTeX-Makros
dazu stehen in templates/latex/formular.tex.

Syntax im Markdown (Pandoc "bracketed spans" und "fenced divs"):

  Textfeld:        []{.feld name="vorname"}
                   []{.feld name="ort" breite="5cm"}
                   []{.feld name="notiz" zeilen="4"}   (mehrzeilig)
                   []{.feld name="kuerzel" wert="EI"}   (Vorbelegung)
  Ankreuzfeld:     []{.ankreuzen name="vorstand"} Vorstand
                   []{.ankreuzen name="x" an="ja"}      (vorab angekreuzt)

  Formularblock: Beschriftungen links bündig, Felder füllen den Rest der Zeile.
  Jeder Absatz im Block ist eine Zeile.

      ::: {.formular labelbreite="4cm"}
      Name, Vorname: []{.feld name="name"}

      Funktion: []{.feld name="funktion"}
      :::

  Spalten nebeneinander (jedes innere Div ist eine Spalte):

      :::: spalten
      ::: spalte
      ...
      :::
      ::: spalte
      ...
      :::
      ::::

  Unterschriftslinie (nicht ausfüllbar, für die handschriftliche Unterschrift):

      []{.unterschrift text="Unterschrift Beschäftigte:r"}

Felder ohne name bekommen automatisch einen eindeutigen Namen. Namen müssen
pro Dokument eindeutig sein; doppelte Namen werden automatisch durchnummeriert
(gleichnamige Felder würden sonst im PDF denselben Inhalt teilen).

In anderen Ausgabeformaten als LaTeX/PDF werden Felder als Unterstriche
dargestellt.
]]

local used_names = {}
local counter = 0
local has_fields = false
local in_formular = false

local function is_latex()
  return FORMAT:match("latex") or FORMAT:match("pdf") or FORMAT:match("beamer")
end

local function slug(s)
  s = pandoc.text.lower(s or "")
  s = s:gsub("ä", "ae"):gsub("ö", "oe"):gsub("ü", "ue"):gsub("ß", "ss")
  s = s:gsub("[^%w]+", "-"):gsub("^-+", ""):gsub("-+$", "")
  return s
end

local function unique_name(wanted)
  counter = counter + 1
  local base = slug(wanted)
  if base == "" then base = "feld" .. counter end
  local name = base
  local i = 2
  while used_names[name] do
    name = base .. "-" .. i
    i = i + 1
  end
  used_names[name] = true
  return name
end

-- Escape für PDF-Strings in \TextField-Optionen (Klammern, Backslash, %)
local function tex_escape(s)
  s = s or ""
  s = s:gsub("\\", "\\textbackslash{}")
  s = s:gsub("([%%{}#&_%$])", "\\%1")
  return s
end

local function raw(s) return pandoc.RawInline("latex", s) end

local function text_field(attr, default_width, label_hint)
  has_fields = true
  local a = attr.attributes
  local name = unique_name(a.name or label_hint or "")
  local breite = a.breite or default_width or "6cm"
  local zeilen = tonumber(a.zeilen or "1") or 1
  local wert = tex_escape(a.wert or "")
  if zeilen > 1 then
    return raw(string.format("\\formfeldmehrzeilig{%s}{%s}{%d}{%s}", name, breite, zeilen, wert))
  end
  return raw(string.format("\\formfeld{%s}{%s}{%s}", name, breite, wert))
end

local function check_box(attr, label_hint)
  has_fields = true
  local a = attr.attributes
  local name = unique_name(a.name or label_hint or "")
  local an = (a.an == "ja" or a.an == "true") and "true" or "false"
  return raw(string.format("\\formankreuzen{%s}{%s}", name, an))
end

local function signature(attr)
  local text = attr.attributes.text or "Unterschrift"
  local breite = attr.attributes.breite or "\\linewidth"
  local doc = pandoc.read(text, "markdown")
  local tex = pandoc.write(doc, "latex"):gsub("%s+$", "")
  return raw(string.format("\\formunterschrift{%s}{%s}", breite, tex))
end

local function fallback(attr)
  if attr.classes:includes("ankreuzen") then return pandoc.Str("☐") end
  if attr.classes:includes("unterschrift") then
    return pandoc.Str("______________________________ (" .. (attr.attributes.text or "Unterschrift") .. ")")
  end
  return pandoc.Str("______________________________")
end

local function span_filter(default_width, label_hint)
  return function(el)
    local c = el.classes
    if not (c:includes("feld") or c:includes("ankreuzen") or c:includes("unterschrift")) then
      return nil
    end
    if not is_latex() then return fallback(el.attr) end
    if c:includes("feld") then return text_field(el.attr, default_width, label_hint) end
    if c:includes("ankreuzen") then
      return check_box(el.attr, label_hint)
    end
    return signature(el.attr)
  end
end

-- Formularblock: jede Zeile = Beschriftung + Feld(er) auf Restbreite
local function formular(div)
  if not is_latex() then return nil end
  local lw = div.attributes.labelbreite or "4.5cm"
  local out = { pandoc.RawBlock("latex", "\\begin{formularblock}{" .. lw .. "}") }
  for _, blk in ipairs(div.content) do
    if blk.t == "Para" or blk.t == "Plain" then
      local label, rest, found = {}, {}, false
      for _, il in ipairs(blk.content) do
        if not found and il.t == "Span" and
           (il.classes:includes("feld") or il.classes:includes("ankreuzen")) then
          found = true
        end
        if found then table.insert(rest, il) else table.insert(label, il) end
      end
      if found then
        local hint = pandoc.utils.stringify(label)
        -- Breite eines Feldes ohne eigene Breite: Restzeile
        local filtered = pandoc.Inlines(rest):walk({
          Span = span_filter("\\formrestbreite", hint)
        })
        local line = { raw("\\formzeile{") }
        for _, il in ipairs(label) do table.insert(line, il) end
        table.insert(line, raw("}{"))
        for _, il in ipairs(filtered) do table.insert(line, il) end
        table.insert(line, raw("}"))
        table.insert(out, pandoc.Plain(line))
      else
        table.insert(out, pandoc.walk_block(blk, { Span = span_filter() }))
      end
    else
      table.insert(out, pandoc.walk_block(blk, { Span = span_filter() }))
    end
  end
  table.insert(out, pandoc.RawBlock("latex", "\\end{formularblock}"))
  return out
end

local function spalten(div)
  if not is_latex() then return nil end
  local cols = {}
  for _, blk in ipairs(div.content) do
    if blk.t == "Div" then table.insert(cols, blk) end
  end
  local n = #cols
  if n == 0 then return nil end
  -- Alles in einen RawBlock schreiben, damit zwischen den minipages kein
  -- Absatzwechsel entsteht (sonst stehen die Spalten untereinander).
  local parts = { "\\par\\vspace{0.8em}\\noindent" }
  for i, col in ipairs(cols) do
    local inner = pandoc.Pandoc(col.content):walk({ Span = span_filter() })
    table.insert(parts, string.format(
      "\\begin{minipage}[t]{\\dimexpr(\\linewidth-%d\\columnsep)/%d\\relax}\\setlength{\\parskip}{0.5em}\n%s\n\\end{minipage}%s",
      n - 1, n, pandoc.write(inner, "latex"), i < n and "\\hfill%" or "\\par"))
  end
  return pandoc.RawBlock("latex", table.concat(parts, "\n"))
end

function Pandoc(doc)
  -- 1. Formularblöcke und Spalten (Divs) zuerst, dann übrige Spans
  doc = doc:walk({
    Div = function(div)
      if div.classes:includes("formular") then return formular(div) end
      return nil
    end
  })
  doc = doc:walk({
    Div = function(div)
      if div.classes:includes("spalten") then return spalten(div) end
      return nil
    end
  })
  -- Absätze, die mit einem Ankreuzfeld beginnen: hängender Einzug, damit
  -- umbrochener Text bündig neben dem Kästchen weiterläuft
  if is_latex() then
    doc = doc:walk({
      Para = function(p)
        local first = p.content[1]
        if first and first.t == "Span" and first.classes:includes("ankreuzen") then
          -- (\\hangindent wirkt in der Form-Umgebung von hyperref nicht,
          --  daher steht der Text in einer \\parbox neben dem Kästchen)
          local rest = pandoc.Inlines({})
          for i = 2, #p.content do rest:insert(p.content[i]) end
          while rest[1] and (rest[1].t == "Space" or rest[1].t == "SoftBreak") do
            rest:remove(1)
          end
          local out = pandoc.Inlines({ first,
            raw("\\hspace{0.3em}\\parbox[t]{\\dimexpr\\linewidth-1.5em\\relax}{\\raggedright{}") })
          out:extend(rest)
          out:insert(raw("}"))
          p.content = out
          return p
        end
      end
    })
  end
  doc = doc:walk({ Span = span_filter() })
  -- 2. Ganzer Textkörper in eine Form-Umgebung (hyperref), falls Felder da sind
  if has_fields and is_latex() then
    table.insert(doc.blocks, 1, pandoc.RawBlock("latex", "\\begin{Form}"))
    table.insert(doc.blocks, pandoc.RawBlock("latex", "\\end{Form}"))
  end
  return doc
end
