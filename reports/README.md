# 交付材料

当前交付包含 Markdown 源稿、长报告 HTML、课堂演示 HTML 与 Word 报告。HTML 均可直接双击打开，无外部请求。

| 路径 | 用途 |
|---|---|
| `final-report.md` | 综合报告源稿（冻结版） |
| `final-report.html` | 完整长报告 HTML（交互式，资源在 `assets/html-report/`） |
| `presentation.html` | 课堂汇报演示 HTML 主入口（16 页，资源在 `assets/presentation/`） |
| `deck-copy.md` | 演示逐页文案、演讲备注与 Q&A |
| `final-report-口播稿.md` | 课堂汇报口播稿（依托 `presentation.html`） |
| `final-report.docx` | Word 最终报告（由 `final-report.md` 生成） |
| `archive/final-report-v1.html` | 替换前的长报告 HTML 归档 |
| `assets/html-report/` | 长报告样式、脚本、数据与图资产 |
| `assets/presentation/` | 演示层样式、脚本与 `deck-data.js/json` |
| `templates/` | 课程模板留档 |

长报告右栏数据面板由 `assets/html-report/data.js` 的 `DASH_STATES` 提供每节
`anchor/metrics/glyphs`，由 `app.js` 渲染、`modules.css` 提供样式；演示层数据由
`scripts/build_deck_data.R` 从冻结表生成，不手工编辑。

报告与演示数字只从 `data/outputs/` 的冻结表读取，不手工修改核心数值。
发布前运行 `scripts/build_deliverables.ps1`。一致性检查：

```powershell
Rscript -e 'testthat::test_file("tests/testthat/test-report-consistency.R")'
Rscript -e 'testthat::test_file("tests/testthat/test-deck-consistency.R")'
```
