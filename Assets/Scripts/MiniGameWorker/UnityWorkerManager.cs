using System;
using System.Collections;
using System.Runtime.InteropServices;
using UnityEngine;

public class UnityWorkerManager : MonoBehaviour
{
#if UNITY_WEBGL && !UNITY_EDITOR
    [DllImport("__Internal")] static extern void CreateWorker(string scriptPath, Action<IntPtr> callback);
    [DllImport("__Internal")] static extern void PostFloatArrayToWorker(IntPtr ptr, int length);
#else
    static void CreateWorker(string path, Action<IntPtr> cb) { Debug.Log("[Stub] CreateWorker"); }
    static void PostFloatArrayToWorker(IntPtr ptr, int length) { Debug.Log("[Stub] PostFloatArray"); }
#endif

    [Serializable]
    class WorkerMessage
    {
        public string type;
        public int count;
        public double sum, mean, min, max;
    }

    private static bool _workerStarted;
    private static bool _workerReady;

    [Header("Worker 入口文件路径（相对于 game.json 的 workers 目录）")]
    [Tooltip("注意：由于 Guard 复用机制，实际使用的是微信SDK已创建的 response Worker")]
    public string workerEntryPath = "workers/response/index.js";

    [Header("等待 Worker 就绪的超时时间（秒）")]
    public float readyTimeout = 5f;

    void Start()
    {
#if UNITY_WEBGL && !UNITY_EDITOR
        if (!_workerStarted)
        {
            Debug.Log("[UnityWorkerManager] 初始化 Worker...");
            CreateWorker(workerEntryPath, OnWorkerMessage);
            _workerStarted = true;
        }
        StartCoroutine(WaitAndSendData());
#else
        Debug.Log("[UnityWorkerManager] 编辑器模式，跳过 Worker 初始化");
#endif
    }

    [AOT.MonoPInvokeCallback(typeof(Action<IntPtr>))]
    static void OnWorkerMessage(IntPtr ptr)
    {
        var json = Marshal.PtrToStringUTF8(ptr);
        Debug.Log($"[UnityWorkerManager] 收到消息: {json}");

        try
        {
            var msg = JsonUtility.FromJson<WorkerMessage>(json);
            if (msg == null) return;

            if (msg.type == "ready")
            {
                Debug.Log("[UnityWorkerManager] ✓ Worker 已就绪");
                _workerReady = true;
            }
            else if (msg.type == "calc/done")
            {
                Debug.Log($"[UnityWorkerManager] ✓ 计算完成: count={msg.count}, mean={msg.mean:F4}, min={msg.min:F4}, max={msg.max:F4}");
            }
        }
        catch (Exception e)
        {
            Debug.LogError($"[UnityWorkerManager] 解析消息失败: {e.Message}");
        }
    }

#if UNITY_WEBGL && !UNITY_EDITOR
    IEnumerator WaitAndSendData()
    {
        Debug.Log("[UnityWorkerManager] 等待 Worker 就绪...");
        
        // 等待 worker 发送 ready 消息
        float startTime = Time.realtimeSinceStartup;
        while (!_workerReady && Time.realtimeSinceStartup - startTime < readyTimeout)
        {
            yield return null;
        }

        if (!_workerReady)
        {
            Debug.LogError($"[UnityWorkerManager] Worker 在 {readyTimeout} 秒内未就绪");
            yield break;
        }

        Debug.Log("[UnityWorkerManager] 准备发送测试数据...");
        
        // 创建测试数据
        var data = new float[1024];
        for (int i = 0; i < data.Length; i++)
        {
            data[i] = Mathf.Sin(i * 0.01f);
        }

        // 发送到 Worker
        var handle = GCHandle.Alloc(data, GCHandleType.Pinned);
        try
        {
            Debug.Log($"[UnityWorkerManager] 发送 {data.Length} 个浮点数到 Worker");
            PostFloatArrayToWorker(handle.AddrOfPinnedObject(), data.Length);
        }
        finally
        {
            handle.Free();
        }
    }
#endif
}
