# k-frontend-dom

K1341 · 浏览器文档绑定 · **v0.2.0** · K `>=0.8.5` · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

仅连接可信、隔离的本机单页 Chromium 测试进程，CDP 查询、替换、聚焦、文字输入、属性更新与节点移除。一个活动监听，属性事件合并为一次待处理任务，发请求时处理事件。WebSocket 仅支持小于 64 KiB 的未分片文本，不校验服务端 Accept 值，不用于不可信端点。端到端需在 PATH 提供 chrome-headless-shell 或将 K_HEADLESS 设为其路径，使用 Chrome for Testing 149.0.7827.55 复核。

## 架构与安装

根门面 [`frontend_dom.k`](frontend_dom.k) 暴露公开类型与 API，核心实现隔离在 [`internal/`](internal/) 目录。

在消费项目运行以下命令安装并锁定兼容版本，随后在源码中 `import frontend_dom;`：

```sh
k add kense-labs/k-frontend-dom --version "^0.2.0"
k lock
k audit
```

## 本地验证与版本演进

[实现](frontend_dom.k) · [端到端测试](tests/e2e.k) · [形式化验证与反例](verification/README.md) · [变更日志](CHANGELOG.md)

```sh
k task ci
# 或分步执行：
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
k publish --dry-run
```

验证域：初始、卸载、重挂三种状态，三种排队时机、任务和消费票号各 0–3。检查旧任务丢弃、状态隔离和不重复交付。浏览器实际 DOM 事件和相邻元素保留仅由端到端覆盖。

[设计](DESIGN.md)、[接口草案](API.md)与[验收规划](ACCEPTANCE.md)保留立项约定；版本演进遵循 [SemVer 2.0.0](https://github.com/kense-labs/kense/blob/main/ecosystem/VERSIONING.md)。
