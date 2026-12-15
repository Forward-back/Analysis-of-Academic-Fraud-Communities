# core · 核心源码副本

本目录是期末大作业的核心源码快照（复制于 2026-12-15），保持与根目录同名目录一致，便于打包提交与查阅。

## 内容

| 路径 | 说明 |
|---|---|
| `R/` | 编号化分析管道（数据摄取、清洗、匹配、网络、批次、论文层与社内层模型） |
| `scripts/` | 运行入口、报告模块构建、交付物构建与测试脚本 |
| `app/` | Shiny 四页仪表盘（`app.R`、`R/`、`data/`、`labels.csv`） |
| `config/` | 分析口径、可视化与资助核验参数 |
| `tests/` | 单元、集成与报告一致性测试 |
| `reports/final-report.html` | 交互式长报告 |
| `reports/final-report.md` | Markdown 报告源稿 |
| `reports/assets/html-report/` | 报告前端源码与资产：`style.css`、`modules.css`、`app.js`、`data.js`、`module-data.js`、`charts/`、`figures/`、`textures/` |
| `reports/build_docx/` | Word 报告构建脚本 |
| `renv.lock` | 依赖版本锁 |

未复制：`data/`（原始与分析数据）、`docs/`（文档）、`reports/final-report.docx`、`reports/archive/`、`renv/` 运行库。

## 复现

完整复现需在仓库根目录运行（本副本不含 `data/`）：

```powershell
powershell -ExecutionPolicy Bypass -File scripts/run_in_ascii_stage.ps1 -RScript "scripts/run_tests_fast.R" -IncludeOutputs
Rscript -e 'testthat::test_file("tests/testthat/test-report-consistency.R")'
powershell -ExecutionPolicy Bypass -File scripts/build_deliverables.ps1
```
