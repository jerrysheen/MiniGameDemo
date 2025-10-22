using System.Collections.Generic;
using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.Rendering.Universal;

public class RoleShadowFeature : ScriptableRendererFeature
{
    [System.Serializable]
    public class Settings
    {
        public enum SizeEnum
        {
            s1024 = 1024,
            s2048 = 2048,
            s4096 = 4096,
            s8192 = 8192,
        }
        public RenderPassEvent renderPassEvent = RenderPassEvent.AfterRenderingOpaques;

        [HideInInspector]
        public Material material = null;
        public Material uniqueShadowMat;

        public LayerMask overRenderLayer;
        //Render Queue的设置
        [Range(1000, 5000)]
        public int overlayQueueMin = 2000;
        [Range(1000, 5000)]
        public int overlayQueueMax = 3000;

        public int shadowmapResolutionX = 1024;
        public int shadowmapResolutionY = 1024;

        public Vector2Int shadowmapsize = new Vector2Int(1024,1024);

        public SizeEnum MapSize = SizeEnum.s2048;

        //unique
        [HideInInspector]
        public float uniqueDistance = 1;

        public Vector2 headbias;
        public Vector2 bodybias;

        // //csm
        // public float cameraOffset =1;
        // public float distance = 10;

        public float maxShadowDistance = 10;

        public int numCascade = 2;

        public float selectCascadeOffset = 2;

        [HideInInspector]
        public bool UseVSM = false;
        [HideInInspector]
        public ComputeShader CS = null;

        [HideInInspector]
        public Vector4 cascadeShadowSplitSphereRadii = Vector4.zero;

        [HideInInspector]
        public Vector4[] cascadeSplitDistances;

        [HideInInspector]
        public Vector4[] zBufferParams;

        public Settings()
        {
            cascadeSplitDistances = new Vector4[2];
            for(var i=0; i< cascadeSplitDistances.Length; ++i)
            {
                cascadeSplitDistances[i] = Vector4.zero;
            }

            zBufferParams = new Vector4[2];
            for (var i = 0; i < zBufferParams.Length; ++i)
            {
                zBufferParams[i] = Vector4.zero;
            }
        }
    }

    class UniqueShadowConstantBufferID
    {
        static public int _WorldToShadowID = Shader.PropertyToID("_WorldToUniqueShadowMatrices");
        static public int _ShadowParamID = Shader.PropertyToID("_UniqueShadowParams");
        static public int _ShadowOffset0 = Shader.PropertyToID("_UniqueShadowOffset0");
        static public int _ShadowOffset1 = Shader.PropertyToID("_UniqueShadowOffset1");
        static public int _ShadowOffset2 = Shader.PropertyToID("_UniqueShadowOffset2");
        static public int _ShadowOffset3 = Shader.PropertyToID("_UniqueShadowOffset3");
        static public int _ShadowmapSize = Shader.PropertyToID("_UniqueShadowmapSize");
        static public int _ShadowmapBiasID = Shader.PropertyToID("_UniqueShadowmapBias");

        static public int _UniqueDepthBufferParamsID = Shader.PropertyToID("_UniqueDepthBufferParams");

        static public int _UniqueShadowBiasID = Shader.PropertyToID("_UniqueShadowBias");

        static public int _OffsetMatricesID = Shader.PropertyToID("_OffsetMatrices");
        static public int _OffsetMatrixID = Shader.PropertyToID("_OffsetMatrix");

        static public int _OffsetDirectID = Shader.PropertyToID("_OffsetDirect");

        static public int _UniqueDistanceID = Shader.PropertyToID("_UniqueDistance");
        static public int _UniqueRolePosID = Shader.PropertyToID("_UniqueRolePos");

        static public int _uniqueShadowMapID = Shader.PropertyToID("_UniqueMainLightShadowMap");
        //static public int _colorTargetID = Shader.PropertyToID("_UniqueColorTarget");
        //static public int _colorTargetID = Shader.PropertyToID("_VarianceShadowMap");
        //vsm用的两张图
        static public int _varianceMapID = Shader.PropertyToID("_VarianceMap");
        static public int _varianceMapID_Back = Shader.PropertyToID("_VarianceMap2");

        //static public int _varianceShadowMapID = Shader.PropertyToID("_VarianceShadowMapRT");

        static public int _cascadeUniqueShadowSpheresID_0 = Shader.PropertyToID("_CascadeUniqueShadowSpheres0");
        static public int _cascadeUniqueShadowSpheresID_1 = Shader.PropertyToID("_CascadeUniqueShadowSpheres1");

        static public int _cascadeUniqueShadowSplitSphereRadii = Shader.PropertyToID("_CascadeUniqueShadowSplitSphereRadii");

        static public int _selectCascadeOffsetID = Shader.PropertyToID("_SelectCascadeOffset");

        static public int _isPlayingID = Shader.PropertyToID("_IsPlaying");
        static public string UniqueShadowCasterName = "UniqueShadowCaster";
    }

    static Matrix4x4[] m_MainLightShadowMatrices;
    static Matrix4x4[] m_OffsetMatrices;

    private static RenderTextureFormat m_ShadowmapFormat;
    //public RenderPassEvent renderPassEvent = RenderPassEvent.AfterRenderingShadows;

    class UniqueShadowPass : ScriptableRenderPass
    {
        int _cascadeIndex;

        ShaderTagId _ShadowCasterID = new ShaderTagId(UniqueShadowConstantBufferID.UniqueShadowCasterName);

        Settings _settings = new Settings();

        FilteringSettings filtering;
        public float m_MaxShadowDistance = 1;

        //RT
        RenderTargetIdentifier _uniqueShadowMapRT;
        RenderTargetIdentifier _colorRT;

        bool m_SupportsBoxFilterForShadows = true;
        bool m_ForceShadowPointSampling;
        //----------------------------------------------------------------------------
        public UniqueShadowPass(Settings settings, int index)
        {
            _cascadeIndex = index;

            _settings = settings;
            //-----------------------------------------------------------------------------------------------------------
            //_colorRT = new RenderTargetIdentifier(UniqueShadowConstantBufferID._colorTargetID);
            _uniqueShadowMapRT = new RenderTargetIdentifier(UniqueShadowConstantBufferID._uniqueShadowMapID);

            //_varianceShadowMapRT = new RenderTargetIdentifier(UniqueShadowConstantBufferID._varianceShadowMapID);
            //-----------------------------------------------------------------------------------------------------------
            RenderQueueRange queue = new RenderQueueRange();
            queue.lowerBound = Mathf.Min(_settings.overlayQueueMax, _settings.overlayQueueMin);
            queue.upperBound = Mathf.Max(_settings.overlayQueueMax, _settings.overlayQueueMin);
            filtering = new FilteringSettings(queue, _settings.overRenderLayer);
            //-----------------------------------------------------------------------------------------------------------
            //this.m_ShadowmapWidth = settings.shadowmapsize.x;
            //this.m_ShadowmapHeight = settings.shadowmapsize.y;

            this.renderPassEvent = _settings.renderPassEvent;

            this.m_MaxShadowDistance = settings.maxShadowDistance;
            
            m_ForceShadowPointSampling = SystemInfo.graphicsDeviceType == GraphicsDeviceType.Metal &&
                GraphicsSettings.HasShaderDefine(Graphics.activeTier, BuiltinShaderDefine.UNITY_METAL_SHADOWS_USE_POINT_FILTERING);
        }

        public override void OnCameraSetup(CommandBuffer cmd, ref RenderingData renderingData)
        {
            //renderingData.shadowData.mainLightShadowmapWidth;
            int shadowLightIndex = renderingData.lightData.mainLightIndex;
            if (shadowLightIndex == -1)
                return;

            VisibleLight shadowLight = renderingData.lightData.visibleLights[shadowLightIndex];
            if(shadowLight == null)
            {
                return;
            }
            Light light = shadowLight.light;
            if (light == null)
            {
                return;
            }
            if (light.shadows == LightShadows.None)
                return;

            if (shadowLight.lightType != LightType.Directional)
            {
                Debug.LogWarning("Only directional lights are supported as main light.");
            }

        }

        public override void Configure(CommandBuffer cmd, RenderTextureDescriptor cameraTextureDescriptor)
        {
            //
            RenderTextureDescriptor colordesc =
                new RenderTextureDescriptor(_settings.shadowmapsize.x, _settings.shadowmapsize.y,
                RenderTextureFormat.Default);
            
            RenderTextureDescriptor desc =
                new RenderTextureDescriptor(_settings.shadowmapsize.y, _settings.shadowmapsize.y,
                m_ShadowmapFormat, 16);

            if (m_ForceShadowPointSampling)
            {
                cmd.GetTemporaryRT(UniqueShadowConstantBufferID._uniqueShadowMapID, desc, FilterMode.Point);
            }
            else
            {
                cmd.GetTemporaryRT(UniqueShadowConstantBufferID._uniqueShadowMapID, desc, FilterMode.Bilinear);
            }
            
            ConfigureTarget(_uniqueShadowMapRT);
            
            if (_cascadeIndex == 0)
                ConfigureClear(ClearFlag.All, Color.black);
        }

        public ShaderTagId shaderTag = new ShaderTagId("UniversalForward");

        const string profilerTag = "ShadowBuffer";
        public override void Execute(ScriptableRenderContext context, ref RenderingData renderingData)
        {
            if (renderingData.lightData.visibleLights.Length == 0)
            {
                return;
            }
            int index = 0;
            //foreach (var cameraCtrl in ShadowCameraManager.Instance.CameraList)
            if(_cameraCtrl != null)
            {
                index++;
                if (_cameraCtrl.shadowCamera == null)
                {
                    return;
                }

                var camera = _cameraCtrl.shadowCamera;

                var role = _cameraCtrl.transform;

                if(camera == Camera.main)
                {
                    return;
                }
                //-----------------------------------------------------------------------
                //Camera data update
                if (!_cameraCtrl.UpdateHead())
                {
                    return;
                }
                //-----------------------------------------------------------------------

                //-----------------------------------------------------------------------
                var mainid = renderingData.lightData.mainLightIndex;
                var light = renderingData.lightData.visibleLights[mainid];
                
                var viewMatrix = camera.worldToCameraMatrix;

                camera.TryGetCullingParameters(out var cullingParameters);
                var planes = GeometryUtility.CalculateFrustumPlanes(cullingParameters.cullingMatrix);
                if(planes == null || planes.Length <6)
                {
                    return;
                }
                for (int i = 0; i < 6; i++)
                {
                    cullingParameters.SetCullingPlane(i, planes[i]);
                }

                var cullResults = context.Cull(ref cullingParameters);
                //--------------------------------------------------------------------------------------------
                _settings.cascadeSplitDistances[_cascadeIndex] = _cameraCtrl.GetHeadBoundingSphere();
                //--------------------------------------------------------------------------------------------
                var offsetX = 0;// * shadowResolution;
                var offsetY = 0;// * shadowResolution;

                var offsetMat = Matrix4x4.identity;
                ApplySliceTransform(_settings.shadowmapResolutionX, _settings.shadowmapResolutionY, offsetX, offsetY, _settings.shadowmapsize.x, _settings.shadowmapsize.y, ref offsetMat);

                // Rendering parts, all works well
                var cmd = CommandBufferPool.Get(profilerTag + index);

                cmd.SetGlobalMatrix(UniqueShadowConstantBufferID._OffsetMatrixID, offsetMat);

                cmd.SetViewport(new Rect(offsetX, offsetY, _settings.shadowmapResolutionX, _settings.shadowmapResolutionY));

                var proj = camera.projectionMatrix;
                cmd.SetViewProjectionMatrices(viewMatrix, proj);
   
                var bias = GetShadowBias(ref light, mainid, renderingData.shadowData.supportsSoftShadows, 
                    2,
                    _settings.headbias, proj, _settings.shadowmapResolutionY);
                cmd.SetGlobalVector(UniqueShadowConstantBufferID._UniqueShadowBiasID, bias);

                //cmd.SetInvertCulling(true);
                context.ExecuteCommandBuffer(cmd);
                cmd.Clear();

                // rendering
                var drawingSettings = CreateDrawingSettings(shaderTag, ref renderingData, renderingData.cameraData.defaultOpaqueSortFlags);
                cmd.SetGlobalFloat(UniqueShadowConstantBufferID._OffsetDirectID, -0.5f);
                context.ExecuteCommandBuffer(cmd);

                drawingSettings.SetShaderPassName(0, _ShadowCasterID);

                context.DrawRenderers(cullResults, ref drawingSettings, ref filtering);

                cmd.DisableScissorRect();
                context.ExecuteCommandBuffer(cmd);
                cmd.Clear();

                // restore rendering state
                cmd.SetViewProjectionMatrices(renderingData.cameraData.GetViewMatrix(), renderingData.cameraData.GetProjectionMatrix());
                //cmd.SetInvertCulling(false);
                //--------------------------------------------------------------------------------------

                cmd.SetGlobalFloat(UniqueShadowConstantBufferID._UniqueDistanceID, _settings.uniqueDistance);
                cmd.SetGlobalVector(UniqueShadowConstantBufferID._UniqueRolePosID, role.position);

                //----------------------------------------------------------------------------------
                //var zc0 = 1.0f - camera.farClipPlane / camera.nearClipPlane;
                //var zc1 = camera.farClipPlane / camera.nearClipPlane;
                //Vector4 zParams = new Vector4(
                //    zc0,
                //    zc1,
                //    zc0 / camera.farClipPlane,
                //    zc1 / camera.nearClipPlane
                //    );
                //_settings.zBufferParams[_cascadeIndex] = zParams;

                var proj_reversez = camera.projectionMatrix;
                if (SystemInfo.usesReversedZBuffer && m_ShadowmapFormat == RenderTextureFormat.Shadowmap)
                {
                    proj_reversez.m20 = -proj.m20;
                    proj_reversez.m21 = -proj.m21;
                    proj_reversez.m22 = -proj.m22;
                    proj_reversez.m23 = -proj.m23;
                }
                m_MainLightShadowMatrices[_cascadeIndex] = proj_reversez * camera.worldToCameraMatrix;

                m_OffsetMatrices[_cascadeIndex] = offsetMat;
                //----------------------------------------------------------------------------------
                cmd.SetGlobalTexture(UniqueShadowConstantBufferID._uniqueShadowMapID, _uniqueShadowMapRT);
                

                if (_cascadeIndex == (_settings.numCascade-1))
                    SetRecevierConstants(cmd, light, true);
                //--------------------------------------------------------------------------------------
                context.ExecuteCommandBuffer(cmd);
                CommandBufferPool.Release(cmd);
            }
        }

        // Cleanup any allocated resources that were created during the execution of this render pass.
        public override void OnCameraCleanup(CommandBuffer cmd)
        {
        }

        void SetRecevierConstants(CommandBuffer cmd, VisibleLight shadowLight, bool supportsSoftShadows)
        {
            Light light = shadowLight.light;
            if (light == null)
            {
                return;
            }
            
            float softShadowsProp = supportsSoftShadows ? 1.0f : 0.0f;

            //float invShadowAtlasWidth = 1.0f / _settings.shadowmapsize.x;
            //float invShadowAtlasHeight = 1.0f / _settings.shadowmapsize.y;
            //float invHalfShadowAtlasWidth = 0.5f * invShadowAtlasWidth;
            //float invHalfShadowAtlasHeight = 0.5f * invShadowAtlasHeight;

            float invShadowAtlasWidth = 1.0f / _settings.shadowmapResolutionX;
            float invShadowAtlasHeight = 1.0f / _settings.shadowmapResolutionY;
            float invHalfShadowAtlasWidth = 0.5f * invShadowAtlasWidth;
            float invHalfShadowAtlasHeight = 0.5f * invShadowAtlasHeight;

            float startFade = m_MaxShadowDistance * 0.9f;
            float oneOverFadeDist = 1 / (m_MaxShadowDistance - startFade);
            float minusStartFade = -startFade * oneOverFadeDist;

            cmd.SetGlobalVector(UniqueShadowConstantBufferID._ShadowParamID, new Vector4(light.shadowStrength, softShadowsProp, oneOverFadeDist, minusStartFade));

            Matrix4x4 noOpShadowMatrix = Matrix4x4.zero;
            noOpShadowMatrix.m22 = (SystemInfo.usesReversedZBuffer) ? 1.0f : 0.0f;
            if (SystemInfo.usesReversedZBuffer)
            {
                m_MainLightShadowMatrices[2] = noOpShadowMatrix;
            }
            cmd.SetGlobalMatrixArray(UniqueShadowConstantBufferID._WorldToShadowID, m_MainLightShadowMatrices);

            cmd.SetGlobalMatrixArray(UniqueShadowConstantBufferID._OffsetMatricesID, m_OffsetMatrices);
            //cmd.SetGlobalMatrix("_WorldToUniqueShadowMatricesTest", m_MainLightShadowMatrices[0]);

            cmd.SetGlobalVector(UniqueShadowConstantBufferID._cascadeUniqueShadowSpheresID_0, _settings.cascadeSplitDistances[0]);
            cmd.SetGlobalVector(UniqueShadowConstantBufferID._cascadeUniqueShadowSpheresID_1, _settings.cascadeSplitDistances[1]);

            _settings.cascadeShadowSplitSphereRadii = new Vector4(
                    _settings.cascadeSplitDistances[0].w * _settings.cascadeSplitDistances[0].w,
                    _settings.cascadeSplitDistances[1].w * _settings.cascadeSplitDistances[1].w,
                    0,
                    0);
            //_settings.cascadeShadowSplitSphereRadii = new Vector4(
            //        _settings.cascadeSplitDistances[0].w ,
            //        _settings.cascadeSplitDistances[1].w ,
            //        0,
            //        0);

            cmd.SetGlobalVector(UniqueShadowConstantBufferID._cascadeUniqueShadowSplitSphereRadii, _settings.cascadeShadowSplitSphereRadii);

            //cmd.SetGlobalVectorArray(UniqueShadowConstantBufferID._UniqueDepthBufferParamsID,
            //    _settings.zBufferParams
            //    );

            if (supportsSoftShadows)
            {
                if (m_SupportsBoxFilterForShadows)
                {
                    cmd.SetGlobalVector(UniqueShadowConstantBufferID._ShadowOffset0,
                        new Vector4(-invHalfShadowAtlasWidth, -invHalfShadowAtlasHeight, 0.0f, 0.0f));
                    cmd.SetGlobalVector(UniqueShadowConstantBufferID._ShadowOffset1,
                        new Vector4(invHalfShadowAtlasWidth, -invHalfShadowAtlasHeight, 0.0f, 0.0f));
                    cmd.SetGlobalVector(UniqueShadowConstantBufferID._ShadowOffset2,
                        new Vector4(-invHalfShadowAtlasWidth, invHalfShadowAtlasHeight, 0.0f, 0.0f));
                    cmd.SetGlobalVector(UniqueShadowConstantBufferID._ShadowOffset3,
                        new Vector4(invHalfShadowAtlasWidth, invHalfShadowAtlasHeight, 0.0f, 0.0f));
                }

                // Currently only used when !SHADER_API_MOBILE but risky to not set them as it's generic
                // enough so custom shaders might use it.
                //cmd.SetGlobalVector(UniqueShadowConstantBufferID._ShadowmapSize, new Vector4(invShadowAtlasWidth,
                //    invShadowAtlasHeight,
                //    _settings.shadowmapResolutionX, _settings.shadowmapResolutionY));

                float scale = 1f;
                float invx = 1 / ((float)_settings.shadowmapResolutionX * scale);
                float invy = 1 / ((float)_settings.shadowmapResolutionY * scale);
                //cmd.SetGlobalVector(UniqueShadowConstantBufferID._ShadowmapSize, new Vector4(invx,
                //    invy,
                //    _settings.shadowmapsize.x * scale, _settings.shadowmapsize.y * scale));
                cmd.SetGlobalVector(UniqueShadowConstantBufferID._ShadowmapSize, new Vector4(invx,
                    invy,
                    _settings.shadowmapResolutionX * scale, _settings.shadowmapResolutionY * scale));
            }

            cmd.SetGlobalFloat(UniqueShadowConstantBufferID._selectCascadeOffsetID, _settings.selectCascadeOffset);
        }

    }

    class UniqueShadowBodyPass : ScriptableRenderPass
    {
        public int _cascadeIndex;

        ShaderTagId _ShadowCasterID = new ShaderTagId(UniqueShadowConstantBufferID.UniqueShadowCasterName);

        Settings _settings = new Settings();

        FilteringSettings filtering;

        const int k_MaxCascades = 4;

        const int k_ShadowmapBufferBits = 16;
        //int m_ShadowmapWidth;
        //int m_ShadowmapHeight;

        //public float m_UniqueDistance;

        //阴影相机偏移
        //public float m_Offset;

        public float m_MaxShadowDistance = 1;

        //RT
        RenderTargetIdentifier _uniqueShadowMapRT;
        RenderTargetIdentifier _colorRT;
        //
        private ComputeShader _CS;
        int _vsmID;
        int _vsmBlurID;
        //----------------------------------------------------------------------------

        bool m_SupportsBoxFilterForShadows = true;
        //----------------------------------------------------------------------------

        bool m_ForceShadowPointSampling;
        //----------------------------------------------------------------------------
        public UniqueShadowBodyPass(Settings settings, int index)
        {
            _settings = settings;
            //-----------------------------------------------------------------------------------------------------------
            //_colorRT = new RenderTargetIdentifier(UniqueShadowConstantBufferID._colorTargetID);
            _uniqueShadowMapRT = new RenderTargetIdentifier(UniqueShadowConstantBufferID._uniqueShadowMapID);
            //-----------------------------------------------------------------------------------------------------------
            RenderQueueRange queue = new RenderQueueRange();
            queue.lowerBound = Mathf.Min(_settings.overlayQueueMax, _settings.overlayQueueMin);
            queue.upperBound = Mathf.Max(_settings.overlayQueueMax, _settings.overlayQueueMin);
            filtering = new FilteringSettings(queue, _settings.overRenderLayer);
            //-----------------------------------------------------------------------------------------------------------
            this.renderPassEvent = _settings.renderPassEvent;

            this.m_MaxShadowDistance = settings.maxShadowDistance;

            _cascadeIndex = index;
            //-----------------------------------------------------------------------------------------------------------
            _CS = settings.CS;
            _vsmID = UniqueShadowConstantBufferID._varianceMapID;
            _vsmBlurID = UniqueShadowConstantBufferID._varianceMapID_Back;

            //m_ForceShadowPointSampling = true;

            m_ForceShadowPointSampling = SystemInfo.graphicsDeviceType == GraphicsDeviceType.Metal &&
                GraphicsSettings.HasShaderDefine(Graphics.activeTier, BuiltinShaderDefine.UNITY_METAL_SHADOWS_USE_POINT_FILTERING);
        }

        public override void OnCameraSetup(CommandBuffer cmd, ref RenderingData renderingData)
        {
            //renderingData.shadowData.mainLightShadowmapWidth;

            int shadowLightIndex = renderingData.lightData.mainLightIndex;
            if (shadowLightIndex == -1)
                return;

            VisibleLight shadowLight = renderingData.lightData.visibleLights[shadowLightIndex];
            if (shadowLight == null)
            {
                return;
            }
            Light light = shadowLight.light;
            if (light == null)
            {
                return;
            }
            if (light.shadows == LightShadows.None)
                return;

            if (shadowLight.lightType != LightType.Directional)
            {
                Debug.LogWarning("Only directional lights are supported as main light.");
            }

            ////-------------------------------------------------------------------------------------------

        }

        RenderTargetIdentifier _varianceShadowMapRT;
        RenderTargetIdentifier _varianceShadowMapRT_Back;
        public override void Configure(CommandBuffer cmd, RenderTextureDescriptor cameraTextureDescriptor)
        {
            //
            RenderTextureDescriptor colordesc =
                new RenderTextureDescriptor(_settings.shadowmapsize.x, _settings.shadowmapsize.y,
                RenderTextureFormat.Default);

            //RenderTextureDescriptor desc =
            //    new RenderTextureDescriptor(_settings.shadowmapsize.y, _settings.shadowmapsize.y,
            //    RenderTextureFormat.Shadowmap);
            RenderTextureDescriptor desc =
                new RenderTextureDescriptor(_settings.shadowmapsize.y, _settings.shadowmapsize.y,
                m_ShadowmapFormat, 16);

            if (_settings.UseVSM)
            {
                _varianceShadowMapRT = new RenderTargetIdentifier(_vsmID);
                _varianceShadowMapRT_Back = new RenderTargetIdentifier(_vsmBlurID);

                cmd.GetTemporaryRT(_vsmID, colordesc, FilterMode.Bilinear);

                cmd.GetTemporaryRT(_vsmBlurID, colordesc, FilterMode.Bilinear);
            }
            else
            {
                //cmd.GetTemporaryRT(UniqueShadowConstantBufferID._colorTargetID, colordesc, FilterMode.Bilinear);
            }

            if(m_ForceShadowPointSampling)
            {
                cmd.GetTemporaryRT(UniqueShadowConstantBufferID._uniqueShadowMapID, desc, FilterMode.Point);
            }
            else
            {
                cmd.GetTemporaryRT(UniqueShadowConstantBufferID._uniqueShadowMapID, desc, FilterMode.Bilinear);
            }            

            //ConfigureTarget(testMapRT, uniqueShadowMapRT);
            //ConfigureTarget(_colorRT, _uniqueShadowMapRT);
            //ConfigureTarget(_uniqueShadowMapRT, _colorRT);

            if(_settings.UseVSM)
            {
                ConfigureTarget(_varianceShadowMapRT, _uniqueShadowMapRT);
            }
            else
            {
                ConfigureTarget(_colorRT, _uniqueShadowMapRT);
            }

            if (_cascadeIndex == 0)
                ConfigureClear(ClearFlag.All, Color.black);
        }

        public ShaderTagId shaderTag = new ShaderTagId("UniversalForward");

        const string profilerTag = "ShadowBuffer";
        public override void Execute(ScriptableRenderContext context, ref RenderingData renderingData)
        {
            if (renderingData.lightData.visibleLights.Length == 0)
            {
                return;
            }

            //foreach (var cameraCtrl in ShadowCameraManager.Instance.CameraList)
            if(_cameraCtrl != null)
            {
                if (_cameraCtrl.shadowBodyCamera == null)
                {
                    return;
                }

                var role = _cameraCtrl.transform;
                //-----------------------------------------------------------------------
                //Camera data update
                if(!_cameraCtrl.UpdateBody())
                {
                    return;
                }
                //-----------------------------------------------------------------------
                var camera = _cameraCtrl.shadowBodyCamera;

                var mainid = renderingData.lightData.mainLightIndex;
                var light = renderingData.lightData.visibleLights[mainid];

                UniversalAdditionalCameraData cameraData = camera.GetUniversalAdditionalCameraData();

                //camera.rect = new Rect(0f, 0, 0.5f, 1);

                var viewMatrix = camera.worldToCameraMatrix;
                //var projectionMatrix = GL.GetGPUProjectionMatrix(camera.projectionMatrix, true);

                camera.TryGetCullingParameters(out var cullingParameters);
                var planes = GeometryUtility.CalculateFrustumPlanes(cullingParameters.cullingMatrix);
                for (int i = 0; i < 6; i++)
                {
                    cullingParameters.SetCullingPlane(i, planes[i]);
                }

                var cullResults = context.Cull(ref cullingParameters);
                //--------------------------------------------------------------------------------------------
                _settings.cascadeSplitDistances[_cascadeIndex] = _cameraCtrl.GetBodyBoundingSphere();
                //--------------------------------------------------------------------------------------------
                var offsetX = (_cascadeIndex % 2) * _settings.shadowmapResolutionX;
                var offsetY = (_cascadeIndex / 2) * _settings.shadowmapResolutionY;
                
                var offsetMat = Matrix4x4.identity;
                ApplySliceTransform(_settings.shadowmapResolutionX, _settings.shadowmapResolutionY, offsetX, offsetY, _settings.shadowmapsize.x, _settings.shadowmapsize.y, ref offsetMat);

                // Rendering parts, all works well
                var cmd = CommandBufferPool.Get(profilerTag);

                cmd.SetViewport(new Rect(offsetX, offsetY, _settings.shadowmapResolutionX, _settings.shadowmapResolutionY));

                var proj = camera.projectionMatrix;
                cmd.SetViewProjectionMatrices(viewMatrix, proj);

                var bias = GetShadowBias(ref light, mainid, renderingData.shadowData.supportsSoftShadows,
                    2,
                    _settings.bodybias, proj, _settings.shadowmapResolutionY);
                cmd.SetGlobalVector(UniqueShadowConstantBufferID._UniqueShadowBiasID, bias);

                //cmd.SetInvertCulling(true);
                context.ExecuteCommandBuffer(cmd);
                cmd.Clear();

                // rendering
                var drawingSettings = CreateDrawingSettings(shaderTag, ref renderingData, renderingData.cameraData.defaultOpaqueSortFlags);
                cmd.SetGlobalFloat(UniqueShadowConstantBufferID._OffsetDirectID, 0.5f);
                context.ExecuteCommandBuffer(cmd);

                drawingSettings.SetShaderPassName(0, _ShadowCasterID);

                context.DrawRenderers(cullResults, ref drawingSettings, ref filtering);

                cmd.DisableScissorRect();
                context.ExecuteCommandBuffer(cmd);
                cmd.Clear();

                // restore rendering state
                cmd.SetViewProjectionMatrices(renderingData.cameraData.GetViewMatrix(), renderingData.cameraData.GetProjectionMatrix());
                //cmd.SetInvertCulling(false);
                //--------------------------------------------------------------------------------------

                cmd.SetGlobalFloat(UniqueShadowConstantBufferID._UniqueDistanceID, _settings.uniqueDistance);
                cmd.SetGlobalVector(UniqueShadowConstantBufferID._UniqueRolePosID, role.position);

                //----------------------------------------------------------------------------------
                //var zc0 = 1.0f - camera.farClipPlane / camera.nearClipPlane;
                //var zc1 = camera.farClipPlane / camera.nearClipPlane;
                //Vector4 zParams = new Vector4(
                //    zc0,
                //    zc1,
                //    zc0 / camera.farClipPlane,
                //    zc1 / camera.nearClipPlane
                //    );
                //_settings.zBufferParams[_cascadeIndex] = zParams;

                var proj_reverseZ = camera.projectionMatrix;

                if (SystemInfo.usesReversedZBuffer && m_ShadowmapFormat == RenderTextureFormat.Shadowmap)
                {
                    proj_reverseZ.m20 = -proj.m20;
                    proj_reverseZ.m21 = -proj.m21;
                    proj_reverseZ.m22 = -proj.m22;
                    proj_reverseZ.m23 = -proj.m23;
                }
                m_MainLightShadowMatrices[_cascadeIndex] = proj_reverseZ * camera.worldToCameraMatrix;

                m_OffsetMatrices[_cascadeIndex] = offsetMat;
                //----------------------------------------------------------------------------------
                //if (_settings.UseVSM)
                //{
                //    for (int i = 0; i < 7; ++i)
                //    {
                //        if(_vsmID == UniqueShadowConstantBufferID._varianceMapID)
                //        {
                //            cmd.SetComputeTextureParam(_CS, 0, "Read", _varianceShadowMapRT);
                //            cmd.SetComputeTextureParam(_CS, 0, "Result", _varianceShadowMapRT_Back);
                //        }
                //        else
                //        {
                //            cmd.SetComputeTextureParam(_CS, 0, "Read", _varianceShadowMapRT_Back);
                //            cmd.SetComputeTextureParam(_CS, 0, "Result", _varianceShadowMapRT);
                //        }

                //        cmd.DispatchCompute(_CS, 0, (int)_settings.shadowmapsize.x / 8, (int)_settings.shadowmapsize.y / 8, 1);

                //        //cmd.Blit(tempID, _vsmID);

                //        Swap(ref _vsmID, ref _vsmBlurID);
                //    }
                //    context.ExecuteCommandBuffer(cmd);
                //}
                //----------------------------------------------------------------------------------
                cmd.SetGlobalTexture(UniqueShadowConstantBufferID._uniqueShadowMapID, _uniqueShadowMapRT);

                if (_settings.UseVSM)
                {
                    //cmd.SetGlobalTexture(UniqueShadowConstantBufferID._colorTargetID, _varianceShadowMapRT);
                }
                else
                {
                    //cmd.SetGlobalTexture(UniqueShadowConstantBufferID._colorTargetID, _colorRT);
                }

                if (_cascadeIndex == (_settings.numCascade - 1))
                    SetRecevierConstants(cmd, light, true);
                //--------------------------------------------------------------------------------------
                context.ExecuteCommandBuffer(cmd);
                CommandBufferPool.Release(cmd);
            }
        }

        // Cleanup any allocated resources that were created during the execution of this render pass.
        public override void OnCameraCleanup(CommandBuffer cmd)
        {
        }

        void SetRecevierConstants(CommandBuffer cmd, VisibleLight shadowLight, bool supportsSoftShadows)
        {
            Light light = shadowLight.light;
            if (light == null)
            {
                return;
            }
            
            float softShadowsProp = supportsSoftShadows ? 1.0f : 0.0f;

            //float invShadowAtlasWidth = 1.0f / _settings.shadowmapsize.x;
            //float invShadowAtlasHeight = 1.0f / _settings.shadowmapsize.y;
            //float invHalfShadowAtlasWidth = 0.5f * invShadowAtlasWidth;
            //float invHalfShadowAtlasHeight = 0.5f * invShadowAtlasHeight;

            float invShadowAtlasWidth = 1.0f / _settings.shadowmapResolutionX;
            float invShadowAtlasHeight = 1.0f / _settings.shadowmapResolutionY;
            float invHalfShadowAtlasWidth = 0.5f * invShadowAtlasWidth;
            float invHalfShadowAtlasHeight = 0.5f * invShadowAtlasHeight;

            float startFade = m_MaxShadowDistance * 0.9f;
            float oneOverFadeDist = 1 / (m_MaxShadowDistance - startFade);
            float minusStartFade = -startFade * oneOverFadeDist;

            cmd.SetGlobalVector(UniqueShadowConstantBufferID._ShadowParamID, new Vector4(light.shadowStrength, softShadowsProp, oneOverFadeDist, minusStartFade));

            cmd.SetGlobalMatrixArray(UniqueShadowConstantBufferID._WorldToShadowID, m_MainLightShadowMatrices);

            cmd.SetGlobalMatrixArray(UniqueShadowConstantBufferID._OffsetMatricesID, m_OffsetMatrices);

            cmd.SetGlobalVector(UniqueShadowConstantBufferID._cascadeUniqueShadowSpheresID_0, _settings.cascadeSplitDistances[0]);
            cmd.SetGlobalVector(UniqueShadowConstantBufferID._cascadeUniqueShadowSpheresID_1, _settings.cascadeSplitDistances[1]);

            _settings.cascadeShadowSplitSphereRadii = new Vector4(
                    _settings.cascadeSplitDistances[0].w * _settings.cascadeSplitDistances[0].w,
                    _settings.cascadeSplitDistances[1].w * _settings.cascadeSplitDistances[1].w,
                    0,
                    0);

            cmd.SetGlobalVector(UniqueShadowConstantBufferID._cascadeUniqueShadowSplitSphereRadii, _settings.cascadeShadowSplitSphereRadii);

            cmd.SetGlobalVector(UniqueShadowConstantBufferID._cascadeUniqueShadowSplitSphereRadii, _settings.cascadeShadowSplitSphereRadii);

            cmd.SetGlobalVectorArray(UniqueShadowConstantBufferID._UniqueDepthBufferParamsID,
                _settings.zBufferParams
                );


            if (supportsSoftShadows)
            {
                if (m_SupportsBoxFilterForShadows)
                {
                    cmd.SetGlobalVector(UniqueShadowConstantBufferID._ShadowOffset0,
                        new Vector4(-invHalfShadowAtlasWidth, -invHalfShadowAtlasHeight, 0.0f, 0.0f));
                    cmd.SetGlobalVector(UniqueShadowConstantBufferID._ShadowOffset1,
                        new Vector4(invHalfShadowAtlasWidth, -invHalfShadowAtlasHeight, 0.0f, 0.0f));
                    cmd.SetGlobalVector(UniqueShadowConstantBufferID._ShadowOffset2,
                        new Vector4(-invHalfShadowAtlasWidth, invHalfShadowAtlasHeight, 0.0f, 0.0f));
                    cmd.SetGlobalVector(UniqueShadowConstantBufferID._ShadowOffset3,
                        new Vector4(invHalfShadowAtlasWidth, invHalfShadowAtlasHeight, 0.0f, 0.0f));
                }

                // Currently only used when !SHADER_API_MOBILE but risky to not set them as it's generic
                // enough so custom shaders might use it.
                //cmd.SetGlobalVector(UniqueShadowConstantBufferID._ShadowmapSize, new Vector4(invShadowAtlasWidth,
                //    invShadowAtlasHeight,
                //    _settings.shadowmapResolutionX, _settings.shadowmapResolutionY));

                float scale = 1f;

                //float invx = 1 / ((float)_settings.shadowmapsize.x * scale);
                //float invy = 1 / ((float)_settings.shadowmapsize.y * scale);
                float invx = 1 / ((float)_settings.shadowmapResolutionX * scale);
                float invy = 1 / ((float)_settings.shadowmapResolutionY * scale);
                //cmd.SetGlobalVector(UniqueShadowConstantBufferID._ShadowmapSize, new Vector4(invx,
                //    invy,
                //    _settings.shadowmapsize.x * scale, _settings.shadowmapsize.y * scale));
                cmd.SetGlobalVector(UniqueShadowConstantBufferID._ShadowmapSize, new Vector4(invx,
                    invy,
                    _settings.shadowmapResolutionX * scale, _settings.shadowmapResolutionY * scale));
            }

            cmd.SetGlobalFloat(UniqueShadowConstantBufferID._selectCascadeOffsetID, _settings.selectCascadeOffset);

            //if(Application.isPlaying)
            //{
            //    cmd.SetGlobalInt(UniqueShadowConstantBufferID._isPlayingID, 1);
            //}
            //else
            //{
            //    cmd.SetGlobalInt(UniqueShadowConstantBufferID._isPlayingID, 0);
            //}
        }

    }

    public class EditorPlayPass : ScriptableRenderPass
    {
        const string profilerTag = "ShadowBuffer";
        Settings _settings;

        RenderTargetIdentifier _uniqueShadowMapRT;

        public EditorPlayPass(Settings settings)
        {
            _settings = settings;

            _uniqueShadowMapRT = new RenderTargetIdentifier(UniqueShadowConstantBufferID._uniqueShadowMapID);
        }

        public override void Configure(CommandBuffer cmd, RenderTextureDescriptor cameraTextureDescriptor)
        {
            base.Configure(cmd, cameraTextureDescriptor);

            RenderTextureDescriptor desc =
                new RenderTextureDescriptor(_settings.shadowmapsize.y, _settings.shadowmapsize.y,
                m_ShadowmapFormat, 16);

            cmd.GetTemporaryRT(UniqueShadowConstantBufferID._uniqueShadowMapID, desc, FilterMode.Point);

            ConfigureTarget(_uniqueShadowMapRT);

            ConfigureClear(ClearFlag.All, Color.black);
        }

        public override void Execute(ScriptableRenderContext context, ref RenderingData renderingData)
        {
            var cmd = CommandBufferPool.Get(profilerTag);

            if (renderingData.lightData.visibleLights.Length > 0)
            {
                //cmd.SetGlobalInt(UniqueShadowConstantBufferID._isPlayingID, 1);
                cmd.SetGlobalTexture(UniqueShadowConstantBufferID._uniqueShadowMapID, _uniqueShadowMapRT);

                var mainid = renderingData.lightData.mainLightIndex;
                VisibleLight light = (mainid >= 0 && mainid < renderingData.lightData.visibleLights.Length) ?
                    renderingData.lightData.visibleLights[mainid] : default(VisibleLight);
                if(light != null && light.light != null)
                {
                    bool softShadows = light.light.shadows == LightShadows.Soft;
                    float softShadowsProp = 1.0f;


                    float invShadowAtlasWidth = 1.0f / _settings.shadowmapResolutionX;
                    float invShadowAtlasHeight = 1.0f / _settings.shadowmapResolutionY;
                    float invHalfShadowAtlasWidth = 0.5f * invShadowAtlasWidth;
                    float invHalfShadowAtlasHeight = 0.5f * invShadowAtlasHeight;

                    float startFade = 1 * 0.9f;
                    float oneOverFadeDist = 1 / (1 - startFade);
                    float minusStartFade = -startFade * oneOverFadeDist;

                    cmd.SetGlobalVector(UniqueShadowConstantBufferID._ShadowParamID, new Vector4(light.light.shadowStrength, softShadowsProp, oneOverFadeDist, minusStartFade));

                }
                for(int i = 0;i<m_MainLightShadowMatrices.Length; ++i)
                {
                    m_MainLightShadowMatrices[i] = Matrix4x4.identity;
                }
                cmd.SetGlobalMatrixArray(UniqueShadowConstantBufferID._WorldToShadowID, m_MainLightShadowMatrices);

                cmd.SetGlobalMatrixArray(UniqueShadowConstantBufferID._OffsetMatricesID, m_OffsetMatrices);

                cmd.SetGlobalVector(UniqueShadowConstantBufferID._cascadeUniqueShadowSpheresID_0, _settings.cascadeSplitDistances[0]);
                cmd.SetGlobalVector(UniqueShadowConstantBufferID._cascadeUniqueShadowSpheresID_1, _settings.cascadeSplitDistances[1]);

                _settings.cascadeShadowSplitSphereRadii = new Vector4(
                        _settings.cascadeSplitDistances[0].w * _settings.cascadeSplitDistances[0].w,
                        _settings.cascadeSplitDistances[1].w * _settings.cascadeSplitDistances[1].w,
                        0,
                        0);

                cmd.SetGlobalVector(UniqueShadowConstantBufferID._cascadeUniqueShadowSplitSphereRadii, _settings.cascadeShadowSplitSphereRadii);

                cmd.SetGlobalVector(UniqueShadowConstantBufferID._cascadeUniqueShadowSplitSphereRadii, _settings.cascadeShadowSplitSphereRadii);

            }


            context.ExecuteCommandBuffer(cmd);
            CommandBufferPool.Release(cmd);
        }
    }

    UniqueShadowPass _uniqueShadowPass;

    UniqueShadowBodyPass _uniqueBodyShadowPass;

    EditorPlayPass _editPass;

    [HideInInspector]
    public string RoleShadowCameraStr = "UniqueShadowCamera";

    public Settings _settings = new Settings();

    public bool UseHeadPass = true;
    public bool UseBodyPass = true;

    static UniqueShadowController _cameraCtrl = null;

    //------------------------------------------------------------
    //For Debug
    public static float DepthBiasOffset = 0;
    public static float NormalBiasOffset = 0;
    //------------------------------------------------------------
    static public void UseShadowController(UniqueShadowController camctrl)
    {
        _cameraCtrl = camctrl;
    }
    static public void UnuseShadowController(UniqueShadowController camctrl)
    {
        //if(camctrl == _cameraCtrl)
        {
            _cameraCtrl = null;
        }
    }

    static public bool IsUseingShadowController()
    {
        if(_cameraCtrl == null)
        {
            return false;
        }

        return true;
    }

    /// <inheritdoc/>
    public override void Create()
    {
        //_cameraCtrl = null;

        m_MainLightShadowMatrices = new Matrix4x4[3];
        m_OffsetMatrices = new Matrix4x4[2];

        _settings.zBufferParams = new Vector4[2];
        int index = 0;
        //m_ShadowmapFormat = RenderTextureFormat.Depth;
        m_ShadowmapFormat = RenderingUtils.SupportsRenderTextureFormat(RenderTextureFormat.Shadowmap) && (SystemInfo.graphicsDeviceType != GraphicsDeviceType.OpenGLES2)
                ? RenderTextureFormat.Shadowmap
                : RenderTextureFormat.Depth;

        if (m_ShadowmapFormat == RenderTextureFormat.Shadowmap)
        {
            Shader.EnableKeyword("SUPPORT_SHADOWMAP");
        }
        else
        {
            Shader.DisableKeyword("SUPPORT_SHADOWMAP");
        }

        if (UseHeadPass)
        {
            _uniqueShadowPass = new UniqueShadowPass(_settings, index);
            index++;
        }

        if (UseBodyPass)
        {
            _uniqueBodyShadowPass = new UniqueShadowBodyPass(_settings, index);
            index++;
        }
        _settings.numCascade = index;

        //_csmPass = new CSMPass(_settings);
        if(!Application.isPlaying)
            _editPass = new EditorPlayPass(_settings);
    }

    static void Swap<T>(ref T a, ref T b)
    {
        (a, b) = (b, a);
    }

    static void ComputeLightMatrix(ref CullingResults cullResults, int lightid, Light light, int resolution, out Matrix4x4 view, out Matrix4x4 proj, out ShadowSplitData data)
    {
        cullResults.ComputeDirectionalShadowMatricesAndCullingPrimitives(lightid, 0,1,Vector3.one, resolution, light.shadowNearPlane, out view, out proj, out data);
    }

    static void ApplySliceTransform(int resolution_X, int resolution_Y, float offset_X, float offset_Y, int atlasWidth, int atlasHeight, ref Matrix4x4 worldToShadowMatrix)
    {
        Matrix4x4 sliceTransform = Matrix4x4.identity;
        float oneOverAtlasWidth = 1.0f / atlasWidth;
        float oneOverAtlasHeight = 1.0f / atlasHeight;
        sliceTransform.m00 = resolution_X * oneOverAtlasWidth;
        sliceTransform.m11 = resolution_Y * oneOverAtlasHeight;
        sliceTransform.m03 = offset_X * oneOverAtlasWidth;
        sliceTransform.m13 = offset_Y * oneOverAtlasHeight;

        // Apply shadow slice scale and offset
        worldToShadowMatrix = sliceTransform * worldToShadowMatrix;
    }


    static Vector4 ComputeFrustumSphere(float farDiagonal, float nearDiagonal, float frustumLength, float far, Vector3 campos, Vector3 camdir)
    {
        float offset = (farDiagonal * farDiagonal - nearDiagonal * nearDiagonal) / 2.0f * frustumLength + frustumLength * 0.5f;

        float centerZ = far - offset;//这个就是R

        Vector3 centerpos = campos + camdir * centerZ;

        return new Vector4(centerpos.x, centerpos.y, centerpos.z, centerZ);
    }

    public static Vector4 GetShadowBias(ref VisibleLight shadowLight, 
        int shadowLightIndex,
         bool supportsSoftShadows, 
         float maxDistance,
         Vector2 bias,
         Matrix4x4 lightProjectionMatrix, float shadowResolution)
    {
        if (shadowLightIndex < 0)
        {
            return Vector4.zero;
        }

        float frustumSize;
        if (shadowLight.lightType == LightType.Directional)
        {
            // Frustum size is guaranteed to be a cube as we wrap shadow frustum around a sphere
            frustumSize = 2.0f / lightProjectionMatrix.m00;
        }
        else
        {
            //Debug.LogWarning("Only point, spot and directional shadow casters are supported in universal pipeline");
            frustumSize = 0.0f;
        }

        // depth and normal bias scale is in shadowmap texel size in world space
        float texelSize = frustumSize / shadowResolution;
        float depthBias = -bias.x * texelSize;
        float normalBias = -bias.y * texelSize;

        // The current implementation of NormalBias in Universal RP is the same as in Unity Built-In RP (i.e moving shadow caster vertices along normals when projecting them to the shadow map).
        // This does not work well with Point Lights, which is why NormalBias value is hard-coded to 0.0 in Built-In RP (see value of unity_LightShadowBias.z in FrameDebugger, and native code that sets it: https://github.cds.internal.unity3d.com/unity/unity/blob/a9c916ba27984da43724ba18e70f51469e0c34f5/Runtime/Camera/Shadows.cpp#L1686 )
        // We follow the same convention in Universal RP:
        if (shadowLight.lightType == LightType.Point)
            normalBias = 0.0f;

        if (supportsSoftShadows && shadowLight.light.shadows == LightShadows.Soft)
        {
            // TODO: depth and normal bias assume sample is no more than 1 texel away from shadowmap
            // This is not true with PCF. Ideally we need to do either
            // cone base bias (based on distance to center sample)
            // or receiver place bias based on derivatives.
            // For now we scale it by the PCF kernel size of non-mobile platforms (5x5)
            const float kernelRadius = 2.5f;
            depthBias *= kernelRadius;
            normalBias *= kernelRadius;
        }

        return new Vector4(depthBias, normalBias, 0.0f, 0.0f);
    }

    // Here you can inject one or multiple render passes in the renderer.
    // This method is called when setting up the renderer once per-camera.
    public override void AddRenderPasses(ScriptableRenderer renderer, ref RenderingData renderingData)
    {
        if(!Application.isPlaying)
        {
            renderer.EnqueuePass(_editPass);
        }

        if(_cameraCtrl == null)
        {
            return;
        }

        if(UseHeadPass)
        {
            renderer.EnqueuePass(_uniqueShadowPass);
        }

        if(UseBodyPass)
        {
            renderer.EnqueuePass(_uniqueBodyShadowPass);
        }

    }

    protected override void Dispose(bool disposing)
    {
        //if (_shadowCamera != null)
        //{
        //    GameObject.DestroyImmediate(_shadowCamera);
        //    _shadowCamera = null;
        //}

        base.Dispose(disposing);
    }
}


