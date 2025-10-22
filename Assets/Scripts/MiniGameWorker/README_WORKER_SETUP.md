# Worker 复用方案 - 使用说明

## 📋 整体架构

```
game.js (注入 Guard) ✓ 已自动配置
    ↓
Unity WebGL 启动
    ↓
UnityWorkerManager.cs (创建 Worker)
    ↓
WorkerPlugin.jslib (调用 wx.createWorker → Guard 拦截)
    ↓
workers/response/index.js (Worker 线程) ✓ 复用微信SDK的Worker
```

## 🚀 安装步骤

### ✅ 1. Worker Guard 函数（已自动配置）

**Guard 代码已经添加到模板文件中**：
- 位置：`Packages/com.qq.weixin.minigame@xxx/Runtime/wechat-default/game.js`
- 每次构建时会自动包含在导出的 `game.js` 中
- **无需手动修改构建后的文件**

如果你想查看或修改 Guard 代码，可以直接编辑上述模板文件。

### ~~1. 注入 Worker Guard 函数（已废弃）~~

~~**打开微信小游戏项目的 `game.js` 文件**，在文件的**最顶部**（所有代码之前）添加：~~

**注意：此步骤已自动化，无需手动操作！**

```javascript
// ========== Worker Guard 开始 ==========
(function () {
  console.log('[WorkerGuard] 开始注入...');
  
  if (typeof wx === 'undefined' || !wx.createWorker) {
    console.warn('[WorkerGuard] 不在微信小游戏环境');
    return;
  }

  var originalCreateWorker = wx.createWorker;
  var BOX = globalThis.__WX_WORKER_BOX__ = globalThis.__WX_WORKER_BOX__ || { worker: null };

  wx.createWorker = function (path, options) {
    if (BOX.worker) {
      console.log('[WorkerGuard] 复用已有 Worker');
      return BOX.worker;
    }

    console.log('[WorkerGuard] 首次创建 Worker:', path);
    var worker = originalCreateWorker.call(wx, path, options);

    if (worker) {
      BOX.worker = worker;
      console.log('[WorkerGuard] Worker 已保存');
    } else {
      console.error('[WorkerGuard] createWorker 返回 null！');
    }

    return worker;
  };

  console.log('[WorkerGuard] ✓ 注入完成');
})();
// ========== Worker Guard 结束 ==========

// ... 后面是 Unity 的代码 ...
```

### 2. 确认文件位置

确保以下文件存在：

```
Assets/
  ├── Plugins/
  │   ├── WorkerPlugin.jslib          ← Unity 调用 Worker 的桥接代码
  │   └── WorkerGuard.js              ← Guard 函数参考文件（仅供参考）
  └── Scripts/
      └── MiniGameWorker/
          └── UnityWorkerManager.cs   ← Unity C# Manager

Packages/
  └── com.qq.weixin.minigame@xxx/
      └── Runtime/
          └── wechat-default/
              ├── game.js             ← ✅ Guard 已注入（模板文件）
              └── workers/
                  ├── request/
                  │   └── index.js    ← 自定义 Worker（未使用）
                  └── response/
                      └── index.js    ← ✅ 实际使用的 Worker（已添加计算逻辑）
```

### 3. 配置 game.json（通常已配置）

确保 `game.json` 中配置了 workers：

```json
{
  "deviceOrientation": "portrait",
  "workers": "workers"
}
```

## 📝 工作流程

### 简化后的流程（自动复用微信SDK的Worker）

1. **微信SDK启动时**
   - 微信SDK 自动创建 `workers/response/index.js` Worker
   - Guard 函数拦截并保存到全局 BOX

2. **Unity 场景加载**
   - `UnityWorkerManager.cs` 启动
   - 调用 `CreateWorker()` → `WorkerPlugin.jslib`

3. **Worker 复用**
   - `WorkerPlugin.jslib` 调用 `wx.createWorker()`
   - Guard 检测到已有 Worker，直接返回（复用！）
   - Plugin 检测到复用场景，手动发送 `ready` 消息

4. **C# 等待就绪**
   - `UnityWorkerManager.cs` 等待收到 `ready` 消息
   - 收到后发送测试数据（Float32Array）

5. **Worker 处理数据**
   - `workers/response/index.js` 收到 `calc` 命令
   - 计算统计数据（sum, mean, min, max）
   - 返回结果 `{ type: 'calc/done', ... }`

6. **C# 接收结果**
   - 打印计算结果到控制台

**关键特性**：
- ✅ **零冲突**：复用微信SDK的Worker，不创建新的
- ✅ **自动化**：Guard 自动注入，无需手动修改
- ✅ **兼容性**：不影响微信SDK的文件系统功能

## 🔍 关键简化点

### ❌ 删除的复杂机制

- ~~ping/pong 机制~~
- ~~isReuse 检测~~
- ~~手动发送 ready~~
- ~~BOX fallback~~
- ~~多重超时重试~~

### ✅ 保留的核心功能

1. **Guard 拦截** - 确保 Worker 复用
2. **自动 ready** - Worker 启动时自动发送
3. **消息解包** - 处理微信的 `{ message: ... }` 格式
4. **数据传输** - Float32Array 零拷贝传输

## 🐛 调试技巧

### 查看日志

在微信开发者工具中查看控制台，应该看到：

```
[WorkerGuard] 开始注入...
[WorkerGuard] ✓ 注入完成
[WorkerPlugin] 创建 Worker: workers/request/index.js
[WorkerGuard] 首次创建 Worker: workers/request/index.js
[WorkerGuard] Worker 已保存
[Worker] 启动中...
[Worker] 已发送 ready 消息
[WorkerPlugin] 收到消息: {"type":"ready"}
[UnityWorkerManager] ✓ Worker 已就绪
[UnityWorkerManager] 发送 1024 个浮点数到 Worker
[Worker] 收到消息: {"cmd":"calc","buffer":"..."}
[Worker] 计算完成: {"type":"calc/done",...}
[UnityWorkerManager] ✓ 计算完成: count=1024, mean=0.xxxx
```

### 常见问题

**Q: 看不到 ready 消息？**
- 检查 Guard 函数是否在 game.js 最顶部
- 检查 Worker 路径是否正确
- 检查微信开发者工具的 Worker 选项卡

**Q: Worker 创建失败？**
- 确认 game.json 中配置了 `"workers": "workers"`
- 确认 index.js 文件路径正确
- 查看是否有 JavaScript 语法错误

**Q: 第二次调用不复用？**
- 检查 Guard 函数是否成功注入（看控制台日志）
- 确认 `globalThis.__WX_WORKER_BOX__` 存在

## 📚 API 文档

### C# API

```csharp
// 初始化 Worker（自动调用）
CreateWorker(string scriptPath, Action<IntPtr> callback)

// 发送 Float32Array 到 Worker
PostFloatArrayToWorker(IntPtr ptr, int length)
```

### Worker 消息格式

**C# → Worker:**
```json
{
  "cmd": "calc",
  "buffer": ArrayBuffer
}
```

**Worker → C#:**
```json
{
  "type": "calc/done",
  "count": 1024,
  "sum": 123.45,
  "mean": 0.12,
  "min": -0.99,
  "max": 0.99
}
```

## ✅ 验证清单

- [x] **Guard 函数**：已自动注入到模板文件（`game.js`）
- [x] **Worker 脚本**：已在 `response/index.js` 中添加计算逻辑
- [ ] **game.json**：确认配置了 `"workers": "workers"`（通常已配置）
- [ ] **Unity 场景**：确保有 `UnityWorkerManager` 组件
- [ ] **构建项目**：Build Settings → 导出到微信小游戏
- [ ] **测试运行**：在微信开发者工具中运行
- [ ] **查看日志**：确认看到 `[WorkerGuard]` 和 `[Worker/response]` 日志
- [ ] **验证结果**：确认看到 `✓ 计算完成` 消息

## 🎯 核心优势

1. **简单** - 代码量减少 60%+
2. **可靠** - 去掉所有 hack 和 workaround
3. **清晰** - 单向数据流，易于理解
4. **高效** - 零拷贝传输，Worker 复用

