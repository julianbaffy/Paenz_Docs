--[[
kurzdokument.lua – Titelblock für das Layout „anlage“ (kurze Dokumente)

Nur aktiv, wenn im YAML-Kopf  layout: anlage  steht. Setzt aus
title, subtitle, reihe, version, date und status einen kompakten Titelblock
an den Anfang des Textes und füllt Kopf-/Fußzeile (siehe
templates/latex/anlage.tex).

  reihe: "Anlage 1 zum Datenschutzkonzept"   (optional, erscheint über dem
                                               Titel und in der Kopfzeile)
]]

local function tex(v)
  if v == nil then return "" end
  local inl
  if type(v) == "string" then inl = pandoc.Inlines(v)
  elseif v.t == "MetaInlines" or pandoc.utils.type(v) == "Inlines" then inl = v
  else inl = pandoc.Inlines(pandoc.utils.stringify(v)) end
  return (pandoc.write(pandoc.Pandoc({pandoc.Plain(inl)}), "latex"):gsub("%s+$", ""))
end

local function datum(d)
  d = pandoc.utils.stringify(d or "")
  local y, m, t = d:match("^(%d%d%d%d)%-(%d%d)%-(%d%d)$")
  if y then return string.format("%d.%d.%s", tonumber(t), tonumber(m), y) end
  return d
end

function Pandoc(doc)
  if not FORMAT:match("latex") and not FORMAT:match("pdf") then return nil end
  local m = doc.meta
  if pandoc.utils.stringify(m.layout or "") ~= "anlage" then return nil end

  local teile = {}
  if m.version then table.insert(teile, "Version " .. tex(m.version)) end
  if m.date then table.insert(teile, "Stand " .. datum(m.date)) end
  if m.status then table.insert(teile, tex(m.status)) end
  local metazeile = table.concat(teile, " \\textperiodcentered\\ ")

  local kopf = string.format(
    "\\gdef\\dokreihe{%s}\\gdef\\dokstatus{%s}\n\\anlagenkopf{%s}{%s}{%s}{%s}",
    tex(m.reihe), tex(m.status), tex(m.reihe), tex(m.title), tex(m.subtitle), metazeile)
  table.insert(doc.blocks, 1, pandoc.RawBlock("latex", kopf))
  return doc
end
