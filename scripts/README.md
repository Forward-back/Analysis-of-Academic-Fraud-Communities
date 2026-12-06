# 运行入口

| 文件 | 用途 |
|---|---|
| `check_environment.R` | 检查 R 与核心包 |
| `run_initial_eda.R` / `.ps1` | 从命令行重跑基础 EDA |
| `run_in_ascii_stage.ps1` | 在 ASCII 临时目录运行 R 并同步输出 |
| `run_tests.R` / `.ps1` | 执行 `testthat` 项目回归测试 |
| `run_unit_tests.R` / `.ps1` | 只执行不需要原始数据的仓库契约测试 |
| `run_integration_tests.R` / `.ps1` | 执行需要本地原始数据的集成测试 |
| `run_p0_panel.R` / `.ps1` | P0 DOI 面板与中国大陆候选池 |
| `run_openalex_fetch.R` / `.ps1` | OpenAlex DOI 全量抓取 |
| `run_p0_openalex_parse.R` | 解析 OpenAlex 作品、作者和机构长表 |
| `audit_p0_openalex_titles.R` | 只读审计标题一致性与严重冲突 |
| `refresh_p0_candidate_audit.R` | 重建候选池审计输出 |
| `run_openalex_institutions.R` / `.ps1` | 抓取机构元数据 |
| `run_openalex_institution_parse.R` | 解析机构元数据 |
| `run_institution_tier_sources.R` / `.ps1` | 抓取层级名单来源 |
| `run_institution_tier_candidates.R` | 构建机构层级候选映射 |
| `run_institution_tier_registry.R` | 冻结机构层级注册表 |
| `run_institution_enrichment.R` | 论文机构字段富化 |
| `run_control_plan.R` | 构建期刊年度对照层 |
| `run_control_pool_fetch.R` / `.ps1` | 抓取对照候选池 |
| `run_control_pool_parse.R` | 解析对照候选池 |
| `run_control_match.R` | 主题递进匹配 |
| `run_control_fallback.R` | 出版社 fallback 与抓取后校验 |
| `run_selected_control_fetch.R` / `.ps1` | 抓取选中对照完整字段 |
| `run_selected_control_parse.R` | 解析选中对照 |
| `run_control_institution_fetch.R` / `.ps1` | 抓取对照新增机构元数据（受限流阻塞） |
| `run_control_network.R` | 对照组合格网络、同一零模型口径与 H3 特异性判定 |
| `run_batch_typology.R` | 撤稿通知批次类型学、中文 SVG 图与图后数据表 |
| `run_specification_curve.R` | 主效应规范曲线（只读冻结输出） |
| `run_funding_full_panel.R` | 全样本资助覆盖描述（批次类型与对照） |
| `run_reason_label_combinations.R` | 原因标签共现结构与批次剖面 |
| `run_author_position.R` | 作者位序与机构位势（含覆盖门禁） |
| `run_placebo_outcomes.R` | 安慰剂结局（OA 与引用量，需缓存） |
| `run_match_balance_audit.R` | 对照缺口、匹配平衡和团队规模审计 |
| `run_analysis_sample_freeze.R` | 冻结论文、机构和网络分析样本并审计选择差异 |
| `run_paper_descriptives.R` | 构建论文层案例对照面板与原因族结构描述 |
| `run_paper_models.R` | 主原因族调整模型、匹配稳健性和 2023 敏感性 |
| `run_paper_model_robustness.R` | 作者重叠、主机构、固定层级、团队分层和批次敏感性 |
| `run_network_baseline.R` | 作者网络与重复合作基线 |
| `run_network_null_model.R` | 团队构成置换零模型 |
| `run_leiden_communities.R` | Leiden 多分辨率与稳定性敏感性 |
| `run_audit_clusters.R` | 固定 25 个重复合作审计簇 |
| `run_network_conditioned_profiles.R` | 原因族网络标准化超额与审计簇画像 |
| `run_degree_preserving_null.R` | 作者度保持零模型敏感性 |
| `run_paper_optimization.R` | 共享作者剂量、匹配层、联合族和机构恢复敏感性 |
| `run_network_optimization.R` | 网络主信号、族条件度保持与审计簇批次分解 |
| `run_funding_scope_audit.R` | 资助覆盖区间、辅助指标与 H5 范围收窄 |
| `run_p0_closure.R` | P0 收口六项：Firth、族分层零模型、资助身份、overlap、主表冻结 |
| `run_crossref_denominators.R` / `.ps1` | 2023 高频期刊 Crossref 年度分母 |
| `run_event_2023.R` | 2023 本地事件构成拆解 |
| `build_report_modules.R` | 从冻结表生成报告交互模块 `module-data.js` |
| `run_event_2023_external_evidence.R` | 外部治理来源、声明、时间线和反事实边界 |
| `run_funding_sample_coverage.R` | 资助样本冻结、OpenAlex 覆盖和项目复用 |
| `run_fetch_openalex_funders.R` | OpenAlex 资助机构名称解析 |
| `run_crossref_funding_supplement.R` | Crossref 资助与项目编号补充 |
| `fetch_nsfc_project_records.ps1` | 官方项目结题记录抓取与缓存 |
| `audit_reason_mapping.R` | 只读检查 112 标签覆盖、领域重叠和分析族计数 |
| `build_deliverables.R` / `.ps1` | 从冻结输出构建应用数据和报告图 |

所有命令从项目根目录执行。正式管道完成后增加 `run_all.ps1`。
