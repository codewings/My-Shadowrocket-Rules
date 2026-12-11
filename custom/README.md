# 自定义规则目录

这个目录存放你自己的规则与个性化配置，**与上游完全解耦**，同步时永远不会被上游覆盖。

GitHub Actions 每 4 小时自动执行一次（也可在 Actions 页面手动 Run workflow；
修改本目录后 push 会立即自动触发）：
同步上游 → 再把这里的配置叠加到生成的规则文件上。

## 配置项一览

| 文件 | 作用 |
|------|------|
| `Shadowrocket.conf.rules` | 完整规则行，同时插入 `Shadowrocket.conf` 的 `[Rule]` 段顶部和 `Rules-flat.list` 最顶部 |
| `<名称>.list` | 追加到根目录同名规则集 |

## 规则写法

`Shadowrocket.conf.rules` 每行一条完整规则，两侧通用：

```
DOMAIN-SUFFIX,example.com,DIRECT
DOMAIN-KEYWORD,github,🚀 节点选择
```

生成 `Rules-flat.list` 时，规则中的策略组名会按映射表压缩为三策略：
国内/私有/苹果/银行类 → `DIRECT`，防泄露类 → `REJECT`，其余 → `PROXY`。
文件中所有 `RULE-SET` / `DOMAIN-SET` 引用都会被原地展开（本仓库的读本地文件，
第三方的联网下载），因此是自包含的；`custom/*.list` 追加的条目会一并展开进去。

## 注意事项

- **不要直接修改根目录的生成文件**（`AI.list`、`Shadowrocket.conf`、`Rules-flat.list` 等），
  它们会在下次同步时被重新生成；所有改动请放在 `custom/` 里。
- 同步时上游的 RULE-SET / update-url 会被自动改写为本仓库地址，
  自定义条目才能真正生效。
- 受保护不被上游覆盖的路径：`custom/`、`scripts/`、`.github/`、`README.md`、`Rules-flat.list`。
