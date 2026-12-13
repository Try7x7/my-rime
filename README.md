# My Rime 跨平台配置仓库

本项目基于 **[雾凇拼音 (rime-ice)](https://github.com/iDvel/rime-ice)** 与 **[白霜拼音 (rime-frost)](https://github.com/gaboolic/rime-frost)** 深度整合定制，专注于 **PC 全平台（Windows / macOS / Linux）极简、高效、安全、开箱即用** 的中文与中英混输体验。

* **主力方案**：微软双拼（`double_pinyin_mspy`）
* **备用全拼**：白霜拼音（`rime_frost`）
* **独立英文**：冷英方案（`melt_eng`）

> 💡 **写给新手 / 很久没折腾 Rime 的你**：如果你只是想快速用起来，直接看 [🚀 快速开始](#-四快速开始安装与部署) 和 [⌨️ 日常使用与速查手册](#️-五日常使用与忘了怎么用速查手册)；如果遇到问题想反馈或提建议但不熟悉 GitHub，可先看这份 [**GitHub 新手使用指南**](https://github.com/Try7x7/github-guide)（含提 Issue、提建议、直接下载 ZIP、改文档提 PR 的图文步骤与模板）。

---

## 🧩 一、这个项目是怎么拼装起来的？（组成出处与设计原因）

### 1. 先搞懂 Rime 的三层结构（小白必读）
很多人第一次接触 Rime 会觉得文件很多、很晕，其实只需要记住它分成三层：
1. **输入法外壳（前端软件）**：Windows 的 **小狼毫 (Weasel)**、macOS 的 **鼠须管 (Squirrel)**、Linux 的 **IBus-Rime / Fcitx5-Rime** —— 只负责画候选框、字体、颜色和横竖排。
2. **输入法大脑（底层引擎）**：随前端一起安装的 `librime`（C++ 引擎）+ `librime-lua`（插件引擎） —— 负责把键盘按键翻译成汉字。
3. **本仓库 `my-rime`（配置 + 词库 + 语言模型 + Lua 滤镜）**：就是放进 Rime「用户文件夹」里的**词典、规则书和外挂滤镜**。

> ⚠️ **最重要的一条铁律**：Rime 不会直接实时读取你刚改好的 `.yaml` / `.txt` 文本，而是把它们编译成高速二进制缓存（`build/` 目录）。因此，**每次修改完任何配置文件或词库，都必须点击输入法菜单里的「重新部署 (Deploy)」才会生效！**

### 2. 各大核心组件的出处与“为什么这么组合”

单一的上游方案往往各有长短：雾凇框架极简稳健但词库偏旧且无语言模型；白霜词库干净且带语言模型与辅助码，但自带 18 个方案过于庞大、编译慢且删掉了三端前端配置。因此本仓库采取 **「取各家之长、去冗余高危」** 的组合策略：

| 组成部分 | 出处（上游来源） | 它的作用是什么？ | 为什么要这样组合？ |
| :--- | :--- | :--- | :--- |
| **工程骨架与体验滤镜** | [雾凇拼音 (rime-ice)](https://github.com/iDvel/rime-ice) | 提供错音提示、短英文降权、长词优先、英文自动大写、以词定字等日常体验滤镜 | 雾凇的滤镜逻辑经过大量用户打磨、结构清晰、维护成本低 |
| **核心词库与细胞词库** | [白霜拼音 (rime-frost)](https://github.com/gaboolic/rime-frost) | `cn_dicts/` 核心字词库 + `cn_dicts_cell/` 20+ 个专业领域词库 | 白霜在雾凇词库基础上剔除了近 90 万条低频废词与垃圾词，新增 `GB18030-2022` 大字表与医药/计算机/地理/成语等专业细胞词库，重码更少 |
| **八股文统计语言模型** | [白霜拼音 / 墨奇模型 (`zh-moqi.gram`)](https://github.com/gaboolic/rime-frost/blob/master/zh-moqi.gram) | 整句上下文搭配打分，让长句连打更智能 | 纯靠单词词频拼长句容易出错，加入语言模型后整句准确率大幅提升（详见下文 [语言模型专章](#-语言模型zh-moqigram是什么怎么用怎么换)） |
| **墨奇辅助码** | 白霜拼音 / 墨奇形码（`rime_frost_aux` + `aux_lookup_filter.lua`） | 遇到同音字时按 `` ` `` + 部首声母快速筛字 | 替代雾凇原本编译慢、码长长的 `radical_pinyin` 拆字方案，部署时间从十几秒降至 **1~2 秒**，且支持句中直接筛字 |
| **双拼通用声母简码** | 精选自白霜通用声母词表（`shuangpin_jian`） | 1~4 键声母速打高频词与四字成语（如 `w` -> 我、`abjb` -> 按部就班） | 剔除了小鹤双拼专属韵母编码，仅保留四大双拼 100% 通用的纯声母简码；权重设为 `1.0`（低于主双拼 `1.2`），不抢正常双字词首选 |
| **Emoji 降频 & 双模式日期** | 本仓库二次定制（`reduce_emoji_filter.lua`、`date_translator.lua`） | Emoji 固定退到第 6 位（第二页首位）；日期支持 `/rq` 置顶 + `riqi` 第 5 位 | 既防止 Emoji 挤占第一页常用汉字，又避免双拼下 `sj`/`xq`/`ts`（三/修/同）被日期时间误触发 |
| **跨平台前端配置** | 本仓库三端对齐（`weasel` / `squirrel` / `ibus_rime`） | 统一 Windows / macOS / Linux 的竖排候选与行内预编辑界面 | 补齐白霜原版缺失的前端配置，克隆到任意系统都能开箱即用 |

更详细的上游对比数据可参阅 [COMPARISON.md](COMPARISON.md)。

---

## 🗺️ 二、文件架构与对应关系（Architecture Map）

为保证日后维护清晰（哪怕隔了一年忘记某个文件干嘛用），仓库所有文件与目录的职责如下：

```text
my-rime/
├── 🌐 全局与方案入口
│   ├── default.yaml                  # 全局基础配置（方案选单列表、翻页键位、通用标点、快捷键）
│   ├── default.custom.yaml           # 全局用户补丁（专注全局行为定制，已剥离界面样式）
│   ├── zh-moqi.gram                  # 八股文 N-Gram 统计语言模型（双拼与全拼共享，提升整句连打准确率）
│   └── symbols_v.yaml                # 符号映射表（提供 /fh、/jt、/sx 等斜杠符号菜单）
│
├── 🖥️ 跨平台前端界面配置（只管外观，不管词库）
│   ├── weasel.yaml / weasel.custom.yaml       # Windows 小狼毫前端（竖排、行内预编辑、微软雅黑）
│   ├── squirrel.yaml / squirrel.custom.yaml   # macOS 鼠须管前端（竖排、行内预编辑、原生苹方与彩色 Emoji）
│   └── ibus_rime.yaml / ibus_rime.custom.yaml # Linux IBus-Rime 前端（竖排、行内预编辑）
│
├── ⌨️ 输入方案定义（Schema：决定“怎么打字、挂哪些词库和插件”）
│   ├── double_pinyin_mspy.schema.yaml # 微软双拼主方案（rime_ice 词库 + melt_eng + 墨奇辅码 + shuangpin_jian 简码）
│   ├── rime_frost.schema.yaml         # 白霜全拼方案（共享 rime_ice 词库 + melt_eng + 墨奇辅码）
│   ├── melt_eng.schema.yaml           # 英文次翻译器及纯英文方案（内联双拼与全拼派生，0 警告）
│   ├── rime_frost_aux.schema.yaml     # 墨奇单字辅助码查字次方案（供 ` 键辅码调用）
│   └── shuangpin_jian.schema.yaml     # 双拼通用声母简码次方案（独立编译，0 错误）
│
├── 📚 词典与数据索引（Dict）
│   ├── rime_ice.dict.yaml            # 中文主词库入口（通过 import_tables 挂载所有字表与细胞词库）
│   ├── melt_eng.dict.yaml            # 英文主词典入口（挂载 en.dict.yaml 与 en_ext.dict.yaml）
│   ├── rime_frost_aux.dict.yaml      # 墨奇辅助码形码单字查字字典
│   ├── shuangpin_jian.dict.yaml      # 双拼通用声母简码入口词典（挂载 cn_dicts_common 简拼）
│   │
│   ├── cn_dicts/                     # 核心字词库分片（8105常用字、41448大字表、GB18030、基础/扩展词库）
│   ├── cn_dicts_cell/                # 20+ 专业领域细胞词库（计算机、地理、数理化、成语等）
│   │   └── custom_dict_personal.dict.yaml # 个人专属自定义词库（预留挂载位，参与整句联想）
│   ├── cn_dicts_common/              # 双拼通用声母简码（jian 1~3简、4jian、chengyu成语、changcijian长词）
│   └── en_dicts/                     # 英文及中英混合词表
│       ├── en.dict.yaml / en_ext.dict.yaml # 英文基础词库
│       ├── cn_en_mspy.txt            # 微软双拼中英混输词表（供 double_pinyin_mspy 方案调用）
│       └── cn_en.txt                 # 全拼中英混输词表（供 rime_frost 方案调用）
│
├── 📝 自定义短语（高优先级置顶，权重 99）
│   ├── custom_phrase_double.txt      # 微软双拼自定义短语（如常用模板、快捷文本）
│   └── custom_phrase.txt             # 全拼自定义短语
│
├── 🧩 安全 Lua 扩展（10 个脚本，纯内存运行、多方案 env 隔离）
│   ├── lua/date_translator.lua       # 双模式日期扩展（/rq 置顶输出 + riqi 第 5 位固定候选）
│   ├── lua/reduce_english_filter.lua # 短英文降权（防止 3~4 字母英文抢占中文首选）
│   ├── lua/reduce_emoji_filter.lua   # Emoji 降频滤镜（固定从第 6 位即第二页首位开始显示）
│   ├── lua/long_word_filter.lua      # 长词优先（提升整句连打流畅度）
│   ├── lua/corrector.lua             # 错音错字纠正提示
│   ├── lua/select_character.lua      # 以词定字（按 [ / ] 提取词组中的单字）
│   ├── lua/autocap_filter.lua        # 英文自动首字母大写
│   ├── lua/aux_lookup_filter.lua     # 墨奇辅助码滤镜（按 ` 触发单字与句中形码筛选）
│   ├── lua/aux_code/moqi_aux_code.txt# 墨奇部首形码数据源（仅只读加载）
│   ├── lua/convert_ar_num_to_zh.lua  # 数字转汉字算法库（支持中文大写日期）
│   └── lua/debuger.lua               # 开发者调试器（默认注释关闭）
│
└── 🎨 OpenCC 转换
    ├── opencc/emoji.json / emoji.txt # Emoji 字符转换映射
    └── opencc/others.txt             # 特殊词汇与符号转换映射（配合 emoji.json 使用）
```

### 方案与组件引用关系矩阵

| 输入方案 | 主词典 (`dictionary`) | 双拼简码 (`shuangpin_jian`) | 英文混输 (`user_dict`) | 自定义短语 (`user_dict`) | 辅助码依赖 (`frost_aux`) | 语言模型 (`grammar`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **微软双拼 (`double_pinyin_mspy`)** | `rime_ice.dict.yaml` | `shuangpin_jian` (权重 1.0) | `en_dicts/cn_en_mspy` | `custom_phrase_double` | `rime_frost_aux` | `zh-moqi.gram` |
| **白霜全拼 (`rime_frost`)** | `rime_ice.dict.yaml` | 无（双拼专属） | `en_dicts/cn_en` | `custom_phrase` | `rime_frost_aux` | `zh-moqi.gram` |
| **冷英纯英文 (`melt_eng`)** | `melt_eng.dict.yaml` | 无 | 无 | 无 | 无 | 无 |

---

## 🧠 三、语言模型（`zh-moqi.gram`）是什么？怎么用、怎么换？

### 1. 这个文件到底是干什么的？（大白话解释）
如果你直接打开根目录下的 [`zh-moqi.gram`](zh-moqi.gram)，会看到它是一个约 7.3 MB 的二进制文件，没法用记事本看懂。你可以把它理解成**输入法的「语感大脑」**：

* **没有语言模型时**：输入法只认识单个词的“出现频率”，把你打的一长串拼音硬拼在一起。比如打一长句时，遇到同音词很容易拼出语法不通的句子（把「公式」和「公事」、「极度」和「嫉妒」配错）。
* **有了语言模型后**：`*.gram`（Rime 中称为 **八股文 / Octagram N-Gram 统计语言模型**）是一份从海量真实中文语料中统计出来的 **「词语前后搭配概率表」**。当你连续打长句时，Rime 会根据词与词之间的上下文搭配概率给整句打分，把最符合自然语言习惯的句子排到第 1 位，**大幅减少翻页选词**。

> 📌 详细技术原理与各模型评测对比可参考上游说明文档：[rime-octagram-data.txt](https://github.com/gaboolic/rime-frost/blob/master/others/%E8%AF%AD%E8%A8%80%E6%A8%A1%E5%9E%8B%E7%9B%B8%E5%85%B3/rime-octagram-data.txt)

### 2. 本仓库内置模型的出处与校验信息
* **模型文件**：[`zh-moqi.gram`](zh-moqi.gram)（约 7.34 MB）
* **来源地址**：[gaboolic/rime-frost — `zh-moqi.gram`](https://github.com/gaboolic/rime-frost/blob/master/zh-moqi.gram)
* **SHA-256 校验值**（用于验证文件未被篡改）：
  ```text
  7B9A593CE9F58BD538048CEF11F825C3CD86307030552726D58785DD87D98AE9
  ```
* **当前状态**：**已默认在微软双拼（`double_pinyin_mspy.schema.yaml`）与白霜全拼（`rime_frost.schema.yaml`）中启用**，无需任何额外配置即可直接生效。

### 3. 方案里语言模型参数都是什么意思？
在 [`double_pinyin_mspy.schema.yaml`](double_pinyin_mspy.schema.yaml) 和 [`rime_frost.schema.yaml`](rime_frost.schema.yaml) 中可以看到如下配置：

```yaml
grammar:
  language: zh-moqi           # 指定加载根目录下的 zh-moqi.gram 模型（不写 .gram 后缀）
  collocation_max_length: 5   # 最多把连续 5 个字当作一个搭配片段来查模型
  collocation_min_length: 2   # 最少 2 个字才参与搭配查表
  non_collocation_penalty: -4 # 如果模型里没查到这种搭配，给一点扣分（避免生硬瞎拼）

translator:
  grammar_penalty: -4         # 语法模型惩罚权重
  contextual_suggestions: true # 开启上下文智能联想（根据前面刚打过的词推荐后面的词）
```

### 4. 以后想更换其他语言模型怎么办？

你可以从以下开源仓库下载不同风格与体积的 `.gram` 模型：
* **[八股文、s1、fcitx5 等模型（rimeinn/octagram-data）](https://github.com/rimeinn/octagram-data)**
* **[墨奇模型（gaboolic/rime-build-grammar）](https://github.com/gaboolic/rime-build-grammar)**
* **[万象模型（amzxyz/RIME-LMDG）](https://github.com/amzxyz/RIME-LMDG/releases/tag/LTS)**（体积更大、整句预测更强，适合内存充裕的 PC）

下载好新的 `.gram` 文件后，有**两种替换方法**（二选一）：

#### 方法 A：直接同名覆盖（最省事，推荐小白）
不想改任何 YAML 配置文件时，直接把新下载的 `xxx.gram` 文件重命名为 **`zh-moqi.gram`**，覆盖替换本仓库根目录里的同名文件，然后点击输入法菜单 **「重新部署 (Deploy)」** 即可生效。

#### 方法 B：通过 `.custom.yaml` 补丁切换（适合保留多个模型随时切换）
将新下载的模型（假设叫 `wanxiang-lts-zh-hans.gram`）放到本仓库根目录，然后新建或编辑对应方案的补丁文件（全拼改 `rime_frost.custom.yaml`，微软双拼改 `double_pinyin_mspy.custom.yaml`），写入如下内容并「重新部署」：

```yaml
patch:
  grammar:
    language: wanxiang-lts-zh-hans  # 改成你下载的模型文件名（不要带 .gram 后缀）
    collocation_max_length: 5
    collocation_min_length: 2
    collocation_penalty: -14        # 搭配命中时的加权/惩罚调节参数
    non_collocation_penalty: -4     # 未命中搭配时的惩罚值
  translator/contextual_suggestions: true
  translator/max_homophones: 4      # 单个音节最多考虑的同音候选数
  translator/max_homographs: 2      # 单个词形最多考虑的多音候选数
```

---

## 🚀 四、快速开始（安装与部署）

### 1. 安装对应平台的 Rime 客户端
* **Windows**：下载安装 [小狼毫 (Weasel)](https://github.com/rime/weasel/releases)（建议保持最新版本以获得最新 `librime` 与 `OpenCC` 安全修复）
* **macOS**：下载安装 [鼠须管 (Squirrel)](https://github.com/rime/squirrel/releases)
* **Linux**：通过发行版包管理器安装 `ibus-rime` 或 `fcitx5-rime`

### 2. 将本仓库放入 Rime 用户目录
将本仓库所有文件克隆或复制到对应平台的 **Rime 用户目录** 下（建议先备份或清空原目录中的旧配置）：

| 操作系统 | 输入法客户端 | 默认用户配置目录路径 |
| :--- | :--- | :--- |
| **Windows** | 小狼毫 (Weasel) | `%APPDATA%\Rime`（或右键系统托盘输入法图标 ->「用户文件夹」） |
| **macOS** | 鼠须管 (Squirrel) | `~/Library/Rime`（或点击状态栏输入法图标 ->「用户设定...」） |
| **Linux** | IBus-Rime | `~/.config/ibus/rime` |
| **Linux** | Fcitx5-Rime | `~/.local/share/fcitx5/rime` |

### 3. 重新部署生效
1. 点击输入法状态栏/托盘菜单中的 **「重新部署 (Deploy)」**。
2. 等待 **1~2 秒** 完成编译即可开始打字（0 报错、0 警告）。

---

## ⌨️ 五、日常使用与「忘了怎么用」速查手册

### 1. 基础操作与方案切换
* **呼出方案选单**：按 **`F4`**（可在「微软双拼」、「白霜拼音（全拼）」、「Easy English 纯英文」之间切换，以及开关简繁、Emoji、全半角）。
* **中英文切换**：按左 **`Shift`** 键（右 Shift 默认屏蔽，防止误触）。
* **翻页**：按 **`-`（减号）** 上一页、**`=`（等号）** 下一页，或使用 `PageUp` / `PageDown`。
* **直接上屏原始字母**：按 **`Enter`**（回车）；中英混输时直接输入常见英文（首字母大写如 `GitHub` 会自动保留大小写）。
* **删掉打错后被输入法记住的词**：选中那个错误的候选词，按 **`Ctrl + Delete`** 即可删除或降权！
* **快捷键切换标点/简繁**：`Ctrl + Shift + 3` 切换中英标点，`Ctrl + Shift + 4` 切换简体/繁体。

### 2. 实用效率技巧速查表
| 功能 | 怎么按 / 触发方式 | 示例与效果说明 |
| :--- | :--- | :--- |
| **以词定字** | **`[`** 选首字 / **`]`** 选尾字 | 打出词组「饕餮」后，按 `]` 直接上屏单字「餮」，不用翻页找单字 |
| **4 键成语简码** | **4 键声母简拼**（双拼专属） | 输入 `abjb` 输出「按部就班」，输入 `blcd` 输出「拔苗助长」，无需敲满 8 键 |
| **1~3 键声母速打** | **单键 / 2~3 键声母**（双拼专属） | 输入 `w` 候选出「我/问题/为什么」，输入 `u` 出「是/什么/是不是」 |
| **`e` 前缀俗语长词** | **`e` + 声母简拼**（双拼专属） | 输入 `ebdbu` 直接输出「不打不相识」，`ebdih` 输出「不到长城非好汉」 |
| **第 5 位固定日期/时间** | 直接打 **日期 / 时间 / 星期** | 输入 `riqi`（日期）、`uijm`/`shijian`（时间）、`x;qi`/`xingqi`（星期），**第 5 位**固定显示当前日期/时间，按 `5` 上屏 |
| **斜杠 `/` 快捷时间** | **`/rq`** **`/sj`** **`/xq`** **`/dt`** **`/ts`** | 第 1 位直接置顶输出当前日期、时间、星期、ISO 8601 时间、Unix 时间戳（亦支持 `/rqzh` 中文大写日期、`/rqen` 英文日期） |
| **斜杠 `/` 符号菜单** | **`/` + 分类缩写** | `/fh`（常用符号）、`/jt`（箭头）、`/dw`（单位）、`/sx`（数学符号）、`/bq`（表情）、`/1`~`/10`（序号）；单按 `/` 首选依然是 `/` |
| **反引号 `` ` `` 墨奇辅助码** | 拼音后追加 **`` ` `` + 部首声母** | 同音重码或长句局部纠错时，按 `` ` `` + 1~2 位部首读音声母（如 `` `m `` 木字旁、`` `y `` 言字旁、`` `r `` 单人旁）精准置顶目标字 |

### 3. 如何添加个人专属词条与固定短语
* **添加个人常用词库（参与整句造词联想）**：
  打开 [`cn_dicts_cell/custom_dict_personal.dict.yaml`](cn_dicts_cell/custom_dict_personal.dict.yaml)，在文件底部按 `词条<Tab>全拼编码<Tab>权重`（或仅写词条）追加个人词汇，点击「重新部署」生效。
* **添加固定缩写短语（第 1 位高优先级置顶，权重 99）**：
  * 双拼用户编辑 [`custom_phrase_double.txt`](custom_phrase_double.txt)
  * 全拼用户编辑 [`custom_phrase.txt`](custom_phrase.txt)
  * 格式：`短语内容<Tab>触发编码<Tab>权重`（例如：`user@example.com	yx	1`），保存后「重新部署」。

### 4. 如何调整界面排版（横排/竖排 & 预编辑模式）
本仓库默认采用 **经典竖排候选栏 + 行内预编辑**。如需调整，直接编辑对应平台的 `.custom.yaml` 补丁并「重新部署」：
* **Windows（小狼毫）**：编辑 [`weasel.custom.yaml`](weasel.custom.yaml)
  * 改为横排：将 `"style/horizontal": false` 改为 `true`
  * 改为独立悬浮提示窗（编码显示在候选框顶部）：将 `"style/inline_preedit": true` 改为 `false`
* **macOS（鼠须管）**：编辑 [`squirrel.custom.yaml`](squirrel.custom.yaml)
  * 改为横排：将 `"style/candidate_list_layout": stacked` 改为 `linear`
  * 改为独立悬浮提示窗：将 `"style/inline_preedit": true` 改为 `false`
  * 特定 App 默认英文模式：在 [`squirrel.yaml`](squirrel.yaml) 的 `app_options` 中取消对应应用（如 `com.apple.Terminal`、`com.microsoft.VSCode`、`com.raycast.macos`）的注释即可。
* **Linux（IBus-Rime / Fcitx5-Rime）**：
  * **IBus-Rime**：编辑 [`ibus_rime.custom.yaml`](ibus_rime.custom.yaml)，修改 `style/horizontal` 与 `style/inline_preedit`。
  * **Fcitx5-Rime**：直接复制到 `~/.local/share/fcitx5/rime` 即可使用全部方案与词库，候选框横竖排在 Fcitx5 图形设置界面中一键调整。

### 5. 常见问题（FAQ）
* **Q1：我改了 YAML 或自定义短语，为什么打字没变化？**
  A：必须点击输入法菜单里的 **「重新部署 (Deploy)」**，Rime 重新编译词库与配置后才会生效。
* **Q2：为什么 Emoji 表情没出现在第一页（前 5 个候选）？**
  A：这是刻意设计的！为了避免表情符号挤掉常用汉字，[`reduce_emoji_filter.lua`](lua/reduce_emoji_filter.lua) 将 Emoji 固定降频到第 6 位（第二页第 1 个）。打完词按 `=` 翻一页就能选到表情；如果不想降频，在方案 YAML 中将 `reduce_emoji_filter/idx` 改为 `1` 即可。
* **Q3：为什么个人词库（`*.userdb`）不会提交到 Git？**
  A：Rime 会把你日常打过的词频与输入习惯记录在 `*.userdb/` 目录里，属于个人隐私数据。本仓库已在 [`.gitignore`](.gitignore) 中严格排除 `*.userdb/`、`installation.yaml`、`user.yaml`、`build/` 等目录，防止隐私泄露与二进制冲突。

---

## ⚡ 六、双拼通用声母简码机制与权重体系

本仓库为双拼输入引入了经过清洗与优化的**声母简码系统**（`shuangpin_jian`），兼顾击键极速与选词精度：

1. **键位通用性**：
   简码词库仅采用纯声母编码（其中卷舌声母映射统一遵循主流双拼规范：`zh` -> `v`、`ch` -> `i`、`sh` -> `u`）。此声母映射在 **微软双拼、自然码、小鹤双拼、搜狗双拼** 之间 **100% 通用**，非微软双拼专属。
2. **涵盖内容**：
   - **`jian.dict.yaml`**（1~3 键声母简码）：如 `w` -> 我/问题/为什么，`u` -> 是/什么/是不是。
   - **`4jian_no_conflict.dict.yaml`**（4 键声母简拼）：筛除双拼拼音冲突后的常用四字短语（如 `abjb` -> 按部就班）。
   - **`chengyu.dict.yaml`**（成语 4 键简拼）：海量四字成语声母速查。
   - **`changcijian.dict.yaml`**（多字俗语长词）：以 `e` 为前缀的 5 键声母简拼（如 `ebdbu` -> 不打不相识），双拼奇数键天然零冲突。
3. **分层权重设计（`initial_quality: 1.0`）**：
   - 排序优先级：
     `自定义短语 (99) > 双拼核心拼音 (1.2) > 英文 (1.1) > 双拼简码 (1.0) > 中英混输 (0.5)`
   - **无冲突时（占 95% 以上）**：主双拼拼不出非法音节，简码自然成为首选，空格直接上屏。
   - **偶合冲突时（占 5% 以下）**：主双拼常用双字词（1.2）稳居第 1 位保证正常盲打无干扰，简码稳居次选（第 2 位）。

---

## 🛡️ 七、架构优化、跨平台校对与安全审计记录

### 1. Lua 扩展安全审核与精简（共 10 个脚本）
对所有 Lua 脚本进行了静态安全审查（确保**无网络外联通信、无系统命令执行、无 `load()` 动态求值、无本地文件写入**），并完成了 `librime-lua` 多方案共享虚拟机下的 **`env` 实例状态隔离**（防止切换全拼/双拼时发生触发词或降权表串台）：

* **✅ 保留并启用的纯内存安全 Lua**：
  * [`reduce_english_filter.lua`](lua/reduce_english_filter.lua)：**短英文降权**，防止 3~4 字母短英文抢占中文首选。
  * [`reduce_emoji_filter.lua`](lua/reduce_emoji_filter.lua)：**Emoji 降频滤镜**，将 Emoji 固定退至第 6 位（第二页首位）之后显示。
  * [`long_word_filter.lua`](lua/long_word_filter.lua)：**长词优先**，提升整句连续输入的命中率。
  * [`corrector.lua`](lua/corrector.lua)：**错音错字纠正提示**，仅在候选注释栏展示规范读音。
  * [`autocap_filter.lua`](lua/autocap_filter.lua)：英文自动首字母大写转换。
  * [`select_character.lua`](lua/select_character.lua)：**以词定字**，支持按 `[` / `]` 快速提取词组中的单字。
  * [`aux_lookup_filter.lua`](lua/aux_lookup_filter.lua)：**墨奇辅助码滤镜**，支持按 `` ` `` 键进行单字及句中形码筛选（仅只读加载固定路径码表）。
  * [`date_translator.lua`](lua/date_translator.lua)：**双模式日期时间扩展**，同时支持 `/rq` 置顶触发与 `riqi` 第 5 位固定候选。
  * [`convert_ar_num_to_zh.lua`](lua/convert_ar_num_to_zh.lua)：数字转中文算法库（供 `date_translator.lua` 生成中文大写日期）。
  * [`debuger.lua`](lua/debuger.lua)：**开发者调试器**（默认在方案中注释关闭，排错时可取消注释查看内部编码流）。

* **❌ 已移除/剥离的冗余或高风险 Lua**：
  * `cold_word_drop/`（含 `io.open` 本地文件直接写操作）
  * `calc_translator.lua`（含 `load()` 动态代码求值）
  * `t9_preedit.lua`（移动端九宫格专用，PC 端无用）
  * `lunar.lua` & `lunar.db`（外部农历二进制库）
  * `unicode.lua` & `uuid.lua`（低频开发生成脚本）
  * `force_gc.lua`（每次按键强行触发垃圾回收，属于过度防御）

### 2. 方案精简与编译器 0 警告改造
* **剥离部件拆字反查（`radical_pinyin`）**：移除庞大的拆字部首棱镜与反查滤镜链，大幅降低常驻内存，使重新部署由十几秒缩短至 **1~2 秒**。
* **剥离移动端九键方案（`t9`）**：移除 PC 端无用的九宫格方案。
* **消除 `melt_eng` 循环依赖警告**：将微软双拼与全拼的数字/符号英文拼写派生规则直接展开内联（inline）至 [`melt_eng.schema.yaml`](melt_eng.schema.yaml)（双拼打 `cjwjw` 或全拼打 `cjiajia` 均能输出 `C++`），实现部署时 **0 Warning、0 Error**。
* **杜绝全双混拼**：微软双拼（[`double_pinyin_mspy.schema.yaml`](double_pinyin_mspy.schema.yaml)）与白霜全拼（[`rime_frost.schema.yaml`](rime_frost.schema.yaml)）严格分离，共用底层词库但各自独立棱镜，杜绝编码重码污染。

### 3. 跨平台三系统（Windows / macOS / Linux）前端配置对齐
| 仓库 / 平台 | Windows (`weasel.yaml`) | macOS (`squirrel.yaml`) | Linux (`ibus_rime.yaml`) | 三端开箱即用表现 |
| :--- | :---: | :---: | :---: | :--- |
| **原版 `rime-ice`（雾凇）** | ✅ 自带 | ✅ 自带 | ❌ 无 | Windows / macOS 可开箱即用，但内置大量冗余皮肤且无 Linux IBus 配置 |
| **原版 `rime-frost`（白霜）** | ❌ **缺失** | ❌ **缺失** | ❌ 无 | 仅含词库与方案内核；在 macOS / Windows 上覆盖安装会退回出厂默认界面 |
| **本仓库 `my-rime`** | ✅ **完备**<br>([`weasel.yaml`](weasel.yaml) + [`weasel.custom.yaml`](weasel.custom.yaml)) | ✅ **完备**<br>([`squirrel.yaml`](squirrel.yaml) + [`squirrel.custom.yaml`](squirrel.custom.yaml)) | ✅ **完备**<br>([`ibus_rime.yaml`](ibus_rime.yaml) + [`ibus_rime.custom.yaml`](ibus_rime.custom.yaml)) | **三系统开箱即用**：统一默认**经典竖排 + 行内预编辑**，全文件无 BOM 纯 UTF-8 编码 |

* **macOS（鼠须管 Squirrel）专项校对**：避免显式硬编码 `PingFangSC-Regular` 导致汉字 Emoji 变成黑白，通过 `Avenir` 与空字体回退机制让 macOS CoreText 自动调用原生苹方与彩色 Apple Color Emoji；不在皮肤内硬编码 `candidate_list_layout` 和 `inline_preedit`，确保 [`squirrel.custom.yaml`](squirrel.custom.yaml) 补丁 100% 生效。
* **Linux（IBus-Rime / Fcitx5-Rime）专项校对**：遵循官方命名 [`ibus_rime.yaml`](ibus_rime.yaml) 与 [`ibus_rime.custom.yaml`](ibus_rime.custom.yaml)，全部脚本路径采用正斜杠（`/`），全仓库无 BOM UTF-8 编码。

---

## 💬 八、问题反馈、建议与参与贡献

使用过程中如果遇到部署报错、词库/按键疑问，或者有更好的配置改进建议，欢迎直接在本仓库的 **[Issues](https://github.com/Try7x7/my-rime/issues)** 中留言或提交 Pull Request。

* **不熟悉 GitHub 怎么提 Issue / 提建议 / 下载压缩包？**
  请查看专门为新手准备的通用说明文档：**[GitHub 新手使用指南（Try7x7/github-guide）](https://github.com/Try7x7/github-guide)** —— 里面包含从零开始的下载方法、提问/建议模板、贴截图技巧以及网页端直接改文档提 PR 的步骤，无需会写代码或使用命令行。
