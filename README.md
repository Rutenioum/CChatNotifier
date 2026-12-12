# ChatBeacon · 聊天信标 2.0.0

**Rutenioum** · World of Warcraft 16001 / 50502 · 简体中文、繁體中文、English、Deutsch

Watch say, yell and channel messages for keywords. Send highlighted, clickable alerts to a chat tab of your choice. Rules and settings are shared across characters on the same account within the same game installation.

Extract the ZIP into `Interface/AddOns`. Open `/cb` and enter `healer&raid-sale` to require both words and exclude “sale”. Use `/cbcfg` for language, sound, chat tab and cooldown settings. Use `/cb help` for examples and `/cb test` to check delivery. The default cooldown suppresses repeats from the same sender for 45 seconds. To roll back, exit the game, remove the ChatBeacon folder and restore your backup.

## 安装与首次使用

1. 退出游戏，备份旧插件及 WTF 下的配置。停用旧版，解压 `ChatBeacon-2.0.0.zip` 到对应客户端的 `Interface/AddOns/`，检查 `ChatBeacon/ChatBeacon.toc` 仅嵌套一层。
2. 启动游戏并启用 ChatBeacon。插件使用独立的账号配置 `ChatBeaconDB`，首次使用从空规则开始。同一游戏账号、同一客户端下的角色共享规则、窗口位置、音效、模板、语言和监听状态。
3. 输入 `/cb`，在输入框填写 `血色&自强,祖尔&任务`，按回车添加。也可以直接输入 `/cb add 血色&自强,祖尔&任务`。
4. 用 `/cbcfg` 选择输出窗口和声音。左键切换到下一个选项，右键返回。输入 `/cb test` 验证通知样式与声音。再请其他玩家发送“血色自强来个奶”验证实际监听。

```text
[20:35] [大脚] [星辰 风语]: 血色自强来个奶
[20:36] [组队] [晨曦 风语]: 祖尔任务缺治疗
```

## 关键词管理

点击小地图图标或输入 `/cb` 打开列表。左侧按钮切换单条规则，灰色为暂停，橙色为纯全局排除，问号表示匹配模式下无效。悬停查看长规则。滚轮或左右按钮翻页，拖动窗口或右下角调整位置和大小。编辑时按回车保存、Esc 取消。发生冲突时原规则和输入内容保留。清空全部需要在 4 秒内再点一次，影响账号下所有角色。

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

**纯文本**是默认模式。`1.5`、`[魔纹布]` 和 `100%` 按字面查找。用反斜线转义运算符，例如 `\+10`、`5\-10`、`A\&B`、`A\,B`、`\\`。高级 **Lua 模式**下，`等级%d%d` 匹配“等级80”，`.` 代表单个字节。组合语法保留，建议切换后检查已有规则。插件跳过链接参数、颜色、材质及图集等隐藏内容。

命中多个分支时，依次优先必含项更多、必含项总字符数更长、原始表达式字节序更靠前的分支。同一行按最高优先级分支排列。每条消息最多选择一个分支，组合条件分别高亮首次出现的位置。等价的大小写、条件周边空格及 & 和 + 写法会触发重复检查。

## 设置与通知

在概览、常规、通知和帮助四页之间切换。界面语言默认跟随客户端，可改成四种内置语言之一，重载后生效。默认格式跟随语言，自定义模板原样保留。小地图图标可拖动、隐藏或吸附。

- **防刷屏**：默认按玩家和英文小写化后的消息正文判断，间隔 45 秒。也可仅按玩家或仅按内容。间隔可输入 0–300 整秒，或点快捷值。设为 0 仍会按事件和有效行号过滤最近 128 条重复提醒。玩家缓存最多保留 1024 条，跨频道生效。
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

在通知页编辑后按回车保存，Esc 撤销未保存内容。恢复默认前请复制想保留的模板。中文默认格式如下。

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
| `/cb`、`/chatbeacon` | 关键词列表 |
| `/cbcfg`、`/cb config`、`/cb options` | 打开设置 |
| `/cb add 规则` | 快速添加 |
| `/cb on`、`/cb off` | 开启、暂停监听 |
| `/cb status`、`/cb frames` | 运行状态、输出窗口 |
| `/cb test`、`/cb help`、`/cb ?` | 测试提醒、查看帮助 |

命令仅在未被其他插件占用时注册，兼容 `/ccn` 和 `/ccncfg`。若测试正常但收不到实际提醒，检查总开关、有效正向规则、排除词、黑名单和间隔。Acamar 为可选依赖。聊天过滤器顺序会影响结果，缺少成对注册与注销接口时改用事件监听，可能收到其他插件隐藏的消息。

回滚时退出游戏，移出 ChatBeacon 目录，恢复旧插件和配置备份。新旧版分别使用独立的配置文件。

## 维护与致谢

维护者 **Rutenioum**。感谢 **coolmodi** 创建 [CChatNotifier](https://github.com/coolmodi/CChatNotifier)。ChatBeacon 是独立维护的衍生项目。感谢 ray929 的 CChatNotifier Reforge 和 nedvedsk 的 MessageRadar 提供设计参考。

Maintained by Rutenioum. Based on [CChatNotifier by coolmodi](https://github.com/coolmodi/CChatNotifier). Design references include CChatNotifier Reforge by ray929 and MessageRadar by nedvedsk.

[更新日志](CHANGELOG.md) · 本地实施记录见 `docs/IMPLEMENTATION-2.0.md`，历史记录见 `docs/IMPLEMENTATION-1.2.md`。Git 忽略 `docs/` 及发布目录 `dist/`。在仓库根目录使用 Lua 5.1 分别运行 `lua5.1 tests/run.lua 16001` 和 `lua5.1 tests/run.lua 50502`。
