# Vereinsdokumente

Satzung, Datenschutzkonzept und Pädagogisches Konzept als Markdown,
versioniert mit Git, generiert als PDF mit [Pandoc](https://pandoc.org/).

## Struktur

```
docs/                        Markdown-Quelldateien (eine Datei je Dokument)
templates/weasyprint/        HTML-Vorlage + CSS für den WeasyPrint-Weg
templates/latex/             LaTeX-Header (header.tex, formular.tex, anlage.tex)
templates/pandoc/            Lua-Filter (ausfüllbare Felder, Titelblock für Anlagen)
dist/                        generierte PDFs (nicht versioniert, siehe .gitignore)
.github/workflows/           GitHub Actions: baut PDFs automatisch
```

## Voraussetzungen (lokal)

- [Pandoc](https://pandoc.org/installing.html)

- eine LaTeX-Distribution mit XeLaTeX
  `sudo apt install texlive-xetex texlive-latex-extra texlive-fonts-extra fonts-noto`
  (unter macOS: [MacTeX](https://www.tug.org/mactex/))

## PDFs bauen

```bash
make                   # alle Dokumente, LaTex (Standard)
make satzung           # nur die Satzung
make clean             # dist/ löschen (wird bei make neu erstellt)
```

Die PDFs landen in `dist/`. Unterordner in `/docs` werden auch in `/dist`erstellt. 

## YAML Struktur

```m
---
title: "Datenschutzkonzept"
subtitle: "Muster e. V."
status: "Entwurf"
version: "0.1.0"
date: "2026-09-21"
lang: de
toc: true
frontpage: true
draft: false
breadcrumps: false
---
```

Titelseite (wenn title: true), Status (z. B. „Entwurf"), Versionsnummer und Datum, Inhaltsverzeichnis (wenn toc: true),
durchnummerierte Überschriften bzw. Paragraphen, Kopfzeile mit
breadcrumps der sections und Logo, Fußzeile mit Versionsnummer und Seitenzahl.

Zusätzliche Felder für kurze Dokumente (siehe „Layout für Anlagen"):

```m
layout: anlage
reihe: "Anlage 1 zum Datenschutzkonzept"
```

Farben und Schrift ändern:
`templates/latex/header.tex` (`\definecolor{vereinfarbe}{...}`).

## Layout für Anlagen (kurze Dokumente)

Mit `layout: anlage` im YAML-Kopf wird statt Titelseite und
Inhaltsverzeichnis ein kompakter Titelblock oben auf Seite 1 gesetzt
(Reihe, Titel, Untertitel, Version, Stand, Status). Die Kopfzeile zeigt die
`reihe` (z. B. „Anlage 1 zum Datenschutzkonzept") und das Logo, auf Seite 1
nur das Logo. Abschnitte werden nummeriert (1., 2., …), Absätze stehen mit
Abstand statt Einzug. Gestaltung: `templates/latex/anlage.tex`.
Beispiel: `docs/Datenschutz/anlage-1-verpflichtungserklaerung.md`.

## Ausfüllbare Formularfelder

In jedem Dokument können PDF-Formularfelder gesetzt werden, die man in
Acrobat, Vorschau (macOS) oder im Browser am Bildschirm ausfüllen kann.
Leer ausgedruckt bleiben sie als Schreiblinie bzw. Kästchen sichtbar.

```m
Name: []{.feld name="name"}                     Textfeld (6 cm)
Ort: []{.feld name="ort" breite="4cm"}          Textfeld mit Breite
[]{.feld name="notiz" zeilen="4"}               mehrzeiliges Textfeld
[]{.ankreuzen name="ja"} Ich stimme zu.         Ankreuzfeld
[]{.unterschrift text="Unterschrift"}           Unterschriftslinie

::: {.formular labelbreite="4cm"}               Beschriftung links,
Name, Vorname: []{.feld name="name"}            Feld füllt den Rest der Zeile
Funktion: []{.feld name="funktion"}
:::

:::: spalten                                    Spalten nebeneinander,
::: spalte                                      z. B. für zwei Unterschriften
...
:::
::: spalte
...
:::
::::
```

`name` muss je Dokument eindeutig sein (fehlt er, wird er erzeugt).
Umsetzung: `templates/pandoc/formular.lua` und `templates/latex/formular.tex`.

## Ein neues Dokument ergänzen

1. Neue Datei unter `docs/` anlegen, z. B. `docs/finanzordnung.md`, mit
   demselben YAML-Kopf wie die bestehenden Dokumente (s. o.).
3. `make` ausführen.

## Versionierung und Beschlüsse

- Jede inhaltliche Änderung ist ein normaler Git-Commit; das `version`-Feld
  im YAML-Kopf des jeweiligen Dokuments von Hand hochzählen
  (z. B. `0.1.0` → `0.2.0`), damit sie auf dem PDF sichtbar ist.
- Für beschlossene Fassungen (z. B. nach einer Mitgliederversammlung) einen
  Git-Tag setzen, etwa:

  ```bash
  git tag -a satzung-2026-11-mv -m "Satzung, beschlossen MV 11/2026"
  git push --tags
  ```

- Ein GitHub-**Release** aus diesem Tag lässt die Workflow-Datei
  `.github/workflows/build-pdfs.yml` automatisch anspringen: Sie baut alle
  PDFs und hängt sie als Dateien an das Release an. So findet sich zu jeder
  beschlossenen Fassung ein fertiges PDF unter „Releases", ohne dass
  jemand lokal Pandoc installieren muss.
- Bei jedem Push auf `main` und bei jedem Pull Request werden die PDFs
  zusätzlich als Build-Artefakt bereitgestellt (Tab „Actions" → Workflow-Lauf
  → „Artifacts"), praktisch zum schnellen Gegenlesen von Änderungsvorschlägen.

## Änderungsvorschläge

Änderungen am besten über einen eigenen Branch und einen Pull Request
einreichen. GitHub zeigt dabei den reinen Text-Diff der Markdown-Datei an;
Vorstand oder Mitglieder können Zeilen direkt kommentieren, bevor der
Vorschlag in `main` übernommen wird.

# To Do

- Weitere Anlagen zum Datenschutzkonzept mit Eingabefeldern (Übergabeprotokoll Dokumentation an Eltern bei Austritt, Foto-Einwilligung, Vorfallmeldung, …)
- Aktuelle Dateien als MD einpflegen. Bisher nur Plazhalter, außer Pädagorisches Konzept.
- GitHub-Workflow baut noch mit WeasyPrint statt XeLaTeX; Arial fehlt unter Ubuntu.