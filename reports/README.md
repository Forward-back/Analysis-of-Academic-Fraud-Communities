# 交付材料

当前交付格式为 Markdown 与交互式 HTML。HTML 报告可直接双击打开，资源在同目录 `assets/html-report/`。

| 路径 | 用途 |
|---|---|
| `final-report.md` | 综合报告源稿 |
| `final-report.html` | 交互式 HTML 报告主入口 |
| `presentation-outline.md` | 汇报提纲 |
| `assets/figures/` | 由构建脚本生成的报告图（旧版） |
| `assets/html-report/` | HTML 报告样式、脚本、数据与图资产 |
| `assets/html-report/charts/` | 九个本地交互模块（样本流、事件台、阈值、支持矩阵、审计簇、论文层、判断触发器、证据登记、SVG 灯箱） |
| `assets/html-report/module-data.js` | 由 `scripts/build_report_modules.R` 从冻结表生成，不手工编辑 |
| `templates/` | 课程模板留档 |

HTML 右栏数据面板由 `assets/html-report/data.js` 的 `DASH_STATES` 提供每节
`anchor/metrics/glyphs`，由 `app.js` 渲染、`modules.css` 提供样式；改动后运行
`tests/testthat/test-report-consistency.R`。

报告数字只从 `data/outputs/` 读取，不手工修改核心数值。
不得手工维护 `assets/figures/` 与 `data/outputs/final/figures/` 的双份图片。
发布前运行 `scripts/build_deliverables.ps1`。
HTML 报告的脚本、样式、图资产与 `final-report.html` 必须随报告一起提交；报告数值一致性检查：

```powershell
Rscript -e 'testthat::test_file("tests/testthat/test-report-consistency.R")'
```
