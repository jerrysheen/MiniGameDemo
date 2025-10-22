using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using UnityEngine;
using UnityEngine.Rendering.Universal;

public class ShadowCameraManager
{
    static ShadowCameraManager _instance;

    //List<Camera> _cameraList;
    List<UniqueShadowController> _cameraList;

    public List<UniqueShadowController> CameraList {
        get {
            return _cameraList;
        }
    }

    static public ShadowCameraManager Instance {
        get {
            if(_instance == null)
            {
                _instance = new ShadowCameraManager();
            }

            return _instance;
        }
    }

    public ShadowCameraManager()
    {
        _cameraList = new List<UniqueShadowController>();
    }

    public void AddCamera(UniqueShadowController cam)
    {
        foreach(var camdata in _cameraList)
        {
            if(camdata == cam)
            {
                return;
            }
        }

        _cameraList.Add(cam);
    }

    public void RemoveCamera(UniqueShadowController cam)
    {
        for(int i=0;i< _cameraList.Count; ++i)
        {
            if (_cameraList[i] == cam)
            {
                _cameraList.RemoveAt(i);
                return;
            }
        }
    }


}
