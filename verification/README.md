# 有限域契约验证

- 实现提交 `e173c0c0840913b24c40f164eed989c0050dc305`，工具 `k v0.4.1-65-gaa152f5 (runtime ad0b647c1a57)`
- [端到端程序](../tests/e2e.k) 通过。验证范围为仅连接可信、隔离的本机单页 Chromium 测试进程，CDP 查询、替换、聚焦、文字输入、属性更新与节点移除。一个活动监听，属性事件合并为一次待处理任务，发请求时处理事件。WebSocket 仅支持小于 64 KiB 的未分片文本，不校验服务端 Accept 值，不用于不可信端点。端到端需在 PATH 提供 chrome-headless-shell 或将 K_HEADLESS 设为其路径，使用 Chrome for Testing 149.0.7827.55 复核。
- [独立判据及枚举](model.k) 生成 144 个观察值，期望为真的有 6 个，为假的有 138 个。
- 输入边界为初始、卸载、重挂三种状态，三种排队时机、任务和消费票号各 0–3。检查旧任务丢弃、状态隔离和不重复交付。浏览器实际 DOM 事件和相邻元素保留仅由端到端覆盖。
- 契约文件 SHA-256 为 `a5e8ad4243b78badcd9e159aa1b15b356afb7d160b0fececa361e452d827c2c5`。

## 结果

```text
states: 287 generated, 144 distinct, 0 left on queue, depth 2
actions (times enabled): Done=143 Evaluate=143
VERDICT: PASS
states: 289 generated, 145 distinct, 0 left on queue, depth 2
actions (times enabled): Done=144 Evaluate=144
VERDICT: PASS
```

TLC 穷举前 N−1 和全部 N 个观察值。每个编号由 K 测试程序的循环确定。每行包含编号、独立预期、实际判定与后置条件。模型校验判定相符且后置条件成立。检查对象是实际 K 代码在有限域内的结果表，不覆盖未枚举输入、真实并发交错、编译器正确性或外部服务行为。

## 反例

在临时副本把 `b.node = 0; b.pending = false;` 改为 `b.node = 0; b.pending = true;` 后，第 48 号观察值出现反例。预期 0，实际 0，后置条件 0。模型中反转 Observed 判断也触发 ContractHolds 违规。原始源码未被更改。

## 复核

运行 `k run tests/e2e.k` 和 `k run verification/model.k`。正式复核使用 kense 主仓库的 [验证脚本](https://github.com/kense-labs/kense/blob/main/ecosystem/verify.py) 和 dmoka/skills 的 model-check-design 工具。
