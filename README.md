# k-frontend-dom

K1341 · 浏览器文档绑定 · **实验性实现** · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

仅连接可信、隔离的本机单页 Chromium 测试进程，CDP 查询、替换、聚焦、文字输入、属性更新与节点移除。一个活动监听，属性事件合并为一次待处理任务，发请求时处理事件。WebSocket 仅支持小于 64 KiB 的未分片文本，不校验服务端 Accept 值，不用于不可信端点。端到端需在 PATH 提供 chrome-headless-shell 或将 K_HEADLESS 设为其路径，使用 Chrome for Testing 149.0.7827.55 复核。

## 使用与验证

在消费项目运行 `k add kense-labs/k-frontend-dom` 和 `k lock`，然后在源码中使用 `import frontend_dom;`。

[实现](frontend_dom.k) · [端到端示例](tests/e2e.k) · [验证记录与反例](verification/README.md)

~~~sh
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
~~~

初始、卸载、重挂三种状态，三种排队时机、任务和消费票号各 0–3。检查旧任务丢弃、状态隔离和不重复交付。浏览器实际 DOM 事件和相邻元素保留仅由端到端覆盖。

[设计](DESIGN.md)、[接口草案](API.md)和[验收规划](ACCEPTANCE.md)保留立项时的约定。已验证边界以当前证据为准。
