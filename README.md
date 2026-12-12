# ChatBeacon · 聊天信标 2.1.4

**Rutenioum** · World of Warcraft 16001 / 50502 · 简体中文、繁體中文、English、Deutsch

Watch say, yell and channel messages for keywords. Send highlighted, clickable alerts to a chat tab of your choice. Rules and settings are shared across characters on the same account within the same game installation.

Extract the ZIP into `Interface/AddOns`. Open `/cb` and enter `healer&raid-sale` to require both words and exclude “sale”. Use `/cbcfg` for language and cooldowns, and `/cb notify` for sound, chat tab and formatting. Click the minimap icon to toggle the standalone window. Use `/cb help` for examples and `/cb test` to check delivery. The default cooldown suppresses repeats from the same sender for 45 seconds. To roll back, exit the game, remove the ChatBeacon folder and restore your backup.

## 安装与首次使用

1. 退出游戏，备份旧插件及 WTF 下的配置。停用旧版，解压 `ChatBeacon-2.1.4.zip` 到对应客户端的 `Interface/AddOns/`，检查 `ChatBeacon/ChatBeacon.toc` 仅嵌套一层。
2. 启动游戏并启用 ChatBeacon。插件使用独立的账号配置 `ChatBeaconDB`，首次使用从空规则开始。同一游戏账号、同一客户端下的角色共享规则、窗口位置、音效、模板、语言和监听状态。
3. 输入 `/cb`，在输入框填写 `血色&自强,祖尔&任务`，按回车添加。也可以直接输入 `/cb add 血色&自强,祖尔&任务`。
4. 用 `/cb notify` 选择输出窗口和声音。点击选择框，在窗内选项列表里选择。输入 `/cb test` 验证通知样式与声音。再请其他玩家发送“血色自强来个奶”验证实际监听。

```text
[20:35] [大脚] [星辰 风语]: 血色自强来个奶
[20:36] [组队] [晨曦 风语]: 祖尔任务缺治疗
```

使用帮助按示例和含义对照展示关键词语法、排除范围与通知格式。

## 关键词管理

输入 `/cb` 直达关键词管理。点击小地图图标可以切换独立窗口，重新打开时回到上次查看的页面。仅顶部标题栏可拖动，Esc 关闭窗口。窗口默认 760×540，在小屏幕自动缩小。

点击规则行切换启用状态。灰色表示暂停，暖金标记含全局排除的规则，红色表示规则无效。悬停看全文，滚轮或拖动细滚动条浏览。输入搜索词后，全部、启用、暂停、全局排除的计数随搜索结果变化。编辑时按回车保存，Esc 取消。清空前会弹窗确认，影响账号下所有规则，包括暂停和筛选隐藏的规则。

每行最多 120 个字符。使用英文符号，普通英文字母忽略大小写。

| 输入 | 触发条件 |
|---|---|
| `血色` | 包含血色 |
| `血色,祖尔` 或 `血色 or 祖尔` | 任意一个词出现 |
| `血色&自强` 或 `血色+自强` | 两个词都出现，顺序不限 |
| `血色-AA-带刷` | 包含血色并排除 AA 和带刷 |
| `血色+自强-AA or 祖尔&任务` | 血色自强且排除 AA，或祖尔任务 |
| `-代练-老板` | 全局过滤包含代练或老板的消息 |

先按逗号和两侧带空格的 `or` 拆分支，再解析各分支内的条件。纯排除分支影响所有启用规则，建议单独放一行。`血色-AA,祖尔` 允许“祖尔 AA”，`血色,祖尔,-AA` 全局过滤 AA。仅有排除词或全部暂停时，插件等待有效规则并停止监听聊天。

**纯文本**是默认模式。`1.5`、`[魔纹布]` 和 `100%` 按字面查找。用反斜线转义运算符，例如 `\+10`、`5\-10`、`A\&B`、`A\,B`、`\\`。高级 **Lua 模式**下，`等级%d%d` 匹配“等级80”，`.` 代表单个字节。组合语法保留。Lua 模式下用 `100%%` 匹配 100%，用 `%[魔纹布%]` 匹配带方括号的完整文本。切换后无效规则会标红，保留原文供编辑，其他有效规则继续工作。插件跳过链接参数、颜色、材质及图集等隐藏内容。

命中多个分支时，依次优先必含项更多、必含项总字符数更长、原始表达式字节序更靠前的分支。同一行按最高优先级分支排列。每条消息最多选择一个分支，组合条件分别高亮首次出现的位置。等价的大小写、条件周边空格及 & 和 + 写法会触发重复检查。

## 设置与通知

左侧导航包含概览、关键词管理、常规设置、通知设置和使用帮助。系统的“选项 → 插件 → ChatBeacon”提供启动按钮。界面语言默认跟随客户端，可改成四种内置语言之一，重载后生效。手动选择优先于客户端语言。选择新语言后，按聊天框中的目标语言提示手动输入 `/reload`。默认格式跟随语言，自定义模板原样保留。小地图图标可拖动、隐藏或吸附。

- **防刷屏**：默认按玩家和英文小写化后的消息正文判断，间隔 45 秒。也可仅按玩家或仅按内容。间隔可输入 0–300 整秒，按回车保存。设为 0 仍会按事件和有效行号过滤最近 128 条重复提醒。玩家缓存最多保留 1024 条，跨频道生效。
- **角色识别**：无限服保留“名字 姓氏”中的空格，优先使用可读 GUID，缺失时以完整名字回退。跳过本人、GlobalIgnoreDB 中精确匹配的发送者及受限正文。点击玩家链接发起密语。
- **通知窗口**：只在本地显示。当前角色缺少账号指定的窗口时临时回退到默认窗口。使用 `/cb frames` 查看。声音使用主音量通道，切换预设立即试听，可选静音。
- **频道缩写**：默认开启。说话和喊话显示“附近”。关闭缩写后使用聊天事件中的频道名。

| 频道 | 缩写 |
|---|---|
| 1. 大脚世界频道85 | 大脚 |
| 2. 寻求组队85 | 组队 |
| 3. 交易 - 暴风城 | 交易 |
| 4. 综合 - 艾尔文森林 2 | 艾尔文森林 |
| 5. 自建频道85 | 自建频道85 |

### 自定义格式

在通知页编辑后按回车或点击保存，Esc 撤销未保存内容。点击恢复默认格式后在窗口内确认。中文默认格式如下。

```text
<ff66ff>[{T}] [{S}] [{P}]: <ffffaa>{MS}<00ff00>{MF}<ffffaa>{ME}
```

| 字段 | 含义 |
|---|---|
| `{T}`、`{S}` | 服务器时间、消息来源 |
| `{P}`、`{K}` | 可点击玩家名、命中的整行规则 |
| `{MS}`、`{MF}`、`{ME}` | 首次命中前、命中部分、剩余正文 |
| `<RRGGBB>`、`<<RRGGBB>>`、`<>` | 切换颜色、定义默认色、恢复默认色 |

## 命令与排查

| 命令 | 功能 |
|---|---|
| `/cb`、`/chatbeacon`、`/cb rules` | 关键词列表 |
| `/cbcfg`、`/cb config`、`/cb options`、`/cb general` | 常规设置 |
| `/cb overview`、`/cb notify`、`/cb help` | 概览、通知、帮助 |
| `/cb add 规则` | 快速添加 |
| `/cb on`、`/cb off` | 开启、暂停监听 |
| `/cb status`、`/cb frames` | 运行状态、输出窗口 |
| `/cb test`、`/cb help`、`/cb ?` | 测试提醒、查看帮助 |

命令仅在未被其他插件占用时注册，兼容 `/ccn` 和 `/ccncfg`。若测试正常但收不到实际提醒，检查总开关、有效正向规则、排除词、黑名单和间隔。Acamar 为可选依赖。聊天过滤器顺序会影响结果，缺少成对注册与注销接口时改用事件监听，可能收到其他插件隐藏的消息。

2.1.4 沿用 2.1.3 的 ChatBeaconDB。升级前退出游戏并备份账号配置与插件目录。回滚时恢复 2.1.3 插件和备份的配置。

## 维护与致谢

维护者 **Rutenioum**。感谢 **coolmodi** 创建 [CChatNotifier](https://github.com/coolmodi/CChatNotifier)。ChatBeacon 是独立维护的衍生项目。感谢 ray929 的 CChatNotifier Reforge 和 nedvedsk 的 MessageRadar 提供设计参考。

Maintained by Rutenioum. Based on [CChatNotifier by coolmodi](https://github.com/coolmodi/CChatNotifier). Design references include CChatNotifier Reforge by ray929 and MessageRadar by nedvedsk.

[更新日志](CHANGELOG.md) · 本地实施记录见 `docs/IMPLEMENTATION-2.1.md`，历史记录见 `docs/IMPLEMENTATION-2.0.md` 和 `docs/IMPLEMENTATION-1.2.md`。Git 忽略 `docs/` 及发布目录 `dist/`。在仓库根目录使用 Lua 5.1 分别运行 `lua5.1 tests/run.lua 16001` 和 `lua5.1 tests/run.lua 50502`。
