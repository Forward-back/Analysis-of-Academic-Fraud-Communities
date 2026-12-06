"""Build reports/final-report.docx from reports/final-report.md.

Formatting follows the course template (reports/templates/R课程项目报告.docx):
title 宋体三号 bold centered; level-1 headings centered 四号, level-2 headings
left-aligned 四号, no extra space before/after; body 宋体小四 with Times New
Roman for non-Chinese, first-line indent two characters, 1.25 line spacing.
"""

import json
import os
import re
import sys

from docx import Document
from docx.enum.section import WD_SECTION
from docx.enum.table import WD_TABLE_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH, WD_BREAK, WD_LINE_SPACING
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Cm, Pt

BASE = os.path.abspath("reports/build_docx")
MD = os.path.abspath("reports/final-report.md")
OUT = os.path.abspath("reports/final-report.docx")

SONG = "宋体"
TNR = "Times New Roman"
SIZE_TITLE = Pt(16)      # 三号
SIZE_HEAD = Pt(14)       # 四号
SIZE_BODY = Pt(12)       # 小四
SIZE_SMALL = Pt(10.5)    # 五号
LINE = 1.25
INDENT = Pt(24)          # two 12pt characters

PHOTO_WIDTH = Cm(14.5)


def set_run_font(run, size=SIZE_BODY, bold=None, font_cn=SONG, font_en=TNR, italic=None):
    run.font.name = font_en
    run.font.size = size
    if bold is not None:
        run.bold = bold
    if italic is not None:
        run.italic = italic
    rpr = run._element.get_or_add_rPr()
    rfonts = rpr.find(qn("w:rFonts"))
    if rfonts is None:
        rfonts = OxmlElement("w:rFonts")
        rpr.insert(0, rfonts)
    rfonts.set(qn("w:ascii"), font_en)
    rfonts.set(qn("w:hAnsi"), font_en)
    rfonts.set(qn("w:eastAsia"), font_cn)
    rfonts.set(qn("w:cs"), font_en)


def para_spacing(p, before=Pt(0), after=Pt(0), line=LINE):
    pf = p.paragraph_format
    pf.space_before = before
    pf.space_after = after
    pf.line_spacing = line
    pf.widow_control = True


def add_inline(p, text, size=SIZE_BODY):
    """Parse **bold** and `code` spans into runs."""
    tokens = re.split(r"(\*\*.+?\*\*|`[^`]+`)", text)
    for tok in tokens:
        if not tok:
            continue
        if tok.startswith("**") and tok.endswith("**") and len(tok) > 4:
            r = p.add_run(tok[2:-2])
            set_run_font(r, size, bold=True)
        elif tok.startswith("`") and tok.endswith("`") and len(tok) > 2:
            r = p.add_run(tok[1:-1])
            set_run_font(r, Pt(10.5), font_en="Consolas")
        else:
            r = p.add_run(tok)
            set_run_font(r, size)


def add_body(doc, text):
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
    p.paragraph_format.first_line_indent = INDENT
    para_spacing(p)
    add_inline(p, text)
    return p


def add_caption(doc, text):
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.first_line_indent = None
    para_spacing(p, before=Pt(3), after=Pt(6))
    add_inline(p, text, SIZE_SMALL)
    return p


def add_heading(doc, text, level):
    p = doc.add_paragraph()
    if level == 1:
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    else:
        p.alignment = WD_ALIGN_PARAGRAPH.LEFT
    p.paragraph_format.first_line_indent = None
    para_spacing(p)
    p.paragraph_format.keep_with_next = True
    add_inline(p, text, SIZE_HEAD)
    for r in p.runs:
        r.bold = True
    # outline level so Word navigation/TOC recognises the heading
    ppr = p._element.get_or_add_pPr()
    outline = OxmlElement("w:outlineLvl")
    outline.set(qn("w:val"), str(level - 1))
    ppr.append(outline)
    return p


def add_picture(doc, png_path, caption=None):
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.first_line_indent = None
    para_spacing(p, before=Pt(3), after=Pt(0))
    p.paragraph_format.keep_with_next = True
    run = p.add_run()
    run.add_picture(png_path, width=PHOTO_WIDTH)
    if caption:
        add_caption(doc, caption)


def set_cell_text(cell, text, bold=False):
    cell.text = ""
    p = cell.paragraphs[0]
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    para_spacing(p)
    p.paragraph_format.first_line_indent = None
    add_inline(p, text, SIZE_SMALL)
    for r in p.runs:
        if bold:
            r.bold = True
        set_run_font(r, SIZE_SMALL, bold=bold if bold else None)


def add_table(doc, rows):
    ncols = len(rows[0])
    table = doc.add_table(rows=len(rows), cols=ncols)
    table.style = "Table Grid"
    table.alignment = WD_TABLE_ALIGNMENT.CENTER
    table.autofit = True
    for i, row in enumerate(rows):
        cells = table.rows[i].cells
        for j, val in enumerate(row[:ncols]):
            set_cell_text(cells[j], val, bold=(i == 0))
        for cell in cells:
            tcpr = cell._tc.get_or_add_tcPr()
            valign = OxmlElement("w:vAlign")
            valign.set(qn("w:val"), "center")
            tcpr.append(valign)
    # repeat header row on page breaks
    tr = table.rows[0]._tr
    trpr = tr.get_or_add_trPr()
    header = OxmlElement("w:tblHeader")
    header.set(qn("w:val"), "true")
    trpr.append(header)
    # spacing paragraph after table
    after = doc.add_paragraph()
    para_spacing(after, after=Pt(0))
    after.paragraph_format.line_spacing = Pt(0)
    for r in after.runs:
        r.font.size = Pt(1)


def add_page_number_footer(section):
    footer = section.footer
    if footer.is_linked_to_previous:
        footer.is_linked_to_previous = False
    p = footer.paragraphs[0]
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    run = p.add_run()
    set_run_font(run, SIZE_SMALL)
    fld_begin = OxmlElement("w:fldChar")
    fld_begin.set(qn("w:fldCharType"), "begin")
    instr = OxmlElement("w:instrText")
    instr.set(qn("xml:space"), "preserve")
    instr.text = " PAGE "
    fld_end = OxmlElement("w:fldChar")
    fld_end.set(qn("w:fldCharType"), "end")
    run._r.append(fld_begin)
    run._r.append(instr)
    run._r.append(fld_end)
    # restart numbering at 1 for this section
    sect_pr = section._sectPr
    pg = sect_pr.find(qn("w:pgNumType"))
    if pg is None:
        pg = OxmlElement("w:pgNumType")
        sect_pr.append(pg)
    pg.set(qn("w:start"), "1")


TABLE_WIDTHS = {
    "原因族": [Cm(2.6), Cm(2.8), Cm(2.8), Cm(2.8), Cm(2.6), Cm(2.4)],
    "情境": [Cm(2.6), Cm(3.4), Cm(3.4), Cm(3.4), Cm(3.2)],
    "级别": [Cm(2.0), Cm(5.0), Cm(5.2), Cm(3.6)],
    "类型": [Cm(2.2), Cm(1.7), Cm(2.5), Cm(2.1), Cm(1.8), Cm(1.8), Cm(2.0), Cm(1.9)],
}


def table_widths(rows):
    ncols = len(rows[0])
    if rows and rows[0]:
        first = rows[0][0]
        for key, widths in TABLE_WIDTHS.items():
            if first.startswith(key) and len(widths) == ncols:
                return widths
    return [Cm(16.0 / ncols)] * ncols


def add_table(doc, rows):
    ncols = len(rows[0])
    table = doc.add_table(rows=len(rows), cols=ncols)
    table.style = "Table Grid"
    table.alignment = WD_TABLE_ALIGNMENT.CENTER
    table.autofit = False
    table.allow_autofit = False
    widths = table_widths(rows)
    for j, w in enumerate(widths):
        table.columns[j].width = w
    # fixed layout + tighter cell margins
    tbl_pr = table._tbl.tblPr
    layout = OxmlElement("w:tblLayout")
    layout.set(qn("w:type"), "fixed")
    tbl_pr.append(layout)
    mar = OxmlElement("w:tblCellMar")
    for side in ("top", "bottom"):
        el = OxmlElement(f"w:{side}")
        el.set(qn("w:w"), "40")
        el.set(qn("w:type"), "dxa")
        mar.append(el)
    tbl_pr.append(mar)
    for i, row in enumerate(rows):
        cells = table.rows[i].cells
        for j, val in enumerate(row[:ncols]):
            cells[j].width = widths[j]
            set_cell_text(cells[j], val, bold=(i == 0))
        for cell in cells:
            tcpr = cell._tc.get_or_add_tcPr()
            valign = OxmlElement("w:vAlign")
            valign.set(qn("w:val"), "center")
            tcpr.append(valign)
        trpr = table.rows[i]._tr.get_or_add_trPr()
        cant = OxmlElement("w:cantSplit")
        trpr.append(cant)
    # repeat header row on page breaks
    tr = table.rows[0]._tr
    trpr = tr.get_or_add_trPr()
    header = OxmlElement("w:tblHeader")
    header.set(qn("w:val"), "true")
    trpr.append(header)


def build_cover(doc):
    for _ in range(2):
        p = doc.add_paragraph()
        para_spacing(p)
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    para_spacing(p)
    r = p.add_run("华东理工大学")
    set_run_font(r, SIZE_TITLE)
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    para_spacing(p)
    r = p.add_run("2026–2027 学年第一学期")
    set_run_font(r, SIZE_TITLE)
    for _ in range(2):
        p = doc.add_paragraph()
        para_spacing(p)
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    para_spacing(p)
    r = p.add_run("《商务决策分析与 R 语言》实验报告")
    set_run_font(r, SIZE_HEAD)
    for _ in range(4):
        p = doc.add_paragraph()
        para_spacing(p)
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    para_spacing(p)
    r = p.add_run("中国大陆撤稿论文的到达机制与核查配置")
    set_run_font(r, SIZE_TITLE, bold=True)
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    para_spacing(p)
    r = p.add_run("——基于 R 的数据探索与治理线索")
    set_run_font(r, SIZE_TITLE, bold=True)
    for _ in range(4):
        p = doc.add_paragraph()
        para_spacing(p)
    for label in ("专    业", "姓    名", "学    号", "班    级", "指导教师", "日    期"):
        p = doc.add_paragraph()
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        para_spacing(p)
        r = p.add_run(f"{label}：____________")
        set_run_font(r, SIZE_HEAD)


def main():
    with open(MD, encoding="utf-8") as f:
        lines = f.read().split("\n")

    with open(os.path.join(BASE, "svg_manifest.json"), encoding="utf-8") as f:
        manifest = json.load(f)
    png_by_rel = {}
    for it in manifest:
        rel = it["src"].replace("\\", "/")
        rel = rel.split("figures/", 1)[1]
        png_by_rel[rel] = os.path.join(BASE, "png", f"fig{it['i']:02d}.png")

    doc = Document()
    sec = doc.sections[0]
    sec.page_width = Cm(21.0)
    sec.page_height = Cm(29.7)
    sec.left_margin = Cm(2.5)
    sec.right_margin = Cm(2.5)
    sec.top_margin = Cm(2.8)
    sec.bottom_margin = Cm(2.5)
    # cover
    build_cover(doc)

    # body section: page numbering restarts at 1, cover stays unnumbered
    body_sec = doc.add_section(WD_SECTION.NEW_PAGE)
    body_sec.page_width = Cm(21.0)
    body_sec.page_height = Cm(29.7)
    body_sec.left_margin = Cm(2.5)
    body_sec.right_margin = Cm(2.5)
    body_sec.top_margin = Cm(2.8)
    body_sec.bottom_margin = Cm(2.5)
    add_page_number_footer(body_sec)

    # normal style baseline
    normal = doc.styles["Normal"]
    normal.font.name = TNR
    normal.font.size = SIZE_BODY
    normal.element.rPr.rFonts.set(qn("w:eastAsia"), SONG)

    title_seen = False
    i = 0
    n = len(lines)
    unmatched = []
    while i < n:
        line = lines[i].rstrip()
        stripped = line.strip()
        if not stripped:
            i += 1
            continue
        if stripped.startswith("# ") and not title_seen:
            title_seen = True
            i += 1
            continue
        if stripped.startswith("## "):
            add_heading(doc, stripped[3:].strip(), 1)
            i += 1
            continue
        if stripped.startswith("### "):
            add_heading(doc, stripped[4:].strip(), 2)
            i += 1
            continue
        m = re.match(r"!\[[^\]]*\]\(([^)]+)\)", stripped)
        if m:
            rel = m.group(1).strip()
            rel_key = rel.replace("../data/outputs/audits/figures/", "")
            rel_key = rel_key.replace("/", "/")
            png = png_by_rel.get(rel_key)
            if png is None:
                unmatched.append(rel)
                i += 1
                continue
            add_picture(doc, png)
            i += 1
            continue
        if stripped.startswith("表 ") and re.match(r"^表 \d+", stripped):
            add_caption(doc, stripped)
            i += 1
            continue
        if stripped.startswith("图 ") and re.match(r"^图 \d+", stripped):
            add_caption(doc, stripped)
            i += 1
            continue
        if stripped.startswith("|"):
            rows = []
            while i < n and lines[i].strip().startswith("|"):
                cells = [c.strip() for c in lines[i].strip().strip("|").split("|")]
                if not all(re.fullmatch(r":?-{2,}:?", c) for c in cells):
                    rows.append(cells)
                i += 1
            if rows:
                add_table(doc, rows)
            continue
        if stripped.startswith("**摘要**") or stripped.startswith("**关键词**"):
            p = doc.add_paragraph()
            p.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
            p.paragraph_format.first_line_indent = INDENT
            para_spacing(p)
            add_inline(p, stripped)
            i += 1
            continue
        add_body(doc, stripped)
        i += 1

    if unmatched:
        print("UNMATCHED IMAGES:", unmatched)
        sys.exit(2)

    doc.core_properties.title = "中国大陆撤稿论文的到达机制与核查配置：基于 R 的数据探索与治理线索"
    doc.core_properties.author = "商务决策分析与 R 语言课程报告"
    doc.save(OUT)
    print("saved", OUT, os.path.getsize(OUT), "bytes")


if __name__ == "__main__":
    main()
