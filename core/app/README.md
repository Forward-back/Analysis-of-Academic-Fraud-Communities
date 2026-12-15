# Shiny 应用

应用读取 `data/outputs/app/` 的预计算结果，不在页面启动时重算全量网络或模型。
本地运行时可通过导航栏“数据目录”按钮切换预计算数据目录；部署版默认读取
`app/data/`，不向浏览器暴露服务器文件系统。

代码采用 `app.R` + 页面级模块：

```text
app/
├─ app.R                 # bslib 主题、导航、数据源选择、模块组装
├─ labels.csv            # 中文界面标签
├─ R/
│  ├─ data.R             # 冻结表读取、格式化与标签
│  ├─ theme.R            # bs_theme、项目 CSS、图形主题
│  └─ modules/
│     ├─ mod_coverage.R  # 数据覆盖
│     ├─ mod_primary.R   # 原因族结构
│     ├─ mod_network.R   # 网络与审计簇
│     └─ mod_event.R     # 2023 与资助
└─ data/                 # 构建生成的部署数据
```

交互约定：筛选使用 `reactive` 即时更新图表；下载使用 `eventReactive`，点击按钮时才
生成当前筛选快照；数据目录切换使用 `observeEvent` 执行副作用。

本地启动：

```powershell
shiny::runApp("app")
```

独立部署前运行：

```powershell
powershell -ExecutionPolicy Bypass -File scripts/build_deliverables.ps1
```

详细交互与验收标准见 [Shiny 规格](../docs/07_交付规格/03_Shiny规格.md)。