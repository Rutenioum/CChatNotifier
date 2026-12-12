# ChatBeacon

## 2.1.4 · 2026-12-13

- 修复多条无效规则可能导致登录初始化和模式切换中断的问题。加强 Lua 模式保存校验，保留旧规则供编辑。
- 加固滚动条初始化检查，统一英文提示标点。
- Invalid rules no longer interrupt startup or mode changes. Lua patterns are checked before saving.

## 2.1.3 · 2026-12-13

- 切换语言后，聊天框以目标语言提示输入 /reload 应用设置。
- After changing languages, follow the chat prompt in the selected language and type /reload.

## 2.1.2 · 2026-12-13

- 语言切换兼容两种重载接口，支持稍后重试和手动重载提示。
- Language changes support both reload APIs, retry and manual reload guidance.

## 2.1.1 · 2026-12-13

- 修复无限服悬停提示报错。命令提示集中在侧栏，防刷屏间隔使用单行数字输入。
- 四语帮助页并排展示语法示例与解释，区分局部和全局排除。

Fixed tooltip errors and simplified settings. Compact examples explain rule syntax and exclusions.

## 2.1.0 · 2026-12-13

- 独立暗色窗口统一概览、关键词、常规、通知和帮助，支持标题栏拖动和 Esc。系统插件菜单提供启动按钮。
- 关键词页新增搜索、分类计数、虚拟滚动和窗内确认。保留账号配置与规则。
- /cb 进入关键词，/cbcfg 进入常规，/cb notify 进入通知。小地图图标切换窗口。

Standalone settings with five pages, searchable rules, virtual scrolling and in-window confirmations. Existing account settings are preserved.

## 2.0.0 · 2026-12-13

- 全账号共享规则、通知、语言和窗口设置。独立的 ChatBeaconDB 从默认配置开始。
- 纯文本与 Lua 模式切换，120 字符规则，运算符转义、重复检测、编辑保护、稳定优先级及组合高亮。
- 按有效规则注册监听，三种防刷屏策略，0–300 秒调节，保留行号去重、双名识别和频道缩写。
- 新增四语设置页、帮助、诊断命令、声音试听、通知窗口回退及独立图标。
- 安装目录为 ChatBeacon，主命令 /cb。可选依赖 Acamar。

Account-wide rules and preferences, literal and Lua matching, stable priorities, three cooldown modes, on-demand monitoring, multilingual settings, preview and diagnostics. Install in ChatBeacon and use /cb to get started.
