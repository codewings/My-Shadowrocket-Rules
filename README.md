> 如需Clash版本 → [请点击此处](https://github.com/LingJingMaster/Clash-Rules)

> **本仓库为个人定制 Fork**：每 4 小时自动同步上游 [LingJingMaster/Shadowrocket-Rules](https://github.com/LingJingMaster/Shadowrocket-Rules) 与 [LingJingMaster/Clash-Rules](https://github.com/LingJingMaster/Clash-Rules) 并叠加 `custom/` 中的自定义规则，详见文末[「本 Fork 的定制机制」](#本-fork-的定制机制)。

---

# 小火箭 Shadowrocket Config

一份开箱即用的 小火箭 Shadowrocket 规则配置
- 支持前沿的苹果智能（Apple Intelligence）
- 在新规下的香港券商访问
- 导入后添加自己的节点或订阅即可使用

## 快速开始

1. 复制配置文件的 Raw 链接：
   `https://raw.githubusercontent.com/LingJingMaster/Shadowrocket-Rules/refs/heads/main/Shadowrocket.conf`
2. 打开 Shadowrocket → 配置 → 右上角 `+` → 粘贴链接 → 下载
3. 点击已下载的配置，设为使用中（✔️）
4. 首页添加你自己的节点或订阅
5. 连通性测试，选择可用节点连接

或者扫描二维码

<img width="200" height="200" alt="ctool-2026-02-26-17-13-16" src="https://github.com/user-attachments/assets/22f1b4f7-3265-493c-9e5a-2b662924ed2f" />

## 分流规则

| 优先级 | 服务 | 默认策略 |
|--------|------|----------|
| 1 | 🧱 DNS 防泄露（HTTPDNS） | REJECT |
| 2 | 📧 邮件服务（IMAP / POP3 / SMTP） | PROXY，可切换 DIRECT 或地区节点 |
| 3 | 🔍 谷歌服务（含 Gemini） | 日本节点，可手动切香港节点 |
| 4 | 🤖 AI 服务（ChatGPT、Claude、苹果智能等） | 美国节点 |
| 5 | 📹 油管视频（含 YouTube 翻译 API） | 节点选择 |
| 6 | 🔒 哔哩哔哩 | DIRECT |
| 7 | 🏠 私有网络 / 局域网 | DIRECT |
| 8 | 📲 电报消息 | 节点选择 |
| 9 | 🐱 代码托管（GitHub、GitLab、Atlassian） | 节点选择 |
| 10 | Ⓜ️ 微软服务 | 节点选择 |
| 11 | 🏦 汇丰香港（含 Reward+） | DIRECT |
| 12 | 🏦 其他香港银行 | DIRECT |
| 13 | 📈 券商服务（富途 / moomoo / 长桥 / 老虎 / 雪盈 / 盈透） | 香港节点 |
| 14 | 🍎 苹果推送 | 节点选择 |
| 15 | 🍏 苹果服务 | DIRECT |
| 16 | 🔒 国内服务 | DIRECT |
| 17 | 🌍 非中国（境外流量） | PROXY |
| 18 | GEOIP CN | DIRECT |
| 19 | 🐟 漏网之鱼（兜底） | PROXY |


## 默认策略

| 服务 | 默认策略 | 可选策略 |
|------|----------|----------|
| 🧱 DNS 防泄露 | REJECT | 节点选择、DIRECT |
| 📧 邮件服务 | PROXY | DIRECT、节点选择、日本节点、香港节点 |
| 🔍 谷歌服务 | 🇯🇵 日本节点 | 🇭🇰 香港节点、节点选择、PROXY、DIRECT |
| 🤖 AI 服务 | 🇺🇸 美国节点 | 节点选择、PROXY、DIRECT |
| 🍎 苹果推送 | 🚀 节点选择 | PROXY、DIRECT |
| 🍏 苹果服务 | DIRECT | 节点选择、PROXY |
| 🏦 汇丰香港 | DIRECT | 🇭🇰 香港节点、节点选择、PROXY |
| 🏦 香港银行 | DIRECT | 香港节点、节点选择、PROXY |
| 📈 券商服务 | 🇭🇰 香港节点 | DIRECT、节点选择、PROXY |
| 🌍 非中国 | PROXY | 节点选择、DIRECT、日本节点 |
| 🐟 漏网之鱼 | PROXY | 节点选择、DIRECT、日本节点 |







## 规则集来源

- [blackmatrix7/ios_rule_script](https://github.com/blackmatrix7/ios_rule_script) — 主要规则集
- [iab0x00/ProxyRules](https://github.com/iab0x00/ProxyRules) — AI 服务补充规则
- `Mail.list` 收录 Apple、Gmail、Outlook、Yahoo、Yandex 的邮件协议端点
- `Apple.list` 基于 blackmatrix7 Apple 规则，并配套加载 `Apple_Domain.list`，补充 iCloud Photos / Apple CDN 直连域名
- `HK_Broker.list` 补充富途 / moomoo / 长桥 / 老虎 / 雪盈 / 盈透 / TradeUP / Schwab 证券域名及交易 IP 段
- `HSBC_HK.list` 与 `HK_Banks_Direct.list` 收录香港银行网站及 App 服务域名

## Star History

[![Star History Chart](https://api.star-history.com/chart?repos=lingjingmaster/shadowrocket-rules&type=date&legend=top-left)](https://www.star-history.com/?repos=lingjingmaster%2Fshadowrocket-rules&type=date&legend=top-left)

## License

MIT

---

# 本 Fork 的定制机制

本仓库 = **双上游镜像 + 自定义叠加层**。GitHub Actions（`.github/workflows/sync-upstream.yml`）每 4 小时执行一次，也可在 Actions 页面手动 Run workflow；修改 `custom/` 后 push 会立即自动触发：

```
同步 Shadowrocket 上游（仓库根目录） → 同步 Clash 上游（clash/ 镜像）
  → 叠加 custom/ 中的自定义规则 → 有变化才提交推送
```

自己使用时请订阅本仓库的配置地址（**Clash 版需先配置机场订阅，见下文**）：

- Shadowrocket：`https://raw.githubusercontent.com/codewings/My-Shadowrocket-Rules/refs/heads/main/Shadowrocket.conf`
- Clash (Mihomo)：`https://raw.githubusercontent.com/codewings/My-Shadowrocket-Rules/refs/heads/main/clash/Clash.yaml`

## 如何添加自定义规则

所有个人改动只放在 `custom/` 目录（详见 [custom/README.md](custom/README.md)），**不要直接修改根目录的规则文件和 `clash/` 目录**——它们每次同步都会被上游版本强制覆盖。

**方式一：覆盖上游规则 → `custom/Shadowrocket.conf.rules`**

每行一条完整规则（含策略），会同时插入 `Shadowrocket.conf` 的 `[Rule]` 段顶部和
`clash/Clash.yaml` 的 `rules:` 段顶部，**优先级高于两个上游的所有规则**。Clash 侧会
做可移植性过滤：不兼容的规则类型（如 Shadowrocket 专属的 `RULE-SET,<url>`、`AND`
逻辑规则）和策略名不存在的行会跳过并在 CI 日志告警，其余规则两侧同时生效。

```
DOMAIN-SUFFIX,device-link.cindy.app,DIRECT
DOMAIN-KEYWORD,github,🚀 节点选择
```

**方式二：给规则集补充条目 → `custom/<名称>.list`**

与根目录 `.list` 同名的文件，内容会追加到该文件末尾。这些 `.list` 同时被 Shadowrocket
的 RULE-SET 和 Clash 的 rule-provider（text 格式）引用，**两侧一起生效**。注意这种方式
不保证覆盖：若同一域名命中了配置中更靠前的规则，先命中者获胜；需要"覆盖"语义时请用方式一。

**方式三：Clash 机场订阅 → `custom/clash-subscription-url.txt`**

Clash 上游配置中的节点订阅是占位符，把你的机场订阅链接填在该文件第一行，生成时会自动
注入 `clash/Clash.yaml` 的 `proxy-providers.subscription.url`。

## 工程设计决策

| 决策 | 理由 |
|------|------|
| **强制镜像同步而非 `git merge`** | 生成文件被提交为「上游内容 + 叠加层」，与上游存在双向差异；用 merge 会在上游改动与叠加内容重叠时（典型如在文件末尾追加规则）反复产生冲突。改为每次从上游强制 checkout 再重新叠加，生成文件永远是确定性产物，**零冲突** |
| **Clash 上游镜像到 `clash/` 子目录** | Clash 是另一个独立仓库而非 fork 父仓库，无法用 git 上游关系表达；镜像进子目录使一个 fork 同时服务两种客户端。根目录同步脚本将 `clash/` 列为保护路径防止误删，`clash/` 由独立的 `scripts/sync-clash-upstream.sh` 单独管理（含上游删文件的同步删除） |
| **上游 URL 重写为 Fork 地址** | 不重写的话客户端实际加载的仍是上游的规则文件，`custom/` 中的条目永远不会生效。Shadowrocket 的 `RULE-SET`/`update-url` 与 Clash 引用的 `.list` 改写到本仓库根目录，Clash 专属的 `rules/*.yaml` 改写到 `clash/` 镜像；第三方（blackmatrix7）URL 保持原样 |
| **Clash 规则可移植性过滤 + 策略校验** | 两侧规则语法高度相似但不完全一致；向 Clash 注入不认识的规则类型或策略名会导致 Mihomo **整份配置校验失败**。因此只放行 `DOMAIN`/`IP-CIDR`/`GEOIP` 等通用类型，且策略名必须在生成的 Clash 配置的策略组中存在（内置 `DIRECT`/`REJECT` 等始终放行），不合格的行跳过并告警 |
| **机场订阅经 `custom/` 注入** | `clash/` 是强制镜像，直接改会被下次同步抹掉；订阅链接属于个人数据，放 `custom/clash-subscription-url.txt` 由叠加脚本 sed 替换占位符 |
| **标记块 + 幂等脚本** | 叠加内容用 `BEGIN/END custom rules` 注释标记包裹；`scripts/apply-custom-rules.sh` 每次先剥离旧标记块再重新插入（含标记块前后空行），重复执行结果完全一致，不会累积重复规则 |
| **受保护路径** | `custom/`、`scripts/`、`.github/`、`README.md` 永不被上游覆盖；上游删除的文件会被同步删除，但由 `custom/*.list` 生成的根目录文件除外 |
| **规则插入在规则段最顶部** | 顶部位置提供无条件最高优先级，实现真正的"覆盖"语义；实现上也最简单——不依赖对上游规则结构的任何假设 |
| **无变化不提交** | 定时任务在两个上游都无更新且 `custom/` 无改动时产生空 diff，直接跳过提交，不污染历史；有变化时以 `chore(sync): Shadowrocket-Rules@<sha> + Clash-Rules@<sha> + apply custom rules` 单提交记录每次同步 |
| **本地可复现** | 同步与叠加都是纯 bash 脚本（`scripts/sync-upstream.sh`、`scripts/sync-clash-upstream.sh`、`scripts/apply-custom-rules.sh`），可在本地 clone 中以与 CI 完全相同的方式执行和验证；脚本兼容 BSD/Linux（macOS 本地与 CI 行为一致） |
