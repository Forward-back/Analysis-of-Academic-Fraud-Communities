# AGENTS.md

路由入口。细则单源维护在 [CONTEXT.md](CONTEXT.md)、[CONTRIBUTING.md](CONTRIBUTING.md) 与 [文档索引](docs/00_文档索引.md)，本文不重复抄写。

## 按任务路由

| 任务 | 先读 |
|---|---|
| 术语、分析口径、解释边界 | [CONTEXT.md](CONTEXT.md) |
| 提交、PR、变更分类、禁止提交 | [CONTRIBUTING.md](CONTRIBUTING.md) |
| 研究/数据/方法/结果文档地图 | [docs/00_文档索引.md](docs/00_文档索引.md) |
| 目录与制品边界 | [ADR 0002](docs/08_决策记录/0002_仓库文件与制品契约.md) |
| 复现与中文路径限制 | [复现说明](docs/05_运维与复现/04_复现说明.md) |
| 验收门槛与已知风险 | [质量门槛](docs/05_运维与复现/03_质量门槛.md) / [风险登记](docs/05_运维与复现/06_风险登记.md) |

## 常用命令

```powershell
# 快测（仅 unit 层，本机约 12 秒）
powershell -ExecutionPolicy Bypass -File scripts/run_in_ascii_stage.ps1 -RScript "scripts/run_tests_fast.R" -IncludeOutputs

# 全测（含集成层，收尾或合并前跑一次）
powershell -ExecutionPolicy Bypass -File scripts/run_tests.ps1

# 报告数值一致性
Rscript -e 'testthat::test_file("tests/testthat/test-report-consistency.R")'

# 交付物构建
powershell -ExecutionPolicy Bypass -File scripts/build_deliverables.ps1
```

## 红线

- 不直接 push `main`：短分支 + PR，合并条件见 CONTRIBUTING。
- 不改 `data/raw/`、`data/cache/`；不提交 `data/interim/`、`data/processed/` 大对象。
- API key、邮箱、绝对路径不入库。
- 研究口径变更先新增 ADR（`docs/08_决策记录/`），再改代码与文档。
- 报告与应用的数字只从冻结审计表读取，不手抄。

## oil-dev 开发约定

- 快测：`scripts/run_tests_fast.R`，仅 `test-unit-*`，目标 ≤30 秒；编码途中按改动范围跑，改完必跑一次。
- 全测：`scripts/run_tests.ps1`（含 `test-integration-*` 与 `test-report-consistency.R`），仅收尾或合并前跑。
- 高风险目录：`R/`（编号分析管道）、`config/`（口径参数）、`renv.lock`（依赖锁）；改动需在 PR 说明影响面。
- 禁改目录：`data/raw/`、`data/cache/` 只读输入。
- 门禁：全测通过、Markdown 链接可解析、manifest 无绝对路径（CONTRIBUTING 合并条件）。
