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
    { key: "plagiarism", label: "剽窃/署名", est: -20.6, lo: -28.8, hi: -12.5, color: "#D5AABE" }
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
    badge: "24,974",
    big: "24,974",
    title: "中国大陆撤稿论文",
    stage: "总样本",
    metrics: [{ v: "6,794", l: "同社同日批次" }, { v: "2023", l: "治理事件" }],
    mini: { title: "年度撤稿论文", unit: "篇", series: REPORT_DATA.yearTotals.map(x => [x.y, x.p]), note: "2012–2025" },
    source: "P0/P1 冻结样本；2026-12"
  },
  data: {
    badge: "22,198",
    big: "22,198",
    title: "有匹配对照的案例",
    stage: "样本流",
    metrics: [{ v: "44,287", l: "非撤稿对照" }, { v: "2,776", l: "零对照" }],
    mini: { title: "年度记录", unit: "篇", series: REPORT_DATA.yearTotals.map(x => [x.y, x.p]), note: "主分析样本" },
    source: "P0/P1 样本审计；2026-12"
  },
  methods: {
    badge: "3 层",
    big: "755",
    title: "出版社×年支持层",
    stage: "论文 · 网络 · 出版社×年",
    metrics: [{ v: "10", l: "主支持层" }, { v: "2,280", l: "主样本论文" }],
    mini: { title: "支持层筛选", unit: "层", series: [[0, 755], [1, 59], [2, 25], [3, 10]], note: "755 到 10 层" },
    source: "ADR 0012；方法规范"
  },
  event: {
    badge: "10,028",
    big: "10,028",
    title: "2023 年撤稿论文",
    stage: "出版社批次治理",
    metrics: [{ v: "80.1%", l: "Hindawi" }, { v: "84.2%", l: "来自大规模批次" }],
    mini: { title: "2023 月度通知", unit: "篇", series: REPORT_DATA.monthly2023.map((x, i) => [i + 1, x.p]), note: "1–12 月" },
    source: "P3 本地事件表；外部证据表"
  },
  network: {
    badge: "8.1×",
    big: "8.13×",
    title: "撤稿网络跨年重复",
    stage: "特异性检验",
    metrics: [{ v: "170.7×", l: "非撤稿对照" }, { v: "15.7 vs 16.3", l: "每千作者对超额" }],
    mini: { title: "观察 / 零模型", unit: "倍", series: [[0, 8.13], [1, 170.73]], note: "撤稿 vs 对照" },
    source: "网络完整子集；H3 判定"
  },
  batch: {
    badge: "59.0%",
    big: "14,742",
    title: "论文来自大规模批次",
    stage: "批次类型学",
    metrics: [{ v: "206", l: "大规模批次" }, { v: "59.0%", l: "论文占比" }],
    mini: { title: "批次类型论文占比", unit: "%", series: [[0, 59.0], [1, 21.4], [2, 19.6]], note: "大/小/单篇" },
    source: "batch_typology_type_summary.csv"
  },
  within: {
    badge: "2,280",
    big: "2,280",
    title: "出版社内主样本",
    stage: "出版社×通知年",
    metrics: [{ v: "611", l: "批次" }, { v: "10", l: "支持层" }],
    mini: { title: "三族风险差", unit: "pp", series: [[0, 56.3], [1, -22.0], [2, -20.6]], note: "出版/图像/剽窃" },
    source: "ADR 0012；主模型与稳健性"
  },
  coda: {
    title: "打假语录：追问的边界",
    stage: "尾声",
    metrics: []
  },
  extra: {
    badge: "112",
    big: "112",
    title: "原始原因标签",
    stage: "标签 / 位序 / 资助",
    metrics: [{ v: "25", l: "审计簇" }, { v: "250", l: "资助审计样本" }],
    source: "原因标签、作者位序、资助审计"
  },
  limits: {
    badge: "11.1%",
    big: "2,776",
    title: "零对照案例",
    stage: "样本选择边界",
    metrics: [{ v: "13.1%", l: "出版流程族" }, { v: "57.4%", l: "零对照在 2023" }],
    mini: { title: "零对照占比", unit: "%", series: [[0, 11.1], [1, 13.1], [2, 0.7], [3, 3.3]], note: "总/出版/图像/剽窃" },
    source: "zero_control_mechanism_by_family.csv"
  },
  close: {
    badge: "条件关联",
    big: "3/3",
    title: "三族条件关联",
    stage: "解释边界",
    metrics: [{ v: "3/3", l: "族方向一致" }, { v: "4/6", l: "社级区间不含 0" }],
    source: "报告结论与 ADR 0012"
  }
};

window.SECTION_TO_DASH = {
  "sec-summary": "summary",
  "sec-data": "data",
  "sec-methods": "methods",
  "sec-event": "event",
  "sec-batch": "batch",
  "sec-within": "within",
  "sec-network": "network",
  "sec-coda": "coda",
  "sec-extra": "extra",
  "sec-limits": "limits",
  "sec-close": "close",
  "sec-appendix": "close",
  "sec-credits": "close"
};
