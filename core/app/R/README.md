# Shiny 模块

实际结构：

- `data.R`：冻结表读取、中文标签和格式化辅助函数。
- `theme.R`：`bs_theme()`、项目 CSS 和图形主题。
- `modules/mod_coverage.R`：数据覆盖页。
- `modules/mod_primary.R`：原因族结构页。
- `modules/mod_network.R`：网络与审计簇页。
- `modules/mod_event.R`：2023 与资助页。

模块只读取 `data/outputs/app/` 或构建后的 `app/data/`，不重算全量结果。
筛选使用 `reactive`，下载使用 `eventReactive`，本地数据目录切换使用 `observeEvent`。
