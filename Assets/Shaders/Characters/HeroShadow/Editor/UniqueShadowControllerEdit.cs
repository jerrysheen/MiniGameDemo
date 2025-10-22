#if UNITY_EDITOR
using System.Collections;
using System.Collections.Generic;
using UnityEditor;
using UnityEngine;

[CustomEditor(typeof(UniqueShadowController))]
public class UniqueShadowControllerEdit : Editor
{
    private UniqueShadowController _target { get { return target as UniqueShadowController; } }

    const string btnName = "TestShadow";

    private void OnEnable()
    {
    }

    public override void OnInspectorGUI()
    {
        base.OnInspectorGUI();

        if (GUILayout.Button("Update Caster"))
        {
            //Debug.Log("Test");
            _target.UpdateRenderer();
            _target.UpdateRendererParams();
        }

        if (RoleShadowFeature.IsUseingShadowController())
        {
            if (GUILayout.Button("Close Shadow"))
            {
                //Debug.Log("Test");
                RoleShadowFeature.UseShadowController(null);
            }
        }
        else
        {
            if (GUILayout.Button("Show Shadow"))
            {
                //Debug.Log("Test");
                RoleShadowFeature.UseShadowController(_target);
            }
        }

    }
}
#endif