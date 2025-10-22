using UnityEngine;

public class GameController : MonoBehaviour
{
    void Start()
    {
        // 简单丢一条消息给 worker
        var payload = "{\"cmd\":\"ping\",\"data\":123}";
        //FindObjectOfType<UnityWorkerManager>().Send(payload);
    }
}