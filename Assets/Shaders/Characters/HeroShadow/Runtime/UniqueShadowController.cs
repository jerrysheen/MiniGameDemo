using System.Collections.Generic;
using System.Linq;
using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.Rendering.Universal;


[ExecuteAlways]
public class UniqueShadowController : MonoBehaviour
{
    public bool Debug = false;
    const string ShadowCameraName = "UniqueShadowCamera";
    const string ShadowBodyCameraName = "UniqueBodyShadowCamera";
    [HideInInspector]
    public Camera shadowCamera;
    [HideInInspector]
    public Camera shadowBodyCamera;
    private Bounds _headBounds;
    private Bounds _bodyBounds;
    private List<Renderer> _headrenders = new List<Renderer>();
    private List<Renderer> _renders = new List<Renderer>();

    private List<Renderer> _activeHeadRender = new List<Renderer>();
    private List<Renderer> _activeRender = new List<Renderer>();

    public float offset = 0.5f;
    //[HideInInspector]
    public Light m_Light;

    public LayerMask mask;

    public GameObject avatarRoot;

    ObjectAABB m_ObjectAABB;
    ObjectAABB m_BodyObjectAABB;

    public string HeadTag = "Head";
    public string BodyTag = "Body";

    private ShadowCastingMode shadowCastingMode;

    void OnEnable()
    {
        EnableShadow();
        #if UNITY_EDITOR
        UpdateRenderer();
        #endif
    }

    void OnDisable()
    {
        DiableShadow();
        _renders.Clear();
        _headrenders.Clear();
        _activeRender.Clear();
        _activeHeadRender.Clear();
        #if UNITY_EDITOR
        shadowCamera = null;
        shadowBodyCamera = null;
        #endif
    }
    
    public void UpdateRenderer()
    {
        if(!isActiveAndEnabled)
            return;
        
        EnableShadow();
        if(m_Light == null)
        {
            var lights = Light.GetLights( LightType.Directional, 0);
            if(lights != null && lights.Length > 0)
            {
                m_Light = lights[0];
            }
        }
        GetRenderers();
        m_ObjectAABB = new ObjectAABB();
        m_BodyObjectAABB = new ObjectAABB();

        CheckCamera();
    }
    //----------------------------------------------------------------------
    private void EnableShadow()
    {
        RoleShadowFeature.UseShadowController(this);
    }

    private void DiableShadow()
    {
        RoleShadowFeature.UnuseShadowController(this);
    }
    //----------------------------------------------------------------------
    void CheckCamera()
    {
        if (shadowCamera == null)
        {
            var childobj = this.gameObject.transform.Find(ShadowCameraName);
            if (childobj != null && childobj.GetComponent<Camera>() != null)
            {
                shadowCamera = childobj.GetComponent<Camera>();
                //shadowCamera.gameObject.hideFlags = HideFlags.HideInHierarchy;

                shadowCamera.cullingMask = mask;
                shadowCamera.depth = -3;

                //shadowCamera.rect = new Rect(0, 0.25f, 0.25f, 0.25f);
            }
            else
            {
                shadowCamera = new GameObject(ShadowCameraName).AddComponent<Camera>();
                //shadowCamera.gameObject.hideFlags = HideFlags.HideInHierarchy;
                //shadowCamera.GetComponent<CameraData>()
                shadowCamera.transform.parent = this.transform;

                shadowCamera.cullingMask = mask;
                shadowCamera.depth = -3;
                
                UniversalAdditionalCameraData thisCamData = shadowCamera.GetUniversalAdditionalCameraData();
                if (thisCamData != null) thisCamData.SetRenderer(0);

                //shadowCamera.rect = new Rect(0, 0.25f, 0.25f, 0.25f);
            }

            shadowCamera.enabled = false;
        }

        shadowCamera.cullingMask = mask;

        if(shadowBodyCamera == null)
        {
            var childobj = this.gameObject.transform.Find(ShadowBodyCameraName);
            if (childobj != null && childobj.GetComponent<Camera>() != null)
            {
                shadowBodyCamera = childobj.GetComponent<Camera>();
                //shadowCamera.gameObject.hideFlags = HideFlags.HideInHierarchy;

                shadowBodyCamera.cullingMask = mask;
                shadowBodyCamera.depth = -3;

                //shadowCamera.rect = new Rect(0, 0.25f, 0.25f, 0.25f);
            }
            else
            {
                shadowBodyCamera = new GameObject(ShadowBodyCameraName).AddComponent<Camera>();
                //shadowCamera.gameObject.hideFlags = HideFlags.HideInHierarchy;
                //shadowCamera.GetComponent<CameraData>()
                shadowBodyCamera.transform.parent = this.transform;

                shadowBodyCamera.cullingMask = mask;
                shadowBodyCamera.depth = -3;
                
                UniversalAdditionalCameraData thisCamData = shadowBodyCamera.GetUniversalAdditionalCameraData();
                if (thisCamData != null) thisCamData.SetRenderer(0);

                //shadowCamera.rect = new Rect(0, 0.25f, 0.25f, 0.25f);
            }

            shadowBodyCamera.enabled = false;
        }

        shadowBodyCamera.cullingMask = mask;
    }
    //----------------------------------------------------------------------
    private void UpdateHeadCamera()
    {
        CheckCamera();
        
        m_ObjectAABB.UpdateAABB(_headBounds);
        m_ObjectAABB.TransformLightSpace(m_Light);

        shadowCamera.orthographic = true;
        shadowCamera.transform.forward = m_Light.transform.forward;
        if(!Debug)
            shadowCamera.nearClipPlane = 0.001f;
        shadowCamera.backgroundColor = Color.black;

        shadowCamera.orthographic = true;
        shadowCamera.transform.position = m_ObjectAABB.m_Center;
        shadowCamera.aspect = m_ObjectAABB.m_Size.x / m_ObjectAABB.m_Size.y;
        shadowCamera.orthographicSize = m_ObjectAABB.m_Size.y * 0.5f;
        //shadowCamera.rect = new Rect(0f, 0, 0.5f, 1);
        //offset
        shadowCamera.transform.position -= shadowCamera.transform.forward * offset;
        if (!Debug)
            shadowCamera.farClipPlane = m_ObjectAABB.m_Max.z - m_ObjectAABB.m_Min.z + offset;
    }

    private void UpdateBodyCamera()
    {
        CheckCamera();

        m_BodyObjectAABB.UpdateAABB(_bodyBounds);
        m_BodyObjectAABB.TransformLightSpace(m_Light);

        shadowBodyCamera.orthographic = true;
        shadowBodyCamera.transform.forward = m_Light.transform.forward;
        if (!Debug)
            shadowBodyCamera.nearClipPlane = 0.003f;
        shadowBodyCamera.backgroundColor = Color.white;

        shadowBodyCamera.orthographic = true;
        shadowBodyCamera.transform.position = m_BodyObjectAABB.m_Center;
        shadowBodyCamera.aspect = m_BodyObjectAABB.m_Size.x / m_BodyObjectAABB.m_Size.y;
        shadowBodyCamera.orthographicSize = m_ObjectAABB.m_Size.y * 0.5f;
        //shadowCamera.rect = new Rect(0f, 0, 0.5f, 1);
        //offset
        shadowBodyCamera.transform.position -= shadowBodyCamera.transform.forward * offset;
        if (!Debug)
            shadowBodyCamera.farClipPlane = m_BodyObjectAABB.m_Max.z - m_BodyObjectAABB.m_Min.z + offset;
    }
    //----------------------------------------------------------------------
    void GetRenderers()
    {
        if (avatarRoot == null)
        {
            avatarRoot = this.gameObject;
        }
        var renders = avatarRoot.GetComponentsInChildren<Renderer>().ToList();

        _headrenders = new List<Renderer>();
        _renders = new List<Renderer>();
        foreach(var r in renders)
        {
            if(r.gameObject.CompareTag(HeadTag))
            {
                _headrenders.Add(r);
            }
            else if(r.gameObject.CompareTag(BodyTag))
            {
                _renders.Add(r);
            }

        }
    }

    bool CheckRenderer()
    {
        _activeRender.Clear();
        foreach (var r in _renders)
        {
            if(r && r.gameObject is { activeSelf: true, activeInHierarchy: true })
            {
                _activeRender.Add(r);
            }
        }

        if(_activeRender.Count > 0)
        {
            return true;
        }

        return false;
    }

    public void UpdateRendererParams()
    {
        if(_activeRender == null)
        {
            return;
        }
        string passname = "ShadowCaster";
        foreach (var r in _activeRender)
        {
            bool bEnable = r.material.GetShaderPassEnabled(passname);

            if (r.shadowCastingMode != ShadowCastingMode.Off)
            {
                if(bEnable == false)
                {
                    r.material.SetShaderPassEnabled(passname, true);
                }

            }
            else if(bEnable == true)
            {
                r.material.SetShaderPassEnabled(passname, false);
            }
        }

        if(_activeHeadRender == null)
        {
            return;
        }
        foreach (var r in _activeHeadRender)
        {
            bool bEnable = r.material.GetShaderPassEnabled(passname);

            if (r.shadowCastingMode != ShadowCastingMode.Off)
            {
                if (bEnable == false)
                {
                    r.material.SetShaderPassEnabled(passname, true);
                }

            }
            else if (bEnable == true)
            {
                r.material.SetShaderPassEnabled(passname, false);
            }
        }
    }

    bool CheckHeadRenderer()
    {
        _activeHeadRender.Clear();
        foreach (var r in _headrenders)
        {
            if (r && r.gameObject is { activeSelf: true, activeInHierarchy: true })
            {
                _activeHeadRender.Add(r);
            }
        }

        if (_activeHeadRender.Count > 0)
        {
            return true;
        }

        return false;
    }

    public bool UseBoxCollider = false;

    public bool UpdateHead()
    {
        if (!UpdateHeadBound())
        {
            return false;
        }

        UpdateHeadCamera();

        return true;
    }
    private bool UpdateHeadBound()
    {
        if (!CheckHeadRenderer())
        {
            return false;
        }

        if(UseBoxCollider)
        {
            int count = 0;
            var b = _activeHeadRender[0].gameObject.GetComponent<BoxCollider>();
            if(b != null)
            {
                count++;
                _headBounds = b.bounds;
            }
            foreach (var r in _activeHeadRender)
            {
                b = r.gameObject.GetComponent<BoxCollider>();
                if(b != null)
                {
                    count++;
                    _headBounds.Encapsulate(b.bounds);
                }
            }
            if(count == 0)
            {
                var bou = _activeHeadRender[0].bounds;
                foreach (var r in _activeHeadRender)
                {
                    bou = new Bounds(r.bounds.center, r.transform.rotation * r.bounds.size);
                    _headBounds.Encapsulate(bou);
                }
            }
        }
        else
        {
            var b = _activeHeadRender[0].bounds;
            _headBounds = b;
            foreach (var r in _activeHeadRender)
            {
                b = new Bounds(r.bounds.center, r.transform.rotation * r.bounds.size);
                _headBounds.Encapsulate(b);
            }
        }

        if (_headBounds.extents.x <= 0 || _headBounds.extents.y <= 0 || _headBounds.extents.z <= 0)
        {
            return false;
        }
        
        return true;
    }
    public bool UpdateBody()
    {
        if(!UpdateBodyBound())
        {
            return false;
        }

        UpdateBodyCamera();

        return true;
    }

    private bool UpdateBodyBound()
    {
        if (!CheckRenderer())
        {
            return false;
        }

        if (UseBoxCollider)
        {
            int countFindCollider = 0;
            var b = _activeRender[0].gameObject.GetComponent<BoxCollider>();
            if(b != null)
            {
                countFindCollider++;
                _bodyBounds = b.bounds;
            }
            foreach (var r in _activeRender)
            {
                b = r.gameObject.GetComponent<BoxCollider>();
                if(b != null)
                {
                    countFindCollider++;
                    _bodyBounds.Encapsulate(b.bounds);
                }                
            }
            if(countFindCollider == 0)
            {
                var bou = _activeRender[0].bounds;
                bou = new Bounds(_activeRender[0].bounds.center, _activeRender[0].bounds.size);
                _bodyBounds = bou;

                foreach (var r in _activeRender)
                {
                    bou = new Bounds(r.bounds.center, r.bounds.size);
                    _bodyBounds.Encapsulate(bou);
                }
            }
        }
        else
        {
            var b = _activeRender[0].bounds;
            _bodyBounds = b;

            foreach (var r in _activeRender)
            {
                _bodyBounds.Encapsulate(new Bounds(r.bounds.center, r.transform.rotation * r.bounds.size));
            }
        }

        if (_bodyBounds.extents.x <= 0 || _bodyBounds.extents.y <= 0 || _bodyBounds.extents.z <= 0)
        {
            return false;
        }
        
        return true;
    }
    //----------------------------------------------------------------------
    public Vector4 GetHeadBoundingSphere()
    {
        return m_ObjectAABB.WorldSphere;
    }

    public Vector4 GetBodyBoundingSphere()
    {
        return m_BodyObjectAABB.WorldSphere;
    }
}