mergeInto(LibraryManager.library, {
  CreateWorker: function (scriptPathPtr, callbackPtr) {
    if (typeof wx === 'undefined' || !wx.createWorker) { 
      console.error('[WorkerPlugin] 不在微信环境'); 
      return; 
    }
    
    var path = UTF8ToString(scriptPathPtr);
    console.log('[WorkerPlugin] 创建 Worker:', path);

    // C# 回调函数
    var callCSharp = Module.makeDynCall ? Module.makeDynCall('vi', callbackPtr)
                   : (Module.dynCall_vi ? function(ptr){ Module.dynCall_vi(callbackPtr, ptr); }
                   : null);
    
    if (!callCSharp) {
      console.error('[WorkerPlugin] 无法创建回调函数');
      return;
    }

    // 发送消息到 C# 的辅助函数
    function deliverToCS(jsObj) {
      console.log('[WorkerPlugin] deliverToCS 被调用, 内容:', JSON.stringify(jsObj));
      try {
        var jsonStr = JSON.stringify(jsObj);
        var len = lengthBytesUTF8(jsonStr) + 1;
        var ptr = _malloc(len);
        stringToUTF8(jsonStr, ptr, len);
        console.log('[WorkerPlugin] 准备调用 C# 回调...');
        callCSharp(ptr);
        console.log('[WorkerPlugin] C# 回调已调用');
        _free(ptr);
      } catch (e) {
        console.error('[WorkerPlugin] deliverToCS 失败:', e.message || e);
      }
    }

    try {
      // ★ 检查 Guard BOX 来判断是否是复用场景（更可靠）
      var isReuse = false;
      if (globalThis.__WX_WORKER_BOX__ && globalThis.__WX_WORKER_BOX__.worker) {
        // BOX 中有 worker，说明之前已经创建过了
        isReuse = true;
        console.log('[WorkerPlugin] 检测到 BOX 中有 Worker，这是复用场景');
      } else {
        console.log('[WorkerPlugin] BOX 中没有 Worker，这是首次创建');
      }
      
      // 调用 wx.createWorker（会被 guard 拦截并复用）
      var worker = wx.createWorker(path);
      
      if (!worker) {
        console.error('[WorkerPlugin] wx.createWorker 返回 null/undefined');
        return;
      }
      
      console.log('[WorkerPlugin] Worker 获取成功, 复用场景:', isReuse);

      // 保存到 Module
      Module._unityWorker = worker;

      // 监听 Worker 消息
      console.log('[WorkerPlugin] 开始设置 onMessage 监听器...');
      worker.onMessage(function (res) {
        console.log('[WorkerPlugin] onMessage 触发! res:', res);
        // 微信格式：{ message: { ... } }，需要解包
        var payload = (res && typeof res === 'object' && 'message' in res) ? res.message : res;
        console.log('[WorkerPlugin] 收到消息（解包后）:', JSON.stringify(payload));
        deliverToCS(payload);
      });
      console.log('[WorkerPlugin] onMessage 监听器已设置');
      
      // ★ 如果是复用场景，立即手动发送 ready（因为 Worker 早就启动完了）
      if (isReuse) {
        console.log('[WorkerPlugin] Worker 是复用的，立即手动发送 ready 消息');
        deliverToCS({ type: 'ready' });
        console.log('[WorkerPlugin] ready 消息已手动发送');
      } else {
        console.log('[WorkerPlugin] Worker 是新创建的，等待 Worker 自己发送 ready');
      }
      
      // 发送 Float32Array 的函数（数据拷贝版本，兼容旧版本微信）
      Module._postFloatArray = function (floatArray) {
        console.log('[WorkerPlugin] 发送 Float32Array, length:', floatArray.length);
        // 不使用 transfer，直接发送（会自动拷贝）
        worker.postMessage({ 
          cmd: 'calc', 
          buffer: floatArray.buffer 
        });
      };
      
      console.log('[WorkerPlugin] 初始化完成');
      
    } catch (e) {
      console.error('[WorkerPlugin] 初始化失败:', e.message || e);
    }
  },

  PostFloatArrayToWorker: function (ptr, length) {
    if (!Module._unityWorker || !Module._postFloatArray) { 
      console.warn('[WorkerPlugin] Worker 未就绪'); 
      return; 
    }
    
    // 从 Unity 内存复制数据
    var start = ptr >> 2;
    var view = HEAPF32.subarray(start, start + length);
    var arr = new Float32Array(length);
    arr.set(view);
    
    Module._postFloatArray(arr);
  }
});
