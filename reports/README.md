# 交付材料

当前交付格式为 Markdown 与交互式 HTML。HTML 报告可直接双击打开，资源在同目录 `assets/html-report/`。

| 路径 | 用途 |
|---|---|
| `final-report.md` | 综合报告源稿 |
| `final-report.html` | 交互式 HTML 报告主入口 |
| `presentation-outline.md` | 汇报提纲 |
| `assets/figures/` | 由构建脚本生成的报告图（旧版） |
| `assets/html-report/` | HTML 报告样式、脚本、数据与图资产 |
| `templates/` | 课程模板留档 |

报告数字只从 `data/outputs/` 读取，不手工修改核心数值。
不得手工维护 `assets/figures/` 与 `data/outputs/final/figures/` 的双份图片。
发布前运行 `scripts/build_deliverables.ps1`。
HTML 报告的脚本、样式、图资产与 `final-report.html` 必须随报告一起提交；报告数值一致性检查：

```powershell
Rscript -e 'testthat::test_file("tests/testthat/test-report-consistency.R")'
```
