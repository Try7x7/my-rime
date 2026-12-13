# My-Rime 与上游方案（雾凇 rime-ice / 白霜 rime-frost）深度对比报告

本仓库（`my-rime`）基于 **雾凇拼音 ([rime-ice](https://github.com/iDvel/rime-ice))** 与 **白霜拼音 ([rime-frost](https://github.com/gaboolic/rime-frost))** 两大主流 Rime 方案深度整合与二次定制而成。

核心设计哲学：
> **雾凇（rime-ice）的精简工程骨架与滤镜** + **白霜（rime-frost）的清洗词库、八股文语言模型、墨奇辅码与声母简码** + **Windows / macOS / Linux 三端统一配置与极致安全审计**。

如果说 `my-rime` 与 `rime-frost` 的对比是**「去芜存菁的架构瘦身」**，那么 `my-rime` 与 `rime-ice` 的对比就是**「在雾凇的优秀骨架上，换装了更聪明的词库、语言模型、辅助码与简码引擎」**。

---

## 一、`my-rime` vs 原版 `rime-ice`（雾凇拼音）对比

### 1. 核心打字内核与词库质量（最大的进化点）

| 维度 | 原版 `rime-ice`（雾凇拼音） | 现在的 `my-rime` | 实际打字体验差异 |
| :--- | :--- | :--- | :--- |
| **统计语言模型（八股文）** | **无**（纯靠词频权重拼凑长句） | **内置 `zh-moqi.gram`**（N-Gram 上下文统计模型，开启 `contextual_suggestions: true`、`grammar_penalty: -4`） | **整句连打准确率质的飞跃**：雾凇在打长句时容易出现同音词错配，而 `my-rime` 能根据上下文语义智能组合句子 |
| **核心词库（`cn_dicts/`）** | • `base.dict.yaml`：**16.37 MB**<br>• `ext.dict.yaml`：**11.69 MB**<br>• 无 `GB18030-2022` 独立字表 | • `base.dict.yaml`：**9.84 MB**（白霜清洗版）<br>• `ext.dict.yaml`：**7.58 MB**（白霜清洗版）<br>• 新增 `GB18030-2022.dict.yaml` 与独立 `corrections.dict.yaml` | 剔除了原版雾凇词库中近 90 万条低频废词、生造词和灰产垃圾词条，词频重新校准，重码大幅减少 |
| **专业领域细胞词库** | **无**（所有词混在 `ext` 中） | **新增 `cn_dicts_cell/`（23 个专业领域词库 + 1 个个人词库）** | 涵盖计算机、数理化、医药、地理、历史、文学、游戏、音乐、成语等垂直领域，专业词汇信手拈来 |
| **双拼声母简码** | **无**（打四字成语必须敲满 8 键，打单字必须敲满 2 键） | **新增 `shuangpin_jian`（`cn_dicts_common/` 4 大通用声母简码表，权重 `1.0`）** | • `w` -> 我/问题/为什么<br>• `abjb` -> 按部就班（4 键直接出四字成语）<br>• `ebdbu` -> 不打不相识（`e` 前缀 5 键出俗语长词） |
| **单字/句中形码筛字** | 依赖 `radical_pinyin`（部件全拼拆字，如打 `uU` + 偏旁拼音，码长极长且词库编译极慢） | **改用墨奇辅助码（`rime_frost_aux` + `aux_lookup_filter.lua`）** | 遇到同音字时直接按 `` ` `` + 1~2 键部首声母（如 `` `m `` 木字旁），无需切换模式即可在句中或单字时一击定字 |

### 2. 方案结构与构建性能

| 维度 | 原版 `rime-ice` | 现在的 `my-rime` | 优化原因 |
| :--- | :--- | :--- | :--- |
| **输入方案（Schemas）** | **11 个方案**：全拼 `rime_ice` + 7 种双拼（自然码/小鹤/微软/搜狗/紫光/加加/智能ABC）+ 九宫格 `t9` + 英文 `melt_eng` + 拆字 `radical_pinyin` | **3 个主方案 + 2 个次方案**：<br>• `double_pinyin_mspy`（微软双拼）<br>• `rime_frost`（白霜全拼）<br>• `melt_eng`（英文）<br>• `rime_frost_aux` / `shuangpin_jian` | 移除不需要的 6 种双拼、移动端九宫格 `t9` 以及拖慢编译的 `radical_pinyin` |
| **中英混输表（`en_dicts/`）** | 8 个 `.txt`（包含所有双拼派生表） | **仅保留 2 个混输表**（`cn_en_mspy.txt`、`cn_en.txt`）+ 2 个基础英文库 | 彻底清理其他 6 种双拼的无用混输派生表 |
| **`melt_eng` 拼写派生** | 用 `__patch` 同时引入 7 套双拼方案的 algebra，删除其他双拼方案即报编译警告 | **直接内联（inline）微软双拼与全拼**的数字/符号派生规则 | 实现 **0 Warning、0 Error**，且部署耗时从数十秒缩短至 **1~2 秒** |

### 3. Lua 扩展与快捷功能

| 功能/脚本 | 原版 `rime-ice` | 现在的 `my-rime` | 差异说明 |
| :--- | :--- | :--- | :--- |
| **Lua 脚本总数** | **20 个 Lua + 1 个 `lunar.db`** | **10 个精选纯内存安全 Lua** | 剥离了含 `load()` 动态执行风险的 `calc_translator.lua`、拆字 `search.lua`、九键 `t9_preedit.lua`、农历 `lunar.lua` 等，新增 `aux_lookup_filter.lua` 与 `reduce_emoji_filter.lua` |
| **日期与时间输出（`date_translator.lua`）** | 仅支持输入 `rq`、`sj`、`xq` 触发（在双拼中敲 `sj`/`xq`/`ts` 会与正常汉字「三/修/同」冲突） | **双模式无冲突设计**：<br>1. 斜杠 `/rq` `/sj` `/xq` `/dt` `/ts` 第 1 位直接置顶输出；<br>2. 打完整拼音 `riqi`、`uijm`/`shijian`、`x;qi`/`xingqi` 在 Emoji 之后**固定第 5 位**显示时间 | 既保留了打「日期/时间」直接选第 5 位的肌肉记忆，又彻底解决了双拼 2 字母与正常汉字冲突的问题 |
| **核心体验滤镜** | `corrector`、`long_word_filter`、`reduce_english_filter`、`autocap_filter`、`select_character` | **全部保留**，新增 `aux_lookup_filter.lua`（墨奇辅码）与 `reduce_emoji_filter.lua`（Emoji 固定降频至第 6 位），并全部完成多方案 `env` 实例状态隔离 | 完整继承雾凇最优秀的错音提示、长词优先、短英文降权、以词定字体验，同时防止 Emoji 挤占第一页候选与跨方案配置串台 |

---

## 二、`my-rime` vs 原版 `rime-frost`（白霜拼音）对比

### 1. 顶层输入方案与架构（大幅精简，秒级部署）

| 维度 | 原版 `rime-frost` | 现在的 `my-rime` | 优化效果 |
| :--- | :--- | :--- | :--- |
| **输入方案数量** | **18 个方案**（含五笔86、仓颉5、注音、九宫格 T9、小鹤/自然码/搜狗/紫光/智能ABC双拼、墨奇音形、部件拆字等） | **3 个主方案 + 2 个次方案**：<br>• `double_pinyin_mspy.schema.yaml`（微软双拼主力）<br>• `rime_frost.schema.yaml`（白霜全拼备用）<br>• `melt_eng.schema.yaml`（独立/次翻译器英文）<br>• `rime_frost_aux.schema.yaml`（`` ` `` 键墨奇辅码）<br>• `shuangpin_jian.schema.yaml`（双拼通用声母简码） | 剥离 `radical_pinyin`、五笔、仓颉、注音等冗余方案后，**部署时间从几十秒缩短至 1~2 秒**，且 **0 Error、0 Warning** |
| **声母简码挂载** | 仅在 `rime_frost_moqi_single_xh`（小鹤音形单字方案）中混编使用，微软双拼未启用 | 独立封装 `shuangpin_jian.dict.yaml`（权重 `1.0`）挂载到微软双拼 | 微软双拼直接支持 `w`（我/问题）、`abjb`（按部就班）、`ebdbu`（不打不相识），且不抢常用双字词首选 |
| **跨平台前端配置** | 仓库内无前端配置 | 完整配备并对齐三端配置：<br>• Windows: `weasel.yaml` / `weasel.custom.yaml`<br>• macOS: `squirrel.yaml` / `squirrel.custom.yaml`<br>• Linux: `ibus_rime.yaml / ibus_rime.custom.yaml` | 三端统一默认**经典竖排候选 + 行内预编辑**，`default.custom.yaml` 职责收敛不越权 |

### 2. 词典目录（`cn_dicts*` & `en_dicts`）对比

| 目录 | 原版 `rime-frost` | 现在的 `my-rime` | 说明 |
| :--- | :--- | :--- | :--- |
| **`cn_dicts/`** | 8 个核心词库文件 | **8 个完全一致**（`8105`, `41448`, `GB18030-2022`, `base`, `ext`, `others`, `corrections`, `tencent`） | 100% 继承白霜清洗后的高质量核心字词库 |
| **`cn_dicts_cell/`** | 23 个专业领域细胞词库 | **23 个全部保留 + 新增 1 个 `custom_dict_personal.dict.yaml`** | 预留个人专属词库挂载位，已在 `rime_ice.dict.yaml` 中默认启用，参与整句造词 |
| **`cn_dicts_common/`** | 7 个文件（混有小鹤专属韵母编码的 `word`、`changcijian3` 及无编码 `user`） | **精选保留 4 个纯声母通用简码**（`jian`, `4jian_no_conflict`, `chengyu`, `changcijian`） | 剔除了会导致微软双拼键位错乱的小鹤专属韵母文件 |
| **`en_dicts/`** | 9 个文件（含 5 个其他双拼的 `cn_en_*.txt`） | **保留 4 个有用文件**（`en.dict.yaml`, `en_ext.dict.yaml`, `cn_en_mspy.txt`, `cn_en.txt`） | 仅保留英文基础/扩展词库，以及微软双拼和全拼的中英混输表 |

### 3. Lua 脚本（`lua/`）与 OpenCC（`opencc/`）瘦身对比

| 目录 | 原版 `rime-frost` | 现在的 `my-rime` | 说明 |
| :--- | :--- | :--- | :--- |
| **`lua/`** | **21 个 Lua 脚本**（含 `calculator.lua`、`calc_translator.lua`、`search.lua`、`t9_preedit.lua`、`lunar.lua`、`force_gc.lua`、`unicode.lua` 等） | **10 个纯内存安全 Lua 脚本** + `lua/aux_code/moqi_aux_code.txt` | 移除所有含动态代码执行（`load`）或用不到的边缘功能脚本，新增 Emoji 降频滤镜 `reduce_emoji_filter.lua`，所有保留脚本均为纯内存操作（仅辅码表只读加载），零外部依赖隐患 |
| **`opencc/`** | **37 个文件**（含火星文 `martian`、墨奇拆分展示 `moqi_chaifen`、以及与 Rime 内置重复的 `s2t`/`t2s`/`hk`/`tw`/`jp` `.ocd2` 二进制字典） | **仅保留核心 3 个文件**（`emoji.json`、`emoji.txt`、`others.txt`） | 简繁转换直接调用 Rime 引擎内置的 `s2t.json`，彻底清除数十兆重复二进制字典 |

---

## 三、跨平台三系统（Windows / macOS / Linux）前端支持对比

Rime 在不同操作系统上由各自的前端程序读取专属配置文件：
* **Windows（小狼毫 Weasel）** -> 读取 `weasel.yaml` / `weasel.custom.yaml`
* **macOS（鼠须管 Squirrel）** -> 读取 `squirrel.yaml` / `squirrel.custom.yaml`
* **Linux（IBus-Rime）** -> 读取 `ibus_rime.yaml` / `ibus_rime.custom.yaml`

| 仓库 | Windows (`weasel.yaml`) | macOS (`squirrel.yaml`) | Linux (`ibus_rime.yaml`) | 在 macOS / Linux 上的实际表现 |
| :--- | :---: | :---: | :---: | :--- |
| **原版 `rime-ice`（雾凇）** | ✅ 自带 | ✅ 自带 | ❌ 无 | **macOS 开箱即用**：自带调校好的 `squirrel.yaml`，但包含大量冗余皮肤，且无 Linux IBus 前端配置 |
| **原版 `rime-frost`（白霜）** | ❌ **已删除** | ❌ **已删除** | ❌ 无 | **无前端配置**：直接覆盖到 macOS `~/Library/Rime` 会丢失 `squirrel.yaml`，退回简陋的出厂默认样式 |
| **现在的 `my-rime`** | ✅ **已配齐**<br>(`weasel[.custom].yaml`) | ✅ **已配齐**<br>(`squirrel[.custom].yaml`) | ✅ **已配齐**<br>(`ibus_rime[.custom].yaml`) | **三端真正完整开箱即用**：统一竖排 + 行内预编辑，修复了 macOS 彩色 Emoji 回退与皮肤覆盖优先级问题，全量文件无 UTF-8 BOM |

---

## 四、仓库工程健康度核查结论

1. **引用链 100% 完整**：
   所有 `.schema.yaml` 引用的 `dictionary`、`user_dict`、`prism`、`grammar`（`zh-moqi.gram`）、`opencc_config`、`lua_*` 组件及 `__include` 节点（`default.yaml`、`symbols_v.yaml`）均真实存在且路径完全匹配。
2. **编码与跨平台规范统一**：
   全仓库 YAML、Lua、OpenCC 与词库文件均为无 BOM 的 UTF-8 编码，Lua 脚本路径统一使用跨平台正斜杠（`/`），且全部多方案共享 Lua 组件均采用 `env` 实例隔离，避免切换方案时发生配置串台。
3. **编译部署 0 错误 0 警告**：
   全部 5 个方案/次方案（`double_pinyin_mspy`、`rime_frost`、`melt_eng`、`rime_frost_aux`、`shuangpin_jian`）的二进制产物（`.table.bin`、`.prism.bin`、`.reverse.bin`）均可秒级完整构建，无循环依赖警告。
