using System;
using System.Collections.Generic;
using UnityEngine;

public class MainThreadDispatcher : MonoBehaviour
{
    private static readonly Queue<Action> _queue = new Queue<Action>();
    private static MainThreadDispatcher _inst;

    [RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.BeforeSceneLoad)]
    private static void Init()
    {
        if (_inst) return;
        var go = new GameObject("[MainThreadDispatcher]");
        _inst = go.AddComponent<MainThreadDispatcher>();
        GameObject.DontDestroyOnLoad(go);
    }

    public static void ExecuteOnMainThread(Action a)
    {
        if (a == null) return;
        lock (_queue) { _queue.Enqueue(a); }
    }

    private void Update()
    {
        // 简单派发
        lock (_queue)
        {
            while (_queue.Count > 0)
            {
                try { _queue.Dequeue()?.Invoke(); }
                catch (Exception e) { Debug.LogError(e); }
            }
        }
    }
}