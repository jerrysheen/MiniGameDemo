using System;
using System.Collections;
using System.Collections.Generic;
using UnityEngine;

public class ObjectAABB
{
    public Vector3[] m_Corners;

    public Vector3 m_Min;
    public Vector3 m_Max;
    public Vector3 m_Size;
    public Vector3 m_Center;

    public Bounds m_CacheBounds;

    public Vector4 WorldSphere {
        get {
            //var r = Vector3.Distance(m_Center, m_Corners[0]);
            //var r = Vector3.Distance(m_Center, m_Max);
            //return new Vector4(m_Center.x, m_Center.y, m_Center.z, r);

            var r = Vector3.Distance(m_CacheBounds.center, m_CacheBounds.max); 
            return new Vector4(m_CacheBounds.center.x, m_CacheBounds.center.y, m_CacheBounds.center.z, r);
        }
    }

    public ObjectAABB()
    {
        m_Corners = new Vector3[8];
        m_Min = Vector3.zero;
        m_Max = Vector3.zero;
        m_Size = Vector3.zero;
        m_Center = Vector3.zero;
    }

    public void UpdateAABB(Bounds bounds)
    {
        if (bounds != null)
        {
            m_Min = bounds.min;
            m_Size = bounds.size;
            m_Max = bounds.max;
            m_Center = bounds.center;
            ShadowUtilties.GetObjectAABB(bounds,ref m_Corners);

            m_CacheBounds = bounds;
        }
    }
 

    public void TransformLightSpace(Light light)
    {
        ShadowUtilties.TransformTOLightSpace(light,ref m_Corners,out m_Min,out m_Max,out m_Size);
        var c=new Vector3(m_Min.x+m_Size.x/2,m_Min.y+m_Size.y/2,m_Min.z);
        m_Center = light.transform.TransformPoint(c);

    }
}