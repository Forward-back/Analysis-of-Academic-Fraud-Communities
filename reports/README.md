# 交付材料

当前交付包含 Markdown 源稿、长报告 HTML 与 Word 报告。HTML 可直接双击打开，无外部请求。

| 路径 | 用途 |
|---|---|
| `final-report.md` | 综合报告源稿（冻结版） |
| `final-report.html` | 完整长报告 HTML（交互式，资源在 `assets/html-report/`） |
| `final-report-口播稿.md` | 课堂汇报口播稿（15 分钟提纲） |
| `final-report.docx` | Word 最终报告（按冻结叙事修订的旧版排版） |
| `archive/final-report-v1.html` | 替换前的长报告 HTML 归档 |
| `assets/html-report/` | 长报告样式、脚本、数据与图资产 |
| `templates/` | 课程模板留档 |

长报告右栏数据面板由 `assets/html-report/data.js` 的 `DASH_STATES` 提供每节
`anchor/metrics/glyphs`，由 `app.js` 渲染、`modules.css` 提供样式。

报告数字只从 `data/outputs/` 的冻结表读取，不手工修改核心数值。
发布前运行 `scripts/build_deliverables.ps1`。一致性检查：

```powershell
Rscript -e 'testthat::test_file("tests/testthat/test-report-consistency.R")'
```
