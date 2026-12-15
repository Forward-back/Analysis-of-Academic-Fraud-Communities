/* Data and copy for the final report. All values are frozen in data/outputs.
   Run tests/testthat/test-report-consistency.R after editing. */
window.REPORT_DATA = (function () {
  const monthly2023 = [
    { m: "1月", p: 282 }, { m: "2月", p: 146 }, { m: "3月", p: 172 },
    { m: "4月", p: 120 }, { m: "5月", p: 286 }, { m: "6月", p: 1191 },
    { m: "7月", p: 1608 }, { m: "8月", p: 1697 }, { m: "9月", p: 964 },
    { m: "10月", p: 1085 }, { m: "11月", p: 835 }, { m: "12月", p: 1642 }
  ];
  const yearTotals = [
    { y: 2012, p: 243 }, { y: 2013, p: 352 }, { y: 2014, p: 141 },
    { y: 2015, p: 342 }, { y: 2016, p: 334 }, { y: 2017, p: 369 },
    { y: 2018, p: 348 }, { y: 2019, p: 485 }, { y: 2020, p: 979 },
    { y: 2021, p: 2195 }, { y: 2022, p: 2938 }, { y: 2023, p: 10028 },
    { y: 2024, p: 3691 }, { y: 2025, p: 2529 }
  ];
  const sameDayTop = [
    { d: "06-21", n: 465 }, { d: "06-28", n: 464 }, { d: "08-16", n: 458 },
    { d: "07-19", n: 457 }, { d: "07-26", n: 453 }, { d: "07-12", n: 442 },
    { d: "09-27", n: 440 }, { d: "08-09", n: 436 }, { d: "08-02", n: 434 },
    { d: "12-06", n: 410 }
  ];
  const externalEvents = [
    { d: "03-20", label: "Clarivate 去索引", detail: "超过 50 个被标记期刊未通过质量标准；其中 19 个为 Hindawi 期刊。" },
    { d: "04-04", label: "Wiley 追加撤回", detail: "Wiley 说明此前已发出首批 511 篇撤稿，并计划追加约 1,200 篇。" },
    { d: "05-02", label: "Hindawi 关刊", detail: "Hindawi 关闭四个被论文工厂严重侵入的期刊。" },
    { d: "12-06", label: "Wiley 停用品牌", detail: "Wiley 计划停用 Hindawi 品牌并整合开放获取期刊。" },
    { d: "12-12", label: "全球撤稿破万", detail: "2023 年全球研究论文撤稿数量首次超过 10,000 篇。" },
    { d: "12-19", label: "Hindawi 逾 8,000", detail: "截至 2023 年末，Hindawi 已撤回超过 8,000 篇文章。" }
  ];
  const batchTypes = [
    { key: "mega", label: "大规模批次", batches: 206, papers: 14742, share: 0.590 },
    { key: "small", label: "小规模批次", batches: 1688, papers: 5332, share: 0.214 },
    { key: "singleton", label: "单篇通知", batches: 4900, papers: 4900, share: 0.196 }
  ];
  const within = [
    { key: "publication", label: "出版流程", est: 56.3, lo: 49.8, hi: 62.9, color: "#DCA7EB" },
    { key: "image", label: "图像完整性", est: -22.0, lo: -26.5, hi: -17.6, color: "#A7C0DF" },
    { key: "plagiarism", label: "剽窃/署名", est: -20.6, lo: -28.8, hi: -12.5, color: "#DCA7EB" }
  ];
  const supportStages = [
    { label: "全部层", n: 755, note: "出版社×撤稿通知年层", detail: "全部出版社×撤稿通知年层，共 755 层；出版社未知的层在进入门槛前排除。" },
    { label: "两类齐全", n: 59, note: "缺一类排除 696（92.2%）", detail: "同时含大规模批次与单篇通知的层剩 59；缺一类的 696 层（92.2%）被排除。" },
    { label: "论文达标", n: 25, note: "论文未过排除 34", detail: "大规模与单篇各至少 20 篇后剩 25 层；论文数不足排除 34 层。" },
    { label: "主样本", n: 10, note: "批次未过排除 15", detail: "再要求两类各至少 5 个批次后剩 10 层，覆盖 6 家出版社、2,280 篇论文、611 个批次。" },
    { label: "敏感性", n: 16, note: "放宽门槛后的补充层", detail: "放宽为两类各至少 10 篇、各至少 3 个批次后得到 16 层；只作敏感性，不替换主样本。" }
  ];
  const batchSize = [
    { bin: "1 篇", batches: 4900, papers: 4900, batch: 0.7212, paper: 0.1962 },
    { bin: "2–4 篇", batches: 1397, papers: 3467, batch: 0.2056, paper: 0.1388 },
    { bin: "5–9 篇", batches: 291, papers: 1865, batch: 0.0428, paper: 0.0747 },
    { bin: "10–19 篇", batches: 113, papers: 1510, batch: 0.0166, paper: 0.0605 },
    { bin: "20–49 篇", batches: 45, papers: 1287, batch: 0.0066, paper: 0.0515 },
    { bin: "50–99 篇", batches: 9, papers: 603, batch: 0.0013, paper: 0.0241 },
    { bin: "100–199 篇", batches: 12, papers: 1540, batch: 0.0018, paper: 0.0617 },
    { bin: "200 篇及以上", batches: 27, papers: 9802, batch: 0.0040, paper: 0.3925 }
  ];
  const network = { raw: [8.13, 170.73], per1000: [15.71, 16.25] };
  return {
    monthly2023, yearTotals, sameDayTop, externalEvents, batchTypes, batchSize, network, within, supportStages
  };
})();


window.QUOTES = {
  cover: [
    "知网是什么？",
    "我说我不知道1+1=2，也有人信吧",
    "直播内容被恶意剪辑，是有人断章取义",
    "我将不良心态带入了论文写作，深表歉意",
    "如果骂我能帮助大家缓解论文季压力，被骂也是一件有意义的事，希望大家文明宣泄",
    "电脑硬盘太小，原始数据删除了",
    "实验样品损坏或丢失了",
    "设备在德国，运输途中被毁",
    "地震把硬盘震坏了，药水泼了纸质记录，无法辨认只能销毁",
    "不存在主观造假，只是实验设计缺陷和研究不严谨",
    "科学是有条件的可重复",
    "可能是细胞污染导致的",
    "确实存在一个秘密诀窍，但不能公开，因为是未来论文的主题",
    "撤稿的话，事情就变成了我在国际上发表了结论完全错误的文章。但我的结论是正确的，只是发表本身是个错误",
    "他们把她放到屋顶上，然后把梯子撤了",
    "图片误用",
    "是我学生干的，我不知情，我平时对学生要求很严格",
    "实验是合作平台做的，不是我做的",
    "非主观故意，不存在学术不端的主观故意",
    "排版出错、标签混淆、图片拼接失误"
  ],
  coda: [
    "如此小概率事件，在论文中大概率发生",
    "不要拿造假不当技术",
    "这不仅是学术界的耻辱，更是造假界的耻辱",
    "连随机数生成器都不会用的人，也配学术造假？",
    "他但凡是没那么假，我们都看不出来",
    "这没有任何技术门槛，任何人只要会用电脑，都能做到",
    "杰青造假的素材我手里还有，而且不止一个",
    "请各位杰青自查，拒不整改，再行举报",
    "现在的情况是，你不管就由别人来管，你自己管了，这叫治学严谨，别人来管，性质就变了",
    "已经有很多杰青，因为论文的数据问题，永远告别院士称号",
    "作为杰青，现在明确知道重复实验的方法可以为实验结果负责，但是你不做，那不罚你罚谁？",
    "课题组带头人是要为实验结果负责任的",
    "身份越特殊，越要说清楚",
    "骂杰青是为了爽，毕竟水货从不为难水货",
    "评论区不少声音在指责我，看得我心里哇凉哇凉的",
    "我一时难以理解，只能理解为，这是他对后续打假工作提出了更高标准",
    "俺不是孬种",
    "如果后面彻底没了，请记得俺不是孬种。不管之前多恨，我消失的时候一笔勾销吧",
    "其实我内心深处是热爱科研的，只不过我爱的科研是真正意义上的科研",
    "希望我的墓志铭上，能写一句好话"
  ]
};

window.FIGURES = {
  baseline: {
    title: "基线：通知记录年度构成",
    denominator: "Retraction Watch/Crossref 通知记录，2010–2026；观察日期 2026-11-04。",
    source: "data/outputs/baseline/figures/01_年度记录与类型.svg",
    missing: "基线图为数据库层背景，不等同于中国大陆主分析样本。",
    caveat: "Retraction Watch 的年度记录受收录、去重和通知日期解析影响。"
  },
  event: {
    title: "2023 事件：月度通知与外部治理",
    denominator: "2023 年中国大陆候选撤稿论文 10,028 篇；月度表覆盖 12 个月。",
    source: "event_2023_monthly.csv；event_2023_external_timeline.csv",
    missing: "外部事件按公开日期对齐；月度峰值不能直接解释为国家不端率变化。",
    caveat: "时间对齐不是因果识别；出版社清理、特刊治理与撤稿通知可能互为因果。"
  },
  network: {
    title: "网络特异性：撤稿 vs 非撤稿对照",
    denominator: "撤稿网络 14,827 篇；非撤稿对照 44,287 篇。",
    source: "control_network_comparison.csv；network_primary_signal.csv",
    missing: "网络分析只使用网络完整子集，不能外推全样本。",
    caveat: "跨年重复合作是普通合作网络共性；倍率高不等于撤稿特异性。"
  },
  batch_size: {
    title: "批次规模：批次数与论文量反向集中",
    denominator: "6,794 个同社同日批次、24,974 篇论文。",
    source: "batch_typology_batches.csv",
    missing: "缺撤稿通知日期的记录不进入批次分类。",
    caveat: "批次在分析样本内识别，会低估出版社全球范围的真实批次。"
  },
  batch_year: {
    title: "批次类型的年度构成",
    denominator: "2012–2025 年通知论文；2023 年 10,028 篇。",
    source: "batch_typology_year_composition.csv",
    missing: "年度构成受数据库收录和出版社清理节奏影响。",
    caveat: "2023 峰值是出版社批量治理事件，不是国家不端率的直接读数。"
  },
  batch_families: {
    title: "原因族构成：三个类型的梯度",
    denominator: "大规模 14,742；小规模 5,332；单篇 4,900 篇。",
    source: "batch_typology_family_composition.csv",
    missing: "原因族为多标签，同一论文可计入多个族。",
    caveat: "批次类型与出版社高度共线，不能把梯度直接写成批次因果效应。"
  },
  batch_lag: {
    title: "撤稿时滞：批次分布",
    denominator: "非负有效时滞的论文；长尾截断于 16 年。",
    source: "batch_typology_lag_summary.csv",
    missing: "负值与缺失时滞不进入密度和箱线。",
    caveat: "时滞是描述性结构，不是撤稿风险。"
  },
  batch_team: {
    title: "团队规模：大规模批次更小",
    denominator: "核心窗口论文；作者人数来自通知记录字段。",
    source: "batch_typology_team_distribution.csv",
    missing: "作者人数 0 表示字段为空或无法解析。",
    caveat: "团队规模可能是批次类型的伴随结构，不是基线混杂。"
  },
  support_gate: {
    title: "支持门槛：755 → 10",
    denominator: "755 个出版社×年层；主样本 2,280 篇、611 批、6 出版社、10 层。",
    source: "batch_within_publisher_year_support.csv；support_status.csv",
    missing: "出版社未知排除；未同时满足论文与批次门槛的层不进入主样本。",
    caveat: "Hindawi 2023 单篇只有 17 篇，未达门槛；支持层少限制外推。"
  },
  forest: {
    title: "主估计：三个结果类别的风险差",
    denominator: "2,280 篇 / 611 批 / 6 出版社 / 10 层。",
    source: "batch_within_publisher_models.csv；by_publisher.csv",
    missing: "仅主支持层；未调整团队人数、期刊和原发表年。",
    caveat: "观察性条件关联；不写因果效应。"
  },
  robustness: {
    title: "定义与出版社留一法",
    denominator: "主设定 2,280/611/10；替代定义与留一法样本见行标签。",
    source: "batch_definitions.csv；leave_one_publisher_out.csv",
    missing: "阈值 20 与 3 日窗口支持层少，标为低支持。",
    caveat: "3 日窗口下图像完整性翻为 +2.6，区间跨 0；是主要不稳健点。"
  },
  dose: {
    title: "剂量反应：批次规模分组",
    denominator: "3,539 篇 / 957 批 / 10 层。",
    source: "batch_within_publisher_dose_response.csv",
    missing: "单篇为参照；批次规模分组基于同社同日主口径。",
    caveat: "剽窃/署名最高档回落，趋势 CI 跨 0。"
  },
  journal: {
    title: "期刊构成分解",
    denominator: "全样本 2,280/611/282 期刊；重叠子集 1,858/298/47 期刊。",
    source: "batch_within_publisher_journal_decomposition.csv",
    missing: "只保留同时含大规模与单篇论文的期刊。",
    caveat: "衰减来自样本限制和期刊调整；差值不附独立区间。"
  },
  reason_network: {
    title: "原因标签共现网络",
    denominator: "24,974 篇中国大陆主分析论文；高频标签共现。",
    source: "reason_label_cooccurrence.csv；reason_label_clusters.csv",
    missing: "原因标签多标签；仅展示 Jaccard ≥ 0.18 的边。",
    caveat: "网络结构是描述性证据簇，不是机制分类。"
  },
  reason_profile: {
    title: "原因标签的批次剖面",
    denominator: "三类批次论文数。",
    source: "reason_label_by_batch_type.csv",
    missing: "气泡为占比；仅展示平均占比最高的 12 个标签。",
    caveat: "标签可重叠；不表示责任或质量分级。"
  },
  author: {
    title: "作者位序与国字头机构占比",
    denominator: "第一作者 14,309、通讯作者 13,465、最后作者 13,935 的可判定论文。",
    source: "author_position_by_batch_type.csv",
    missing: "按位序覆盖门禁；国字头机构为结构描述。",
    caveat: "不是质量、责任或风险判断。"
  },
  funding_coverage: {
    title: "同源资助覆盖",
    denominator: "审计簇 250、匹配对照 494、未入选候选 87。",
    source: "funding_source_symmetric_group_coverage.csv",
    missing: "无记录不等于无资助；合并来源为任一来源有记录。",
    caveat: "单一 OpenAlex/Crossref 来源，不作跨来源补全。"
  },
  funding_agreement: {
    title: "资助来源一致性",
    denominator: "审计簇 250、匹配对照 494、未入选候选 87。",
    source: "funding_source_symmetric_agreement.csv",
    missing: "两来源均无记录按无记录处理。",
    caveat: "来源缺失不作零资助处理。"
  },
  funding_status: {
    title: "官方核验状态",
    denominator: "冻结的 25 个高频复用项目编号。",
    source: "p4_funding_official_verification_status_data.csv",
    missing: "查无记录不等于项目不存在。",
    caveat: "项目编号重复不等于不端。"
  },
  funding_full: {
    title: "全样本资助记录覆盖",
    denominator: "大规模 14,742；小规模 5,332；单篇 4,900；对照 44,287。",
    source: "funding_full_panel_group_coverage.csv",
    missing: "无记录不等于无资助；仅描述覆盖。",
    caveat: "不能替代 250 篇审计样本的覆盖率。"
  },
  oa: {
    title: "开放获取状态",
    denominator: "大规模 14,742；小规模 5,332；单篇 4,900；对照 44,287。",
    source: "placebo_oa_by_group.csv",
    missing: "开放获取状态可判定率 100%。",
    caveat: "OA 与出版社商业模式高度相关，不是干净安慰剂。"
  },
  citations: {
    title: "引用量分布",
    denominator: "69,261 篇论文。",
    source: "placebo_citations_by_group.csv",
    missing: "引用量为快照；撤稿本身可能影响引用。",
    caveat: "只作方向性检查。"
  },
  zero: {
    title: "零对照与原因族",
    denominator: "24,974 篇；22,198 有匹配对照，2,776 零对照。",
    source: "zero_control_mechanism_by_family.csv",
    missing: "零对照包括无匹配层与匹配层内无可用对照。",
    caveat: "论文层结果只适用于获得对照的案例。"
  },
  spec: {
    title: "规范曲线：跨规格分布",
    denominator: "219 个分析规格；3 个分离规格剔除。",
    source: "specification_curve_specs.csv；specification_curve_summary.csv",
    missing: "规格数不等于独立检验，不用于挑选更好看的规格。",
    caveat: "只描述估计对分析选择的敏感性，不改变主模型裁决。"
  },
  spec_ranking: {
    title: "规范曲线：跨层级合作排序",
    denominator: "62 个跨层级合作规格（出版流程 21、图像完整性 20、剽窃/署名 21）；总分析规格 219 个。",
    source: "specification_curve_specs.csv；specification_curve_summary.csv",
    missing: "3 个图像完整性×出版社 fallback 规格因分离剔除；排序不等于独立检验。",
    caveat: "只描述分析选择敏感性，不改变主模型裁决。"
  }
};

window.DASH_STATES = {
  summary: {
    index: "01 / 08", chapter: "结论", role: "总览",
    title: "中国大陆撤稿论文", stage: "2012–2025 · 个人研究项目",
    question: "2023 年的峰值，是出版社治理事件，还是普遍不端率上升？",
    answer: "峰值由同社同日批次到达；网络结构不给撤稿特异信号；两条线可以并存。",
    boundary: "因果、责任排名、国家不端率，超出这组数据能回答的范围。",
    verdict: "双主线成立", tone: "support",
    denom: "24,974 篇 · 6,794 批",
    evidence: ["E01", "E02", "E11"],
    source: "P0/P1 冻结样本"
  },
  data: {
    index: "01 / 08", chapter: "结论", role: "描述层",
    title: "从通知到主样本", stage: "四组分母",
    question: "这些数字，各自回答什么问题？",
    answer: "论文层、网络层、批次层、社内层各有自己的分母，不能相加，也不能互相替代。",
    boundary: "主样本只代表 OpenAlex 确认的大陆撤稿论文，不是全球撤稿总量。",
    verdict: "分母分层", tone: "conditional",
    denom: "24,974 / 22,198 / 14,827",
    evidence: ["E01", "E15"],
    source: "analysis_sample_registry.csv"
  },
  methods: {
    index: "02 / 08", chapter: "方法", role: "方法层",
    title: "支持层筛选", stage: "出版社 × 通知年",
    question: "怎样把批次差异，与出版社、年份拆开？",
    answer: "在同一出版社、同一通知年内部比较；门槛先冻结，再估计。",
    boundary: "只有 10 个支持层进入主样本，外推范围有限。",
    verdict: "方法门槛", tone: "conditional",
    denom: "755 → 10 层 · 2,280 篇",
    evidence: ["E07", "E08"],
    source: "batch_within_publisher_year_support.csv"
  },
  event: {
    index: "03 / 08", chapter: "2023 事件", role: "描述层",
    title: "2023 年撤稿论文", stage: "出版社批次治理",
    question: "2023 的峰值，是怎样到达的？",
    answer: "8,441 篇来自大规模批次；Hindawi 占 8,036 篇；原论文多在 2021–2022 年发表。",
    boundary: "公开治理事件与本地通知同期，但同期不等于因果。",
    verdict: "描述层成立", tone: "support",
    denom: "10,028 篇 · 8,441 大规模",
    evidence: ["E02", "E03", "E04"],
    source: "event_2023_*.csv"
  },
  batch: {
    index: "04 / 08", chapter: "批次类型", role: "描述层",
    title: "批次类型学", stage: "两种到达机制",
    question: "批次类型，到底区分了什么？",
    answer: "大规模批次接近出版社清理；单篇通知更接近图像与剽窃问题。",
    boundary: "批次与出版社高度共线，梯度不能读成批次因果。",
    verdict: "机制差异", tone: "support",
    denom: "14,742 / 5,332 / 4,900 篇",
    evidence: ["E05", "E06"],
    source: "batch_typology_type_summary.csv"
  },
  within: {
    index: "05 / 08", chapter: "社内比较", role: "条件关联层",
    title: "出版社内比较", stage: "控制出版社与年份",
    question: "控制出版社与年份后，批次差异还在吗？",
    answer: "还在，三族方向一致：出版流程 +56.3、图像 −22.0、剽窃/署名 −20.6 个百分点。",
    boundary: "期刊 FE 让量级缩小；图像族对 3 日窗口不稳健。",
    verdict: "条件关联", tone: "conditional",
    denom: "2,280 篇 · 611 批 · 10 层",
    evidence: ["E07", "E08", "E09", "E10"],
    source: "batch_within_publisher_models.csv"
  },
  network: {
    index: "06 / 08", chapter: "网络证伪", role: "证伪层",
    title: "网络证伪", stage: "H3 不成立",
    question: "撤稿网络的重复合作，真的特异吗？",
    answer: "不特异：撤稿 8.13×，对照 170.73×；按规模归一，15.71 对 16.25。",
    boundary: "网络只覆盖 59.4% 主样本，偏向小团队。",
    verdict: "负结果成立", tone: "negative",
    denom: "14,827 / 44,287 篇",
    evidence: ["E11", "E12"],
    source: "control_network_comparison.csv"
  },
  paper: {
    index: "07 / 08", chapter: "论文层", role: "条件关联层",
    title: "论文层", stage: "探索性",
    question: "H1 与 H2，还剩下什么？",
    answer: "H1 方向相反；国际合作是较稳定的差异；12 个机构/地理结局都只作探索。",
    boundary: "完整率 55.7%，低于 70% 冻结门槛。",
    verdict: "弱信号", tone: "weak",
    denom: "12,373 / 22,198 · 219 规格",
    evidence: ["E13", "E14"],
    source: "primary_effects_frozen.csv"
  },
  limits: {
    index: "08 / 08", chapter: "判断", role: "规范层",
    title: "判定矩阵", stage: "成立、条件成立与不回答",
    question: "哪些话可以写，哪些不能写？",
    answer: "三条主判断、两条次判断、一条不回答；每条都写明失效条件。",
    boundary: "因果、排名与国家不端率，不在回答范围。",
    verdict: "判定矩阵", tone: "conditional",
    denom: "6 条判断 · 6 个触发器",
    evidence: ["E15", "E07", "E10"],
    source: "零对照、稳健性与判定矩阵"
  },
  close: {
    index: "08 / 08", chapter: "监测", role: "监测层",
    title: "监测与行动", stage: "六个触发器",
    question: "看到什么，就该改判？",
    answer: "看六个读数：大规模份额、支持层数、出版流程 CI、图像 3 日、网络超额、零对照。",
    boundary: "监测不生成出版社或作者排名。",
    verdict: "触发器", tone: "watch",
    denom: "4 项监测 · 2 条批次路径",
    evidence: ["E07", "E08", "E09", "E12"],
    source: "报告结论与 ADR 0012"
  },
  coda: {
    index: "尾声", chapter: "尾声", role: "收束",
    title: "打假语录", stage: "追问的边界",
    question: "如果结论只能记一句，记什么？",
    answer: "强证据是 2023 批次治理与网络负结果；社内批次差异是条件关联。",
    boundary: "语录只作尾声，不参与分析。",
    verdict: "收束", tone: "neutral",
    denom: "—",
    evidence: [],
    source: "语录归档"
  },
  extra: {
    index: "附录 A", chapter: "补充证据", role: "补充层",
    title: "补充证据", stage: "标签 / 位序 / 资助",
    question: "补充证据还能说明什么？",
    answer: "标签、作者位序、资助与安慰剂，只描述出版社生态差异。",
    boundary: "无资助记录，不等于没有资助。",
    verdict: "描述补充", tone: "weak",
    denom: "25 簇 · 250 篇",
    evidence: ["E16", "E12"],
    source: "原因标签、作者位序、资助与安慰剂"
  },
  appendix: {
    index: "附录 B", chapter: "图目录", role: "复现层",
    title: "证据登记", stage: "E01–E16",
    question: "数字怎样回到证据？",
    answer: "E01–E16 把正文判断、冻结表、脚本与哈希连在一起。",
    boundary: "哈希按文件字节计算，冻结表变化必须同步。",
    verdict: "可复核", tone: "support",
    denom: "16 组证据",
    evidence: ["E01", "E05", "E13", "E16"],
    source: "module-data.js"
  },
  credits: {
    index: "附录 C", chapter: "定位", role: "定位",
    title: "研究定位", stage: "引用与 AI 使用",
    question: "这项研究，站在哪里？",
    answer: "撤稿记录做描述，出版社治理校准事件，合作网络做证伪；三支证据不合并成因果模型。",
    boundary: "定位为出版治理审计，不做系统综述或不端认定。",
    verdict: "定位", tone: "neutral",
    denom: "3 支证据",
    evidence: [],
    source: "研究定位与 AI 使用说明"
  }
};

/* Right-rail v2: section-specific data anchors, metric deck and symbol strip.
   Values reuse the frozen report numbers; no new estimates are introduced here. */
Object.assign(window.DASH_STATES.summary, {
  anchor: {
    kind: "trend", series: "yearTotals", title: "年度撤稿", unit: "篇/年",
    big: "24,974", bigLabel: "主分析论文",
    read: "点阵高度=年度撤稿量；2023 年为峰值。"
  },
  metrics: [
    { v: "24,974", l: "主分析样本" },
    { v: "10,028", l: "2023 撤稿论文" },
    { v: "14,742", l: "大规模批次论文" },
    { v: "2,280", l: "社内主样本" }
  ],
  glyphs: [
    { sym: "01", label: "描述", tone: "pos" },
    { sym: "02", label: "条件关联", tone: "on" },
    { sym: "03", label: "证伪", tone: "muted" },
    { sym: "04", label: "规范", tone: "muted" }
  ]
});

Object.assign(window.DASH_STATES.data, {
  anchor: {
    kind: "bars", title: "五组分母", unit: "篇",
    big: "24,974", bigLabel: "主分析论文",
    read: "条形长度为样本量；各层分母不可相加。",
    items: [
      { label: "主样本", value: 24974, display: "24,974" },
      { label: "匹配案例", value: 22198, display: "22,198" },
      { label: "网络子集", value: 14827, display: "14,827" },
      { label: "同社同日", value: 6794, display: "6,794 批" },
      { label: "社内主样本", value: 2280, display: "2,280" }
    ]
  },
  metrics: [
    { v: "24,974", l: "主分析样本" },
    { v: "22,198", l: "匹配案例" },
    { v: "14,827", l: "网络完整子集" },
    { v: "6,794", l: "同社同日批次" }
  ],
  glyphs: [
    { sym: "01", label: "主样本", tone: "on" },
    { sym: "02", label: "匹配", tone: "on" },
    { sym: "03", label: "网络", tone: "on" },
    { sym: "04", label: "批次", tone: "on" },
    { sym: "05", label: "社内", tone: "on" }
  ]
});

Object.assign(window.DASH_STATES.methods, {
  anchor: {
    kind: "funnel", title: "支持门槛", unit: "层",
    big: "10 层", bigLabel: "主样本支持层",
    read: "755 → 59 → 25 → 10；敏感性 16 层不替换主样本。",
    items: [
      { label: "全部层", value: 755, display: "755" },
      { label: "两类齐全", value: 59, display: "59" },
      { label: "论文达标", value: 25, display: "25" },
      { label: "主样本", value: 10, display: "10" }
    ]
  },
  metrics: [
    { v: "755", l: "初始出版社×年层" },
    { v: "10", l: "主支持层" },
    { v: "2,280", l: "主样本论文" },
    { v: "611", l: "主样本批次" }
  ],
  glyphs: [
    { sym: "1", label: "两类齐全", tone: "on" },
    { sym: "2", label: "论文达标", tone: "on" },
    { sym: "3", label: "批次达标", tone: "on" },
    { sym: "4", label: "冻结门槛", tone: "muted" }
  ]
});

Object.assign(window.DASH_STATES.event, {
  anchor: {
    kind: "trend", title: "月度撤稿", unit: "篇/月",
    big: "10,028", bigLabel: "2023 年撤稿论文",
    read: "点阵高度=月度撤稿量；虚线=趋势；标注=峰值。"
  },
  metrics: [
    { v: "8,441", l: "大规模批次" },
    { v: "8,036", l: "Hindawi" },
    { v: "85.9%", l: "原论文 2021–22" },
    { v: "673", l: "图像完整性族" }
  ],
  glyphs: [
    { sym: "+", label: "出版流程", tone: "pos" },
    { sym: "−", label: "图像完整性", tone: "neg" },
    { sym: "−", label: "剽窃/署名", tone: "neg" }
  ]
});

Object.assign(window.DASH_STATES.batch, {
  anchor: {
    kind: "bars", title: "三类批次", unit: "篇",
    big: "59.0%", bigLabel: "大规模批次论文占比",
    read: "条形为论文数；右侧标注为批次数。",
    items: [
      { label: "大规模批次", value: 14742, display: "14,742 篇 · 206 批" },
      { label: "小规模批次", value: 5332, display: "5,332 篇 · 1,688 批" },
      { label: "单篇通知", value: 4900, display: "4,900 篇 · 4,900 批" }
    ]
  },
  metrics: [
    { v: "6,794", l: "同社同日批次" },
    { v: "59.0%", l: "大规模论文占比" },
    { v: "72.1%", l: "单篇批次数占比" },
    { v: "1.4 年", l: "大规模中位时滞" }
  ],
  glyphs: [
    { sym: "+", label: "出版流程", tone: "pos" },
    { sym: "−", label: "图像完整性", tone: "neg" },
    { sym: "−", label: "剽窃/署名", tone: "neg" }
  ]
});

Object.assign(window.DASH_STATES.within, {
  anchor: {
    kind: "ci", title: "社内风险差", unit: "百分点",
    big: "+56.3", bigLabel: "出版流程风险差",
    read: "点为合并估计，线为 95% CI；零线=0。",
    items: [
      { label: "出版流程", est: 56.3, lo: 49.8, hi: 62.9, color: "#1f6f78" },
      { label: "图像完整性", est: -22.0, lo: -26.5, hi: -17.6, color: "#7b4f8a" },
      { label: "剽窃/署名", est: -20.6, lo: -28.8, hi: -12.5, color: "#b0445a" }
    ]
  },
  metrics: [
    { v: "+56.3", l: "出版流程" },
    { v: "−22.0", l: "图像完整性" },
    { v: "−20.6", l: "剽窃/署名" },
    { v: "10", l: "支持层" }
  ],
  glyphs: [
    { sym: "+", label: "出版流程", tone: "pos" },
    { sym: "−", label: "图像完整性", tone: "neg" },
    { sym: "−", label: "剽窃/署名", tone: "neg" }
  ]
});

Object.assign(window.DASH_STATES.network, {
  anchor: {
    kind: "network", title: "跨年重复合作", unit: "倍数 / 每千作者对",
    big: "8.13× / 170.73×", bigLabel: "撤稿 / 非撤稿对照",
    read: "左：观察/零模型（对数刻度）；右：每千作者对超额。"
  },
  metrics: [
    { v: "8.13×", l: "撤稿网络" },
    { v: "170.73×", l: "非撤稿对照" },
    { v: "15.71 / 16.25", l: "每千作者对超额" },
    { v: "59.4%", l: "网络完整覆盖率" }
  ],
  glyphs: [
    { sym: "●", label: "撤稿 8.13×", tone: "pos" },
    { sym: "○", label: "对照 170.73×", tone: "muted" },
    { sym: "≈", label: "归一后接近", tone: "on" }
  ]
});

Object.assign(window.DASH_STATES.paper, {
  anchor: {
    kind: "grid", source: "paper_effects", cols: 4, title: "论文层 OR", unit: "OR",
    big: "12 个", bigLabel: "探索性机构/地理结局",
    read: "单元格为 OR；<1 青，>1 粉；CI 见主图。"
  },
  metrics: [
    { v: "12", l: "探索性结局" },
    { v: "55.7%", l: "机构/地理完整率" },
    { v: "1.71", l: "国际合作 OR" },
    { v: "219", l: "冻结规格" }
  ],
  glyphs: [
    { sym: "+", label: "出版流程", tone: "pos" },
    { sym: "−", label: "图像完整性", tone: "neg" },
    { sym: "−", label: "剽窃/署名", tone: "neg" }
  ]
});

Object.assign(window.DASH_STATES.limits, {
  anchor: {
    kind: "layers", source: "decisions", title: "判定矩阵", unit: "条",
    big: "6 条", bigLabel: "3 主 / 2 次 / 1 边界",
    read: "每行一条判定；失效条件见正文卡片。"
  },
  metrics: [
    { v: "6", l: "判断" },
    { v: "3", l: "主判断" },
    { v: "2", l: "次判断" },
    { v: "6", l: "触发器" }
  ],
  glyphs: [
    { sym: "●", label: "支持", tone: "pos" },
    { sym: "◐", label: "条件关联", tone: "on" },
    { sym: "○", label: "弱 / 不回答", tone: "muted" }
  ]
});

Object.assign(window.DASH_STATES.close, {
  anchor: {
    kind: "layers", source: "triggers", title: "监测触发器", unit: "个",
    big: "6 个", bigLabel: "当前读数",
    read: "每行一个触发器；阈值与含义见正文。"
  },
  metrics: [
    { v: "6", l: "触发器" },
    { v: "4", l: "监测读数" },
    { v: "2", l: "批次路径" },
    { v: "0", l: "出版社排名" }
  ],
  glyphs: [
    { sym: "●", label: "正常", tone: "pos" },
    { sym: "◐", label: "关注", tone: "on" },
    { sym: "○", label: "不生成排名", tone: "muted" }
  ]
});

Object.assign(window.DASH_STATES.extra, {
  anchor: {
    kind: "layers", title: "补充证据", unit: "组",
    big: "3 组", bigLabel: "标签 · 位序 · 资助",
    read: "只作描述，不参与主模型裁决。",
    items: [
      { label: "原因标签", value: "3 主题块", note: "共现" },
      { label: "作者位序", value: "3 位置", note: "结构" },
      { label: "资助覆盖", value: "250 篇", note: "审计簇" }
    ]
  },
  metrics: [
    { v: "3", l: "标签主题块" },
    { v: "25", l: "审计簇" },
    { v: "250", l: "资助审计篇数" },
    { v: "25", l: "高频复用编号" }
  ],
  glyphs: [
    { sym: "01", label: "标签共现", tone: "on" },
    { sym: "02", label: "作者位序", tone: "on" },
    { sym: "03", label: "资助覆盖", tone: "on" }
  ]
});

Object.assign(window.DASH_STATES.appendix, {
  anchor: {
    kind: "grid", source: "evidence", cols: 3, title: "证据编号", unit: "组",
    big: "16 组", bigLabel: "E01–E16",
    read: "编号对应冻结表、脚本与哈希。"
  },
  metrics: [
    { v: "16", l: "证据编号" },
    { v: "16", l: "冻结表哈希" },
    { v: "0", l: "外部依赖" },
    { v: "2026-12-05", l: "数据冻结" }
  ],
  glyphs: []
});

Object.assign(window.DASH_STATES.credits, {
  anchor: {
    kind: "layers", title: "三支证据", unit: "支",
    big: "3 支", bigLabel: "撤稿记录 · 出版社治理 · 合作网络",
    read: "三支证据不合并成单一因果模型。",
    items: [
      { label: "撤稿记录", value: "描述", note: "通知原因" },
      { label: "出版社治理", value: "校准", note: "2023 事件" },
      { label: "合作网络", value: "证伪", note: "零模型" }
    ]
  },
  metrics: [
    { v: "3", l: "证据支流" },
    { v: "4", l: "定位引用" },
    { v: "2", l: "研究定位" },
    { v: "1", l: "AI 使用声明" }
  ],
  glyphs: [
    { sym: "01", label: "撤稿记录", tone: "on" },
    { sym: "02", label: "出版社治理", tone: "on" },
    { sym: "03", label: "合作网络", tone: "on" }
  ]
});

Object.assign(window.DASH_STATES.coda, {
  anchor: {
    kind: "layers", title: "收束", unit: "条",
    big: "2 + 1", bigLabel: "强证据 + 条件关联",
    read: "收束句，不是新结果。",
    items: [
      { label: "2023 批次治理", value: "强证据", note: "描述" },
      { label: "网络负结果", value: "强证据", note: "证伪" },
      { label: "社内批次差异", value: "条件关联", note: "条件" }
    ]
  },
  metrics: [
    { v: "2", l: "强证据" },
    { v: "1", l: "条件关联" },
    { v: "0", l: "因果结论" },
    { v: "0", l: "责任排名" }
  ],
  glyphs: [
    { sym: "●", label: "2023 事件", tone: "pos" },
    { sym: "●", label: "网络负结果", tone: "pos" },
    { sym: "◐", label: "社内关联", tone: "on" }
  ]
});

window.SECTION_TO_DASH = {
  "sec-abstract": "summary",
  "sec-summary": "summary",
  "sec-data": "data",
  "sec-event": "event",
  "sec-batch": "batch",
  "sec-within": "within",
  "sec-network": "network",
  "sec-paper": "paper",
  "sec-falsify": "limits",
  "sec-coda": "coda",
  "sec-extra": "extra",
  "sec-judgment": "limits",
  "sec-close": "close",
  "sec-appendix": "appendix",
  "sec-credits": "credits"
};
