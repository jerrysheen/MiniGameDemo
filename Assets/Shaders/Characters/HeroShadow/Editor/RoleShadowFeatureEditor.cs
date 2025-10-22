#if UNITY_EDITOR
using System.Collections;
using System.Collections.Generic;
using UnityEditor;
using UnityEngine;

[CustomEditor(typeof(RoleShadowFeature))]
public class RoleShadowFeatureEditor : Editor
{
    private RoleShadowFeature _target { get { return target as RoleShadowFeature; } }

    public override void OnInspectorGUI()
    {
        base.OnInspectorGUI();

        switch (_target._settings.MapSize)
        {
            case RoleShadowFeature.Settings.SizeEnum.s1024:
                {
                    _target._settings.shadowmapsize = new Vector2Int(1024, 1024);
                }
                break;
            case RoleShadowFeature.Settings.SizeEnum.s2048:
                {
                    _target._settings.shadowmapsize = new Vector2Int(2048, 2048);
                }

                break;
            case RoleShadowFeature.Settings.SizeEnum.s4096:
                {
                    _target._settings.shadowmapsize = new Vector2Int(4096, 4096);
                }

                break;
            case RoleShadowFeature.Settings.SizeEnum.s8192:
                {
                    _target._settings.shadowmapsize = new Vector2Int(8192, 8192);
                }

                break;
        }

        var num = _target._settings.numCascade;
        if (num == 1)
        {
            _target._settings.shadowmapResolutionX = _target._settings.shadowmapsize.x;
            _target._settings.shadowmapResolutionY = _target._settings.shadowmapsize.y;
        }
        else 
        {
            _target._settings.shadowmapResolutionX = _target._settings.shadowmapsize.x / 2;
            _target._settings.shadowmapResolutionY = _target._settings.shadowmapsize.y;
        }

    }
}
#endif