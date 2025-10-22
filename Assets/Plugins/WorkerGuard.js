// ========================================
// Worker Guard 函数
// ========================================
// 用途：拦截 wx.createWorker 调用，确保 Worker 复用
// 
// 使用方法：
// 1. 将此文件内容复制到微信小游戏项目的 game.js 文件的**最顶部**
// 2. 必须在 Unity 引擎加载之前执行，确保拦截所有 createWorker 调用
//
// 注意：
// - 微信小游戏的 Worker 本质上是单例
// - 第一次调用 wx.createWorker 会创建 Worker
// - 后续调用会直接返回已创建的 Worker 实例
// - 不需要手动调用 terminate()
// ========================================

(function () {
  console.log('[WorkerGuard] 开始注入...');
  
  // 检查微信环境
  if (typeof wx === 'undefined' || !wx.createWorker) {
    console.warn('[WorkerGuard] 不在微信小游戏环境，跳过注入');
    return;
  }

  // 保存原始函数
  var originalCreateWorker = wx.createWorker;
  
  // 创建全局存储盒子
  var BOX = globalThis.__WX_WORKER_BOX__ = globalThis.__WX_WORKER_BOX__ || { worker: null };
  
  console.log('[WorkerGuard] 原始函数类型:', typeof originalCreateWorker);

  // 替换 wx.createWorker
  wx.createWorker = function (path, options) {
    // 如果已经创建过 Worker，直接返回
    if (BOX.worker) {
      console.log('[WorkerGuard] 复用已有 Worker (path:', path, ')');
      return BOX.worker;
    }

    // 首次创建，调用原始函数
    console.log('[WorkerGuard] 首次创建 Worker (path:', path, ')');
    var worker = originalCreateWorker.call(wx, path, options);

    if (worker) {
      // 保存 Worker 实例
      BOX.worker = worker;
      console.log('[WorkerGuard] Worker 已保存到 BOX');
    } else {
      console.error('[WorkerGuard] 原始 createWorker 返回了 null/undefined！');
    }

    return worker;
  };

  console.log('[WorkerGuard] ✓ 注入完成，wx.createWorker 已被拦截');
})();

