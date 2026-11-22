# 优化建议 V1 审阅与修复记录

> 审阅日期：2026-11-22
> 对应建议：`docs/Optimize/20261122_1458_优化建议_V1.md`
> 原则：不覆盖冻结主口径；新增结果先作为敏感性或补充证据

## 总体判断

八条建议中，六条完整采纳，两条部分采纳。建议书对论文层模型选择、网络主信号、
零对照机制和资助范围收窄的判断成立。两处需要修正：

1. 共享作者影响应按“与任一中国大陆撤稿论文共享作者”的冻结定义计算。
   该口径确实现 13,260 个受影响匹配组、17,978 篇共享作者对照。
   若只计算“对照与自己的匹配案例共享作者”，则仅 189 个匹配组受影响。
2. 最终论文面板中的 44,287 篇对照没有跨匹配组复用。配对后的控制作品仍可能
   缺失作者记录，但它们不构成 T1-2 所说的多组复用，因此额外聚类标准误不是
   当前样本的必要修正。条件 logistic 的匹配组分层已保留。

## 逐条处理

### T0-1 作者重叠机制化

状态：采纳。

- 按与任一中国大陆撤稿论文共享作者的关系，计算匹配组共享作者剂量
  `0 / 1 / 2+`。
- 输出对照组机构层级、地理、团队规模和年份的剂量分层分布。
- 三个原因族的全部二元结果和团队人数均按剂量重估。
- 输出组删除诊断：单个高影响组、前五个高影响组和前 1% 高影响组。
- 二元结果附近似 E-value。

关键发现：

- 共享作者剂量越高，对照组团队越大，跨层级率也越高。
- 对照组平均团队人数从剂量 0 的 `4.21` 升至剂量 `2+` 的 `7.01`。
- 对照组跨层级率从 `25.61%` 升至 `41.26%`。
- 原因族团队人数效应在 `2+` 剂量层更强，说明共享作者不是简单的少量尾部污染。

输出：

- `shared_author_dose_flow.csv`
- `shared_author_control_balance.csv`
- `shared_author_dose_effects.csv`
- `shared_author_dose_model_fit.csv`
- `shared_author_leave_one_out.csv`

边界：

- 组删除使用固定效应 logistic 的线性化诊断，并在头部高影响组上做实际重拟合。
  它不是对混合模型 13,260 次完整重拟合。
- 近似 E-value 使用 OR 平方根近似风险比，只用于共同结局下的量级参考。

### T0-2 匹配层选择敏感性

状态：部分采纳。

采纳：

- 零对照明确拆为“无匹配层”和“有匹配层但未获对照”。
- 按控制层汇总期望对照数、实际对照数和对照短缺。
- 输出最薄匹配层清单，作为数据工程待办。
- 按实际匹配层和混合层重估三个原因族的条件 logistic。
- 写出 estimand 边界：论文层比较只适用于最终获得对照的案例。

不采纳：

- 没有把覆盖权重结果写成倾向加权或 overlap weights。条件 logistic 中同一匹配组
  使用相同权重时，只缩放整层似然，不改变组内条件系数；该表仅保留为口径诊断。
- 没有把 Manski 上下界写成主结果。当前缺失对象是对照的结构结局，简单 `[0,1]`
  边界几乎不含信息，不能改善裁决。

关键发现：

- 无匹配层 314 篇，层内零对照 2,462 篇，合计 2,776 篇。
- 出版流程族零对照率 `13.10%`，图像完整性族 `0.69%`。
- 零对照中 2023 年 1,594 篇，占 `57.42%`。
- 最薄层集中在无期刊来源、候选池很小或年度类型层过窄的匹配层。

输出：

- `zero_control_mechanism_by_family.csv`
- `zero_control_match_layer_audit.csv`
- `match_layer_sensitivity_effects.csv`
- `match_selection_weighted_effects.csv`

### T0-3 Hindawi/2023 全剔除与剂量设计

状态：采纳。

- 剔除全部 Hindawi 2023 匹配组，重估三个原因族的二元结果和团队人数。
- 用匹配层 Hindawi 份额估计 `撤稿 × Hindawi 份额` 交互。
- 按原论文发表年份分为 `<=2020`、`2021–2022`、`>=2023` 三片。
- 对国际合作按伙伴国家计算贡献份额、HHI、首位国家和前五国家份额。

关键发现：

- 全剔除后，出版流程国际合作条件 OR 为 `1.841`
  （95% CI `1.581–2.143`），高于主口径的 `1.711`。
- 图像完整性和剽窃/署名国际合作方向保持不变。
- Hindawi 份额交互仅在出版流程族保持有限尺度；图像和剽窃/署名多组交互出现
  分离，不能解释。
- 出版流程案例的国际合作更多元（HHI `0.062`）；图像完整性案例更集中
  （HHI `0.265`，美国首位贡献约 `50.1%`）。

输出：

- `hindawi_2023_exclusion_effects.csv`
- `hindawi_2023_exclusion_model_fit.csv`
- `hindawi_2023_interactions.csv`
- `original_year_slice_effects.csv`
- `international_partner_country_detail.csv`
- `international_partner_country_summary.csv`

### T0-4 推断模型裁决规则

状态：采纳。

- 新 ADR 0011 规定匹配二值结果以条件 logistic 为主模型。
- 混合模型降为辅助模型，禁止平均或合并两个 OR。
- 输出 `paper_model_consistency.csv`，覆盖 12 个主效应。
- 发现 1 个方向冲突：出版流程正距离在主模型中接近 1，
  混合模型低于 1。
- 剽窃/署名国内跨省在主模型中区间跨 1，混合模型显著，按 ADR 降级为不一致。

输出：

- `docs/decisions/0011-inference-hierarchy-and-sensitivity-status.md`
- `paper_model_consistency.csv`
- `primary_effects_optimized.csv`

### T1-1 网络层主信号重定位

状态：采纳。

- 跨年持续重复合作升为网络层主信号。
- 原论文团队构成零模型已提供该统计量；新增边级 bootstrap 区间。
- 三个主原因族新增族条件度保持零模型。
- 25 个审计簇新增头部出版社、2023 和两者同时剔除后的富集分解。

关键发现：

- 跨年重复边 2,123，零模型均值 261.09，约 `8.13` 倍。
- 边级 bootstrap 95% 区间 `2,034–2,218`。
- 三族族条件度保持零模型均超过零模型；出版流程观察/零模型最高。
- 25 个簇在全部论文口径下 8 个富集；同时剔除头部出版社和 2023 后仍为 5 个。
  因此多数审计簇的重复合作富集不能脱离出版社或 2023 构成解释。

输出：

- `network_primary_signal.csv`
- `network_edge_bootstrap_summary.csv`
- `network_edge_bootstrap_iterations.csv`
- `network_family_degree_null_summary.csv`
- `network_family_degree_null_iterations.csv`
- `audit_cluster_batch_decomposition.csv`
- `audit_cluster_scenario_summary.csv`

### T1-2 三族联合模型

状态：部分采纳。

采纳：

- 三个原因族指示放入同一条件 logistic 模型，与单暴露模型并列。
- 报告族指示 VIF。
- 用“只属于一个主原因族”的案例作替代敏感性。

不采纳：

- 不追加控制作品聚类标准误。`joint_family_control_reuse_audit.csv` 显示
  44,287 篇最终对照没有跨匹配组复用。

关键发现：

- 最大 VIF 为 `2.51`，联合模型可估计。
- 互相调整后，图像完整性国际合作 OR 从主口径 `1.237` 变为 `0.710`，
  提示原高关联部分来自与其他原因族共现。
- 剽窃/署名跨层级 OR 为 `0.992`，区间跨 1；单暴露主模型 `0.822`
  不能继续写成稳定的族特异差异。
- 出版流程和剽窃/署名国际合作仍高于 1。

未采纳替代：

- “主原因首标签”没有实施。冻结原因映射是多标签集合，没有可靠的有序首标签字段；
  强行取第一个映射会引入未冻结的分类规则。当前改用单主族案例子集作透明替代。

输出：

- `joint_family_effects.csv`
- `joint_family_model_fit.csv`
- `joint_family_collinearity.csv`
- `joint_family_control_reuse_audit.csv`

### T1-3 机构缺口离线恢复

状态：采纳。

- 用 authorships 国家字段确定国际合作，不要求机构 ID 完整。
- 用机构元数据、作者国家字段和冻结层级注册表恢复跨层级判定。
- 恢复结果与原始完整案例并列，不合并、不插补机构身份。
- 输出恢复前后样本流。

关键发现：

- 国际合作在原始完整案例之外恢复 4,687 行。
- 确定性层级可判定 65,581 行；可恢复跨层级完整匹配组 21,325 个，
  原始机构完整组为 12,373 个。
- 恢复后跨层级三族条件 OR 为 `0.731`、`0.734`、`0.839`，
  方向与完整案例一致且精度更高。
- 国际合作恢复后结果明显不同于完整案例，说明完整案例选择对国际合作估计影响很大。
  该差异必须保留为样本选择风险，不能只选更显著的结果。

输出：

- `institution_country_recovery_flow.csv`
- `institution_country_recovery_effects.csv`
- `institution_tier_recovery_flow.csv`
- `institution_tier_recovery_effects.csv`

### T2-1 资助审计收窄

状态：采纳。

- 审计簇与匹配对照的资助覆盖差改为比例差区间。
- H5 主结论收窄为项目编号在簇内复用。
- 项目金额继续只放项目附录。
- 补充计算资助机构多样性和重复资助机构比例，但只作补充指标。

关键发现：

- 审计簇样本减匹配对照的覆盖差为 `-3.22` 个百分点，
  95% 区间 `-10.48` 到 `3.82` 个百分点；方向不确定。
- 审计簇样本减未入选候选组的差为 `30.72` 个百分点，
  95% 区间 `18.62` 到 `41.45` 个百分点。
- 250 篇审计样本中 163 篇有资助机构记录，207 个唯一资助标签；
  每篇有记录论文平均 3.35 个资助标签。
- 已核验 10/25 个项目；项目号跨审计簇复用仍为 0。

输出：

- `funding_coverage_difference_intervals.csv`
- `funding_diversity_supplement.csv`
- `funding_h5_scope_final.csv`

## 复跑与验证

新增入口：

- `R/18_paper_optimization.R`
- `R/19_network_optimization.R`
- `R/20_funding_scope_audit.R`
- `R/lib/optimization_analysis.R`

正式复跑需使用 ASCII 暂存入口：

```powershell
powershell -ExecutionPolicy Bypass -File scripts/run_in_ascii_stage.ps1 `
  -RScript R/18_paper_optimization.R -IncludeOutputs
```

完整项目测试结果：`1,259` 项通过，`0` 失败。

实现提交：`045dc597ae5bed15d32485a7f7032761d4be307f`。

## 仍需保留的限制

- 联合原因族模型仍依赖冻结多标签映射，不是互斥原因分类。
- 共享作者剂量是观察性敏感性，不表示同团队自我对照只产生单一方向偏差。
- 2023 与出版社仍高度纠缠；剔除结果不能区分所有治理事件通道。
- 国际合作恢复仍受作者国家字段缺失影响。
- 资助覆盖只表示元数据记录，不表示真实资助发生或未发生。
