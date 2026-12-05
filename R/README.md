# R 分析管道

脚本从项目根目录运行，按编号执行。当前覆盖 P0 管道、P1 机构与对照、论文层模型、
网络分析、2023 事件、资助审计、P0 收口与 P5 交付构建。

```text
00_setup.R             环境、路径与依赖
01_ingest_rwdb.R       原始数据读取与记录级审计
02_build_doi_panel.R   DOI 级论文表
03_map_reasons.R       原因族多标签映射
04_screen_china.R      中国大陆候选池
05_fetch_openalex.R    OpenAlex 抓取与缓存
06_build_authorships.R 作者、机构、国家长表
06a-06f                P1 机构抓取、层级、地区和论文富化
07a-07h                P1 对照分层、候选池、匹配、对照解析与机构抓取
08_match_balance_audit.R 对照缺口、匹配平衡和团队规模审计
08a_freeze_analysis_samples.R 分析样本冻结与选择审计
09_build_networks.R    作者网络与重复合作基线
12_network_analysis.R  团队构成置换零模型
12a_leiden_communities.R Leiden 社群多分辨率敏感性
12b_select_audit_clusters.R 固定 25 个审计簇
12c_degree_preserving_null.R 作者度保持零模型
13_event_2023.R        2023 本地事件拆解
13a_crossref_denominators.R 高频期刊 Crossref 年度分母
13a_build_paper_descriptives.R 论文层案例对照面板
13b_paper_models.R     论文层调整模型
13c_paper_model_robustness.R 论文层稳健性
14a_network_conditioned_profiles.R 网络原因族比较与审计簇画像
15a_event_2023_external_evidence.R 2023 外部治理证据
16a_funding_sample_and_coverage.R 资助样本冻结与 OpenAlex 覆盖
16b_fetch_openalex_funders.R 资助机构名称解析
16c_crossref_funding_supplement.R Crossref 资助与项目编号补充
16d_source_symmetric_funding_comparison.R 同源资助比较
16e_funding_official_project_verification.R 官方项目核验
16f_funding_visualizations.R 资助覆盖与核验图
17a_visualization_style_tests.R 历史证据生成器：风格测试图（无启动器）
17b_palette_review_tests.R 历史证据生成器：色板审查图（无启动器）
18_paper_optimization.R 论文层优化敏感性
19_network_optimization.R 网络主信号与审计簇批次分解
20_funding_scope_audit.R 资助覆盖区间与 H5 范围收窄
21_firth_sensitivity.R 不稳定层 exact/Firth 复核
22_network_family_stratified_null.R 网络族内分层零模型
23_funder_identity_reconciliation.R 资助机构身份统一
24_match_entry_overlap_weights.R 匹配进入倾向诊断
25_freeze_primary_effects.R P5 主结果表冻结
26_build_app_data.R    四页 Shiny 应用数据构建
28_control_network.R   对照组合作网络与 H3 特异性判定
29_batch_typology.R    撤稿通知批次类型学与中文 SVG 图
30_specification_curve.R 主效应规范曲线（仅冻结输出）
31_funding_full_panel.R 全样本资助覆盖（批次类型）
32_reason_label_combinations.R 原因标签共现与批次剖面
33_author_position.R   作者位序与机构位势（含覆盖门禁）
34_placebo_outcomes.R  安慰剂结局：OA 与引用量
35_batch_within_publisher_support.R 出版社内批次支持矩阵
36_batch_within_publisher_models.R 出版社内批次模型
37_batch_within_publisher_figures.R 出版社内批次图组 A–D
38_batch_within_publisher_deep_models.R 批次稳健性、剂量反应与期刊分解
39_batch_within_publisher_deep_figures.R 深挖图组 E–G
40_missing_figures.R   2023 事件、网络特异性和零对照补充图
41_refactor_reason_author_placebo.R 原因标签、作者位序、安慰剂重构图
42_refactor_funding_figures.R 资助审计重构图
43_refactor_baseline_figures.R 基线 EDA 重构图
90_baseline_eda.R      基础 EDA
```

当前 `09_build_networks.R` 已生成网络边和描述性结构；
`12_network_analysis.R` 已完成 1,000 次团队构成置换零模型；
`12c_degree_preserving_null.R` 已完成作者度保持敏感性；
`12b_select_audit_clusters.R` 已固定 25 个重复合作审计簇；
`13a_crossref_denominators.R` 已完成前 20 期刊年度分母；
`13_event_2023.R` 已完成本地构成，外部治理证据见
`15a_event_2023_external_evidence.R`。

`17a_visualization_style_tests.R` 和 `17b_palette_review_tests.R` 是历史证据生成器；
对应图片与元数据已于 2026-12-05 清理，逐色指标保留在审计表中。

`18_paper_optimization.R`、`19_network_optimization.R` 和
`20_funding_scope_audit.R` 是 2026-11-22 新增的后处理敏感性入口，
不覆盖冻结主样本或主匹配规则。

## P0 运行入口

```powershell
# 从原始 CSV 重建 DOI 面板和中国大陆候选池
powershell -ExecutionPolicy Bypass -File scripts/run_p0_panel.ps1

# 只检查 OpenAlex 请求计划
powershell -ExecutionPolicy Bypass -File scripts/run_openalex_fetch.ps1 -DryRun

# 设置 OPENALEX_API_KEY 后全量抓取
powershell -ExecutionPolicy Bypass -File scripts/run_openalex_fetch.ps1

# 抓取完成后解析作品、作者和机构长表
powershell -ExecutionPolicy Bypass -File scripts/run_in_ascii_stage.ps1 `
  -RScript scripts/run_p0_openalex_parse.R -IncludeOutputs -IncludeCache
```

`run_openalex_fetch.ps1` 支持 `-Limit N`、`-DryRun` 和 `-Refresh`。
正式全量抓取默认每批 100 个 DOI。

## P1 运行入口

```powershell
powershell -ExecutionPolicy Bypass -File scripts/run_institution_tier_sources.ps1
powershell -ExecutionPolicy Bypass -File scripts/run_in_ascii_stage.ps1 `
  -RScript scripts/run_institution_tier_candidates.R -IncludeOutputs
powershell -ExecutionPolicy Bypass -File scripts/run_in_ascii_stage.ps1 `
  -RScript scripts/run_institution_tier_registry.R -IncludeOutputs
powershell -ExecutionPolicy Bypass -File scripts/run_in_ascii_stage.ps1 `
  -RScript scripts/run_institution_enrichment.R -IncludeOutputs

powershell -ExecutionPolicy Bypass -File scripts/run_in_ascii_stage.ps1 `
  -RScript scripts/run_control_plan.R -IncludeOutputs
powershell -ExecutionPolicy Bypass -File scripts/run_control_pool_fetch.ps1
powershell -ExecutionPolicy Bypass -File scripts/run_in_ascii_stage.ps1 `
  -RScript scripts/run_control_pool_parse.R -IncludeOutputs -IncludeCache
powershell -ExecutionPolicy Bypass -File scripts/run_in_ascii_stage.ps1 `
  -RScript scripts/run_control_match.R -IncludeOutputs
powershell -ExecutionPolicy Bypass -File scripts/run_in_ascii_stage.ps1 `
  -RScript scripts/run_control_fallback.R -IncludeOutputs
powershell -ExecutionPolicy Bypass -File scripts/run_selected_control_fetch.ps1
powershell -ExecutionPolicy Bypass -File scripts/run_in_ascii_stage.ps1 `
  -RScript scripts/run_selected_control_parse.R -IncludeOutputs -IncludeCache
# 完整字段解析后再次校验年份与类型
powershell -ExecutionPolicy Bypass -File scripts/run_in_ascii_stage.ps1 `
  -RScript scripts/run_control_fallback.R -IncludeOutputs
```

共享函数放在 `lib/`。脚本不得在输出中写入 API key、邮箱或未脱敏缓存路径。

输出遵循 [仓库文件与制品契约](../docs/08_决策记录/0002_仓库文件与制品契约.md)：

- `data/external/` 只读第三方来源。
- `data/reference/` 只读人工冻结映射。
- 原因分析读取 v2 注册表、领域长表、上下文长表和分析族预设。
- 原始标签若未出现在注册表中，管道立即停止，不静默归入 `unclassified`。
- 阶段结果写入 `data/outputs/{audits,baseline,final,app}/`。
- 大型中间对象写入 `data/interim/` 或 `data/processed/`，不提交 Git。
