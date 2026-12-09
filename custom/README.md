# 自定义规则目录

这个目录存放你自己的规则与个性化配置，**与上游完全解耦**，同步时永远不会被上游覆盖。

GitHub Actions 每 4 小时自动执行一次（也可在 Actions 页面手动 Run workflow；
修改本目录后 push 会立即自动触发）：
同步两个上游（Shadowrocket + Clash）→ 再把这里的配置叠加到生成的规则文件上。

## 配置项一览

| 文件 | 作用 |
|------|------|
| `Shadowrocket.conf.rules` | 完整规则行，同时插入 **Shadowrocket** 的 `[Rule]` 段顶部和 **Clash** 的 `rules:` 段顶部 |
| `<名称>.list` | 追加到根目录同名规则集（Shadowrocket 与 Clash 共用这些 `.list`，两边都会生效） |
| `clash-subscription-url.txt` | 你的 Clash 机场订阅链接（第一行非注释内容），注入 `clash/Clash.yaml` 的 proxy-provider |

## 规则写法

`Shadowrocket.conf.rules` 每行一条完整规则，两侧通用：

```
DOMAIN-SUFFIX,example.com,DIRECT
DOMAIN-KEYWORD,github,🚀 节点选择
```

**Clash 侧的可移植性过滤**：两个上游的规则语法高度相似，但并非完全一致。脚本会自动
把可移植的规则类型（`DOMAIN` / `DOMAIN-SUFFIX` / `DOMAIN-KEYWORD` / `IP-CIDR` /
`IP-CIDR6` / `GEOIP` / `IP-ASN`）同步到 Clash，并校验策略名（内置 `DIRECT`/`REJECT`
等或 Clash 配置中实际存在的策略组）。不兼容的行（如 Shadowrocket 专属的
`RULE-SET,<url>`、`AND,((PROTOCOL,...))` 写法）**只在 Shadowrocket 侧生效**，
Clash 侧会跳过并在 CI 日志中输出告警。

## 注意事项

- **不要直接修改根目录的规则文件**（`AI.list`、`Shadowrocket.conf`、`clash/` 等），
  它们会在下次同步时被上游版本强制覆盖；所有改动请放在 `custom/` 里。
- 同步时两个上游仓库的 RULE-SET / rule-provider / update-url 会被自动改写为本仓库
  地址（`.list` → 根目录，`rules/*.yaml` → `clash/` 镜像），自定义条目才能真正生效。
- Clash 机场订阅：编辑 `clash-subscription-url.txt`，第一行非注释内容填你的订阅链接
  （不要包含竖线 `|`）。不填则生成的配置保留上游占位符，无法直接使用。
- 受保护不被上游覆盖的路径：`custom/`、`scripts/`、`.github/`、`README.md`
  （`clash/` 不受保护，但它由 Clash 上游镜像脚本单独管理）。
