# 课堂汇报演示文案（deck-copy）

> 数据口径：所有数字来自 `reports/assets/presentation/deck-data.json`，由 `scripts/build_deck_data.R` 从冻结表生成。文案中的 `{{key}}` 对应 HTML 的 `data-key`，不得手写数字。
> 叙事来源：`reports/final-report.md`（冻结版，commit 62d524c）。演示层只抽取结论、关键数字与图表，不复制全文。
> 用语约束：只写治理资源投入与流程补强；不使用“按到达通道配置”“分诊”“预警”等表述。

## meta

- title: 撤稿数据到底度量了什么？
- subtitle: 中国大陆撤稿论文的到达机制与治理线索
- presenter: 〔待填〕
- date: 〔待填〕
- course: 〔待填〕

## S01 封面

**标题**　撤稿数据到底度量了什么？

**副标题**　中国大陆撤稿论文的到达机制与治理线索

**署名**　{{meta.presenter}} · {{meta.date}} · {{meta.course}}

**备注**　这页只立一个问题：撤稿数据到底度量了什么。不是问哪个国家撤得多，而是问撤稿通过什么环节、以什么规模到达。十五分钟里给两条发现和一条规矩；完整论证在报告里。

## S02 开场：峰值不是均匀增长

**标题**　2023 年 {{event2023.total}} 篇撤稿更像批次清理，不是均匀增长

**要点**
1. 2023 年撤稿 {{event2023.total}} 篇，占主样本四成
2. {{event2023.largeBatchPapers}} 篇（{{event2023.largeBatchShare}}%）来自大规模批次
3. Hindawi {{event2023.hindawiPapers}} 篇，占 {{event2023.hindawiShare}}%

**KPI**　{{event2023.total}} · {{event2023.largeBatchShare}}% · {{event2023.hindawiShare}}%

**图表**　年度趋势小图 + 2023 月度柱 + 批次构成条（大规模 {{batch.megaShare}}%，小规模 {{batch.smallShare}}%，单篇 {{batch.singletonShare}}%）

**来源与口径**　`event_2023_monthly.csv`、`batch_typology_summary.csv`、`batch_typology_type_summary.csv`；2023 年主样本。

**页脚**　E04 · 第 2 页

**备注**　先看形状：2023 年是一根尖峰，不是逐年抬升。再看构成：八成四来自大规模批次，八成集中在 Hindawi。这里只描述构成，不把 84.2% 当因果证据；下一页开始按外部时间线、发表年份、出版社集中度来拆。

## S03 数据底座：从通知到论文

**标题**　从 {{sampleFlow.notifications}} 条通知，到 {{sampleFlow.mainSample}} 篇论文

**要点**
1. 原始通知 {{sampleFlow.notifications}} 条，撤稿主事件 {{sampleFlow.retractionEvents}} 条
2. 核心窗口 {{sampleFlow.coreRecords}} 条，唯一有效 DOI {{sampleFlow.uniqueValidDois}} 个
3. 大陆候选 {{sampleFlow.mainlandCandidates}} 个，主样本 {{sampleFlow.mainSample}} 篇

**漏斗（主画面）**　原始通知 → 撤稿主事件 → 核心窗口 → 唯一有效 DOI → 大陆候选 → 主分析样本

**展开项**　有对照 {{sampleFlow.matchedCases}} 篇 / 对照 {{sampleFlow.controls}} 篇；网络完整 {{sampleFlow.networkComplete}} 篇；同社同日批次 {{sampleFlow.batches}} 个

**来源与口径**　`coverage.csv`、`p0_ingest_summary.csv`、`p0_doi_fold_summary.csv`、`p0_openalex_sample_flow.csv`、`analysis_sample_registry.csv`。

**页脚**　E01 · 第 3 页

**备注**　这一页给分母：每个后续数字都属于哪一层。主样本 24,974 篇不是从天上掉下来的，中间每一步都有损失与记账。三个辅助样本——对照、机构完整、网络完整——各有自己的缺失机制，不能互相替代。

## S04 四层证据

**标题**　四层证据，不靠单一模型

**四张卡**
1. 原因标签：112 个原始标签归并为原因族，允许同文多标签
2. 非撤稿对照网络：同规模、同年份、同族的对照基线
3. 同社同日批次：出版社×通知年内部的条件比较
4. 2023 治理事件：外部时间线与本地通知对齐

**备注**　方法清单放这里：论文层条件 logistic、网络置换零模型、出版社×年固定效应、{{paperLayer.specifications}} 个规范曲线规格点。四层证据各有分母，不能相加；它们回答的是不同问题，不是同一个结论的四次重复。

## S05 发现一：出版社批次治理

**标题**　2023 峰值主要是出版社批次治理事件

**要点**
1. 外部治理动作先于或同期于本地峰值
2. 原论文 {{event2023.original2021To2022Share}}% 发表于 2021—2022 年
3. Hindawi 占 {{event2023.hindawiShare}}%；84.2% 只作批次构成描述

**KPI**　{{event2023.total}} · {{event2023.largeBatchShare}}% · {{event2023.hindawiShare}}% · {{event2023.original2021To2022Share}}%

**图表**　2023 月度与治理时间线 + 批次构成条（大规模 {{batch.megaShare}}%，小规模 {{batch.smallShare}}%，单篇 {{batch.singletonShare}}%）

**来源与口径**　`event_2023_summary.csv`、`event_2023_publisher.csv`、`event_2023_monthly.csv`、`batch_typology_type_summary.csv`；2023 年主样本。

**页脚**　E04/E05 · 第 5 页

**备注**　证据顺序是刻意的：先说外部治理时间线，再说论文发表年份与出版社集中度，最后才说批次构成。84.2% 只说明峰值长什么样，不证明峰值为什么发生。三条改判条件：峰值不集中、外部时间线不吻合、控制出版社与年份后比例平稳；任一成立就改判。

## S06 外部治理时间线

**标题**　本地峰值与关刊、去索引、追加撤回对齐

**要点**
1. {{externalEvidence.claims}} 条外部事实，{{externalEvidence.sources}} 个来源
2. 一级来源 {{externalEvidence.primarySources}} 个
3. 三月去索引、四月追加撤回、五月关刊；六月起本地升至千篇量级

**事件 lane**　Clarivate 去索引 → Wiley 追加撤回 → Hindawi 关刊 → 本地同日大批次 → Wiley 停用品牌

**来源与口径**　`event_2023_external_evidence.csv`；时间线只作描述证据。

**页脚**　E06 · 第 6 页

**备注**　外部证据来自出版社与索引机构，本身带治理视角；它支持“时间与规模吻合”，不支持“某一次关刊导致某一个月峰值”。公开日期可能晚于内部决定，数据库追录也可能同时发生。这一页的作用是排除“国家不端率突然上升”的解释，不是建立因果。

## S07 发现二：网络不特异

**标题**　网络重复合作不是撤稿特异信号

**左面板（原始倍数）**　撤稿 {{network.multiYearMultiplierCase}} 倍 vs 对照 {{network.multiYearMultiplierControl}} 倍；年份锚不同，不可直接比较

**右面板（归一化主比较）**　每千作者对超额 {{network.excessPer1000Case}} vs {{network.excessPer1000Control}}；点估计接近，未做差值检验

**KPI**　网络完整 {{sampleFlow.networkComplete}} 篇（{{sampleFlow.networkCompleteShare}}%）

**来源与口径**　`control_network_comparison.csv`；H3 判定为“未获支持”，不是“证伪”。

**页脚**　E07 · 第 7 页

**备注**　8.13 和 170.73 放在一起很刺激，但两个网络的年份锚不同，不能直接比。主比较是右面板：归一后 15.71 对 16.25，方向甚至略偏对照网络更高。结论是 H3 未获支持；幻灯片上写“H3 不成立”，含义是未获支持，不是已证伪。这个负结果阻止了把网络指标写进风险评分。

## S08 规矩：批次是事后变量

**标题**　批次是事后变量，不能事前判断

**三张反证卡**
1. 主模型：出版流程 {{withinPublisher.publicationEstimate}}（CI {{withinPublisher.publicationLow}} 到 {{withinPublisher.publicationHigh}}）；{{withinPublisher.papers}} 篇 / {{withinPublisher.batches}} 批 / {{withinPublisher.strata}} 层
2. 三日窗口：图像 {{withinPublisher.window3ImageEstimate}}（CI {{withinPublisher.window3ImageLow}} 到 {{withinPublisher.window3ImageHigh}}），不显著；{{withinPublisher.window3Papers}} 篇 / {{withinPublisher.window3Batches}} 批 / {{withinPublisher.window3Publishers}} 家 / {{withinPublisher.window3Strata}} 层
3. 期刊固定效应：{{withinPublisher.journalFePublication}} / {{withinPublisher.journalFeImage}} / {{withinPublisher.journalFePlagiarism}}；{{withinPublisher.journalFePapers}} 篇 / {{withinPublisher.journalFeBatches}} 批 / {{withinPublisher.journalFeMegaBatches}} 个大规模批次 / {{withinPublisher.journalFePublishers}} 家 / {{withinPublisher.journalFeStrata}} 层

**阈值条**　大规模批次占比 {{batch.thresholdShareLow}}%–{{batch.thresholdShareHigh}}%，主口径 {{batch.megaShare}}%

**来源与口径**　`batch_within_publisher_models.csv`、`batch_within_publisher_batch_definitions.csv`、`batch_typology_sensitivity.csv`。

**页脚**　E08/E09 · 第 8 页

**备注**　三张卡各说一件事：主模型有关联，三日窗口翻正且不显著，期刊固定效应后量级缩小。控制出版社与年份后仍保留方向，但批次是事后变量：通知发出后才能定义，投稿前拿不到。原因标签是出版社通知标注，不是独立裁定；也没有判别力、校准或样本外验证。所以这些关联只能用于回看，不能用于事前判断、风险评分或个案分流。补充口径：期刊固定效应模型另有 {{withinPublisher.journalFeJournals}} 种期刊，{{withinPublisher.journalFePublishers}} 家出版社。

## S09 管理 I：换度量

**标题**　停用排名，换成流程指标

**顶部横幅**　停用对外撤稿总数与撤稿率排名

**现在能算（{{management.computableIndicators}} 项）**　批次化撤稿占比 {{batch.megaShare}}%（范围 {{batch.thresholdShareLow}}–{{batch.thresholdShareHigh}}%）；时滞中位 大 {{batch.lagMega}} / 小 {{batch.lagSmall}} / 单 {{batch.lagSingleton}} 天；原因族构成；零对照比例

**需新建字段（{{management.newFieldIndicators}} 项）**　主动发现占比；特刊/高发文期刊事后抽检覆盖率；撤稿通知结构化完整率

**来源与口径**　冻结表；新建字段单列。

**页脚**　E10 · 第 9 页

**备注**　第一步是换尺子：撤稿总数和撤稿率排名混入了出版社流程速度、通知习惯和样本口径，不能直接比较。现在能算的四项都是流程指标，今天就能复算。需要新建字段的三项，缺的是发起方、特刊分母和通知级三轴完整性；不补齐，只能做描述。

## S10 管理 II：三笔投入

**标题**　三笔投入，先试点再评估

**三张投入卡**
1. 主动组合审计｜可试点：验收看审计产出率与时滞；“主动发现占比”列为二期指标
2. 行业公共检测工具｜待评估：先小范围试用，不做收益外溢断言
3. 特刊与客座编辑治理｜分层：本地集中度事实、外部机制假设、政策试点选项

**来源与口径**　冻结表 + 外部资料。

**页脚**　E11 · 第 10 页

**备注**　三笔投入的成熟度不同：组合审计可以试点，检测工具待评估，特刊治理先分三层写清楚。三层不能混成一句“加强治理”：事实是哪些出版社、期刊、年份集中；假设是特刊组织、快速评审、论文工厂；选项是抽检比例、客座编辑资格审查、特刊退出机制。

## S11 管理 III：不做风险评分

**标题**　三类风险评分，没有证据支持

**三张红卡**
1. 个人/团队结构评分｜H1 不支持、H2 弱；完整率 {{paperLayer.completeness}}%
2. 合作网络自动筛查｜H3 未获支持；归一后 {{network.excessPer1000Case}} vs {{network.excessPer1000Control}}
3. 资助记录风险指标｜覆盖差 {{funding.coverageDifference}}（CI {{funding.coverageDiffLow}} 到 {{funding.coverageDiffHigh}}）

**保留**　{{network.clusters}} 个审计簇只作人工核查线索，不作名单；剔除头部出版社与 2023 年后仅少数仍富集。

**来源与口径**　`primary_effects_frozen.csv`、`control_network_comparison.csv`、`funding_coverage_difference_intervals.csv`。

**页脚**　E12 · 第 11 页

**备注**　三类评分都不做：论文属性方向与预期相反且样本受限；网络归一后不特异；资助覆盖差区间跨零。保留 25 个审计簇作人工核查线索，与“不做网络自动筛查”是两件事，不能混写成一条。

## S12 边界与改判

**标题**　四个主要限制，三条改判条件

**四宫格**
1. 观察性关联：不能识别因果
2. 批次与出版社共线：期刊构成解释一半以上
3. 网络完整率 {{sampleFlow.networkCompleteShare}}%
4. 机构地理完整案例 {{paperLayer.completeness}}%

**改判条件**　峰值不集中；外部时间线不吻合；控制出版社与年份后比例平稳

**来源与口径**　研究限制文档；三条并列，任一成立即改判。

**页脚**　E13 · 第 12 页

**备注**　边界不是免责声明，而是使用条件。四条限制决定结论能走多远；三条改判条件决定什么时候需要改口。批次与出版社高度共线，能把两者分开的只有期刊重叠子集，而它样本有限。

## S13 结论

**标题**　两条发现，一条规矩，三个动作

**三栏**
1. 发现一：2023 峰值是出版社批次治理事件，不是不端率读数
2. 发现二：跨年重复合作不是撤稿特异信号，H3 未获支持
3. 规矩：批次只用于事后回看，治理资源投向流程环节

**三个动作**　换度量；试点投入；不做风险评分

**页脚**　E14 · 第 13 页

**备注**　停在这里十秒。两条发现、一条规矩、三个动作。不指向个人或机构的责任判定，而指向治理资源的投入方向：哪一类失效、以什么规模、在哪个环节到达。

## S14 备份：证据登记

**标题**　备份：E01–E16 证据登记

**表格**　编号、主张、数据表、哈希；完整表见 `module-data.js` 证据表。

**备注**　Q&A 用。E01 主分析样本与零对照；E02 2023 月度通知；E03 同日批次；E04 外部治理证据；E05 批次类型汇总；E06 原因族构成；E07 支持层；E08 社内主模型；E09 出版社级模型；E10 期刊构成分解；E11 撤稿与对照网络；E12 审计簇；E13 论文层冻结主表；E14 规范曲线；E15 零对照机制；E16 同源资助覆盖。

## S15 备份：规范曲线与负结果

**标题**　备份：{{paperLayer.specifications}} 个规格点与负结果

**KPI**　{{paperLayer.specifications}} 个规格点 · {{paperLayer.effects}} 个主效应 · 完整率 {{paperLayer.completeness}}%

**图表**　`forest_main.svg` / `robustness_grid.svg`

**备注**　Q&A 用。219 个规格点是一条规范曲线，不是 219 个独立研究。12 个主效应统一标记为探索性，因为机构地理完整率低于冻结门槛。负结果包括 H1 方向相反、H2 弱、H3 未获支持。

## S16 备份：复现与 AI 使用

**标题**　备份：复现命令与 AI 使用

**命令块**　检查环境 → 全测 → 构建交付物

**管道**　冻结表 → deck-data → 演示层；冻结表 → 报告模块 → 完整报告

**备注**　Q&A 用。环境由 renv 锁定；因路径含中文，正式入口是 ASCII 暂存脚本。AI 参与脚本改写、字段核对与图表检查；研究问题、编码冻结、口径决策、数字核对与结论强度由人负责。所有数字可在冻结表找到源行。

## 高频 Q&A

1. **为什么峰值不能当不端率？** 分母不存在且不可信；通知到达受出版社流程支配；2023 峰值由批次构成，外部治理时间线与本地通知吻合。
2. **为什么机构结果降级？** 机构与地理完整匹配 {{paperLayer.completeness}}%，低于预设的七成门槛，论文层结果统一为探索性。
3. **批次会不会是巧合？** 同日阈值 5、10、20 与三日窗口四组敏感性方向稳定；出版社内比较控制出版社×年后方向仍保留。
4. **为什么 H3 说“未获支持”而不是“证伪”？** 两个网络年份锚不同；归一后 {{network.excessPer1000Case}} 对 {{network.excessPer1000Control}}，点估计接近，且未做差值检验。
5. **为什么不能做风险评分？** 批次是事后变量，原因标签是出版社通知标注，没有判别力、校准与样本外验证。
6. **{{network.clusters}} 个审计簇怎么用？** 只作人工核查线索，不作名单；剔除头部出版社与 2023 年后仅少数仍富集。
7. **资助记录能不能当风险指标？** 审计簇与匹配对照覆盖差 {{funding.coverageDifference}}，置信区间 {{funding.coverageDiffLow}} 到 {{funding.coverageDiffHigh}}，跨零，只作案例附录。
8. **数据能复现吗？** 冻结表 + 一致性测试 + renv；报告与演示数字都由测试锁定。
