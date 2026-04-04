/*
 * Creo Toolkit C Bridge Implementation
 *
 * This file implements the C interface to Creo Toolkit by wrapping
 * the C++ Creo Toolkit API (OTK/ProToolkit).
 */

#include "creo_bridge.h"

#ifdef _WIN32
#define NOMINMAX
#include <windows.h>
#endif

/* Creo Toolkit headers */
#include <ProToolkit.h>
#include <ProToolkitDll.h>
#include <pfcGlobal.h>
#include <pfcSession.h>
#include <pfcModel.h>
#include <pfcAssembly.h>
#include <pfcComponentFeat.h>
#include <pfcSolid.h>
#include <pfcFeature.h>
#include <pfcAxis.h>
#include <pfcCoordSys.h>
#include <pfcTransform.h>
#include <pfcMassProperty.h>
#include <pfcExport.h>

#include <wfcFeature.h>
#include <wfcElemIds.h>
#include <wfcGeometry.h>

#include <cstring>
#include <cstdio>

/* ============================================================================
 * Global State
 * ============================================================================ */

static bool g_initialized = false;
static char g_last_error[512] = {0};

/* ============================================================================
 * Error Handling
 * ============================================================================ */

static void SetError(const char* msg) {
    strncpy(g_last_error, msg, sizeof(g_last_error) - 1);
    g_last_error[sizeof(g_last_error) - 1] = '\0';
    fprintf(stderr, "[cl-creo2urdf Bridge] Error: %s\n", msg);
}

static void ClearError() {
    g_last_error[0] = '\0';
}

/* ============================================================================
 * Initialization
 * ============================================================================ */

extern "C" CREO_BRIDGE_API CreoError CreoBridge_Initialize(void) {
    if (g_initialized) {
        return CREO_OK;
    }

    /* Initialize ProToolkit */
    ProError err = ProEngineerStart(nullptr, nullptr);
    if (err != PRO_TOOLKIT_NO_ERROR) {
        SetError("Failed to start ProToolkit");
        return CREO_ERROR_GENERAL;
    }

    g_initialized = true;
    ClearError();
    return CREO_OK;
}

extern "C" CREO_BRIDGE_API CreoError CreoBridge_Shutdown(void) {
    if (!g_initialized) {
        return CREO_OK;
    }

    ProEngineerEnd();
    g_initialized = false;
    ClearError();
    return CREO_OK;
}

extern "C" CREO_BRIDGE_API int CreoBridge_IsInitialized(void) {
    return g_initialized ? 1 : 0;
}

/* ============================================================================
 * Session Functions
 * ============================================================================ */

extern "C" CREO_BRIDGE_API CreoHandle CreoBridge_GetSession(void) {
    if (!g_initialized) {
        SetError("Bridge not initialized");
        return nullptr;
    }

    pfcSession_ptr session = pfcGetProESession();
    return reinterpret_cast<CreoHandle>(session);
}

extern "C" CREO_BRIDGE_API CreoModelHandle CreoBridge_GetCurrentModel(void) {
    if (!g_initialized) {
        SetError("Bridge not initialized");
        return nullptr;
    }

    pfcSession_ptr session = pfcGetProESession();
    if (!session) {
        SetError("No active session");
        return nullptr;
    }

    try {
        pfcModel_ptr model = session->GetCurrentModel();
        return reinterpret_cast<CreoModelHandle>(model);
    } catch (...) {
        SetError("Failed to get current model");
        return nullptr;
    }
}

extern "C" CREO_BRIDGE_API CreoError CreoBridge_RetrieveModel(
    const char* filename, CreoModelHandle* model) {
    if (!g_initialized) {
        SetError("Bridge not initialized");
        return CREO_ERROR_NO_SESSION;
    }

    if (!filename || !model) {
        SetError("Invalid input parameters");
        return CREO_ERROR_INVALID_INPUT;
    }

    pfcSession_ptr session = pfcGetProESession();
    try {
        pfcModelDescriptor_ptr descr = pfcModelDescriptor::CreateFromFileName(
            ProStringToWstring(filename));
        pfcModel_ptr model_ptr = session->RetrieveModel(descr);
        *model = reinterpret_cast<CreoModelHandle>(model_ptr);
        ClearError();
        return CREO_OK;
    } catch (...) {
        SetError("Failed to retrieve model");
        return CREO_ERROR_NOT_FOUND;
    }
}

/* ============================================================================
 * Model Functions
 * ============================================================================ */

extern "C" CREO_BRIDGE_API CreoError CreoBridge_ModelGetType(
    CreoModelHandle model, CreoModelType* type) {
    if (!model || !type) {
        return CREO_ERROR_INVALID_INPUT;
    }

    try {
        pfcModel_ptr m = reinterpret_cast<pfcModel_ptr>(model);
        pfcModelType t = m->GetType();
        *type = (t == pfcMDL_ASSEMBLY) ? CREO_MDL_ASSEMBLY : CREO_MDL_PART;
        return CREO_OK;
    } catch (...) {
        SetError("Failed to get model type");
        return CREO_ERROR_GENERAL;
    }
}

extern "C" CREO_BRIDGE_API CreoError CreoBridge_ModelGetName(
    CreoModelHandle model, char* name, int max_len) {
    if (!model || !name || max_len <= 0) {
        return CREO_ERROR_INVALID_INPUT;
    }

    try {
        pfcModel_ptr m = reinterpret_cast<pfcModel_ptr>(model);
        std::string s(m->GetFullName());
        strncpy(name, s.c_str(), max_len - 1);
        name[max_len - 1] = '\0';
        return CREO_OK;
    } catch (...) {
        SetError("Failed to get model name");
        return CREO_ERROR_GENERAL;
    }
}

extern "C" CREO_BRIDGE_API CreoError CreoBridge_ModelGetFullName(
    CreoModelHandle model, char* name, int max_len) {
    /* Same as GetName for now */
    return CreoBridge_ModelGetName(model, name, max_len);
}

extern "C" CREO_BRIDGE_API int CreoBridge_ModelIsAssembly(CreoModelHandle model) {
    CreoModelType type;
    if (CreoBridge_ModelGetType(model, &type) != CREO_OK) {
        return 0;
    }
    return (type == CREO_MDL_ASSEMBLY) ? 1 : 0;
}

extern "C" CREO_BRIDGE_API int CreoBridge_ModelIsPart(CreoModelHandle model) {
    CreoModelType type;
    if (CreoBridge_ModelGetType(model, &type) != CREO_OK) {
        return 0;
    }
    return (type == CREO_MDL_PART) ? 1 : 0;
}

/* ============================================================================
 * Assembly Functions
 * ============================================================================ */

extern "C" CREO_BRIDGE_API CreoError CreoBridge_AssemblyGetComponentCount(
    CreoAssemblyHandle asm_handle, int* count) {
    if (!asm_handle || !count) {
        return CREO_ERROR_INVALID_INPUT;
    }

    try {
        pfcModel_ptr m = reinterpret_cast<pfcModel_ptr>(asm_handle);
        pfcModelItems_ptr features = m->ListItems(pfcModelItemType::pfcITEM_FEATURE);
        *count = features->getarraysize();
        return CREO_OK;
    } catch (...) {
        SetError("Failed to get component count");
        return CREO_ERROR_GENERAL;
    }
}

extern "C" CREO_BRIDGE_API CreoError CreoBridge_AssemblyGetComponent(
    CreoAssemblyHandle asm_handle, int index, CreoComponentHandle* comp) {
    if (!asm_handle || !comp) {
        return CREO_ERROR_INVALID_INPUT;
    }

    try {
        pfcModel_ptr m = reinterpret_cast<pfcModel_ptr>(asm_handle);
        pfcModelItems_ptr features = m->ListItems(pfcModelItemType::pfcITEM_FEATURE);
        if (index < 0 || index >= features->getarraysize()) {
            return CREO_ERROR_NOT_FOUND;
        }
        pfcFeature_ptr feat = pfcFeature::cast(features->get(index));
        *comp = reinterpret_cast<CreoComponentHandle>(feat);
        return CREO_OK;
    } catch (...) {
        SetError("Failed to get component");
        return CREO_ERROR_GENERAL;
    }
}

extern "C" CREO_BRIDGE_API CreoError CreoBridge_ComponentGetModel(
    CreoComponentHandle comp, CreoModelHandle* model) {
    if (!comp || !model) {
        return CREO_ERROR_INVALID_INPUT;
    }

    try {
        pfcComponentFeat_ptr c = pfcComponentFeat::cast(
            reinterpret_cast<pfcFeature_ptr>(comp));
        pfcModelDescriptor_ptr descr = c->GetModelDescr();
        pfcSession_ptr session = pfcGetProESession();
        pfcModel_ptr m = session->RetrieveModel(descr);
        *model = reinterpret_cast<CreoModelHandle>(m);
        return CREO_OK;
    } catch (...) {
        SetError("Failed to get component model");
        return CREO_ERROR_GENERAL;
    }
}

extern "C" CREO_BRIDGE_API CreoError CreoBridge_ComponentGetTransform(
    CreoComponentHandle comp, CreoTransform* transform) {
    if (!comp || !transform) {
        return CREO_ERROR_INVALID_INPUT;
    }

    try {
        pfcComponentFeat_ptr c = pfcComponentFeat::cast(
            reinterpret_cast<pfcFeature_ptr>(comp));

        /* Get component path and transform */
        pfcComponentPath_ptr path = pfcCreateComponentPath(
            pfcAssembly::cast(c->GetOwner()), c->GetId());

        pfcTransform3D_ptr trf = path->GetTransform(xtrue);

        /* Copy rotation matrix */
        pfcMatrix3D_ptr matrix = trf->GetMatrix();
        for (int i = 0; i < 3; i++) {
            for (int j = 0; j < 3; j++) {
                transform->rotation[i][j] = matrix->get(i, j);
            }
        }

        /* Copy translation */
        pfcPoint3D_ptr origin = trf->GetOrigin();
        transform->translation[0] = origin->get(0);
        transform->translation[1] = origin->get(1);
        transform->translation[2] = origin->get(2);

        return CREO_OK;
    } catch (...) {
        SetError("Failed to get component transform");
        return CREO_ERROR_GENERAL;
    }
}

/* ============================================================================
 * ElementTree Functions
 * ============================================================================ */

extern "C" CREO_BRIDGE_API CreoError CreoBridge_FeatureGetElementTree(
    CreoFeatureHandle feat, CreoElementTreeHandle* tree) {
    if (!feat || !tree) {
        return CREO_ERROR_INVALID_INPUT;
    }

    try {
        wfcWFeature_ptr wfeat = wfcWFeature::cast(
            reinterpret_cast<pfcFeature_ptr>(feat));

        wfcElementTree_ptr et = wfeat->GetElementTree(nullptr, wfcFEAT_EXTRACT_NO_OPTS);
        *tree = reinterpret_cast<CreoElementTreeHandle>(et);
        return CREO_OK;
    } catch (...) {
        SetError("Feature does not support element trees");
        return CREO_ERROR_FEATURE_UNSUPPORTED;
    }
}

extern "C" CREO_BRIDGE_API CreoError CreoBridge_ElementTreeFree(
    CreoElementTreeHandle tree) {
    /* Element trees are automatically managed */
    return CREO_OK;
}

extern "C" CREO_BRIDGE_API CreoError CreoBridge_ElementTreeGetConstraintType(
    CreoElementTreeHandle tree, CreoJointType* type) {
    if (!tree || !type) {
        return CREO_ERROR_INVALID_INPUT;
    }

    try {
        wfcElementTree_ptr t = reinterpret_cast<wfcElementTree_ptr>(tree);

        wfcElemPathItems_ptr elemItems = wfcElemPathItems::create();
        elemItems->append(wfcElemPathItem::Create(wfcELEM_PATH_ITEM_TYPE_ID,
                                                   wfcPRO_E_COMPONENT_SETS));
        elemItems->append(wfcElemPathItem::Create(wfcELEM_PATH_ITEM_TYPE_ID,
                                                   wfcPRO_E_COMPONENT_SET));
        elemItems->append(wfcElemPathItem::Create(wfcELEM_PATH_ITEM_TYPE_ID,
                                                   wfcPRO_E_COMPONENT_SET_TYPE));

        wfcElement_ptr element = t->GetElement(wfcElementPath::Create(elemItems));
        int constraint_type = element->GetValue()->GetIntValue();
        *type = static_cast<CreoJointType>(constraint_type);
        return CREO_OK;
    } catch (...) {
        SetError("Failed to get constraint type");
        return CREO_ERROR_GENERAL;
    }
}

extern "C" CREO_BRIDGE_API CreoError CreoBridge_ElementTreeGetParentName(
    CreoElementTreeHandle tree, char* name, int max_len) {
    if (!tree || !name || max_len <= 0) {
        return CREO_ERROR_INVALID_INPUT;
    }

    try {
        wfcElementTree_ptr t = reinterpret_cast<wfcElementTree_ptr>(tree);

        wfcElemPathItems_ptr elemItems = wfcElemPathItems::create();
        elemItems->append(wfcElemPathItem::Create(wfcELEM_PATH_ITEM_TYPE_ID,
                                                   wfcPRO_E_COMPONENT_MODEL));

        wfcElement_ptr element = t->GetElement(wfcElementPath::Create(elemItems));
        std::string s(element->GetSpecialValueElem()->GetComponentModel()->GetFullName());
        strncpy(name, s.c_str(), max_len - 1);
        name[max_len - 1] = '\0';
        return CREO_OK;
    } catch (...) {
        SetError("Failed to get parent name");
        return CREO_ERROR_GENERAL;
    }
}

extern "C" CREO_BRIDGE_API CreoError CreoBridge_ElementTreeGetChildName(
    CreoElementTreeHandle tree, char* name, int max_len) {
    /* For our use case, child name is retrieved similarly to parent */
    return CreoBridge_ElementTreeGetParentName(tree, name, max_len);
}

extern "C" CREO_BRIDGE_API CreoError CreoBridge_ElementTreeGetDatumName(
    CreoElementTreeHandle tree, char* name, int max_len) {
    if (!tree || !name || max_len <= 0) {
        return CREO_ERROR_INVALID_INPUT;
    }

    /* This requires parsing the element tree for the specific datum
     * Implementation depends on the specific constraint type */
    SetError("Datum name extraction requires constraint context");
    return CREO_ERROR_GENERAL;
}

extern "C" CREO_BRIDGE_API CreoError CreoBridge_ElementTreeGetTransform(
    CreoElementTreeHandle tree, CreoTransform* transform) {
    if (!tree || !transform) {
        return CREO_ERROR_INVALID_INPUT;
    }

    try {
        wfcElementTree_ptr t = reinterpret_cast<wfcElementTree_ptr>(tree);

        wfcElemPathItems_ptr elemItems = wfcElemPathItems::create();
        elemItems->append(wfcElemPathItem::Create(wfcELEM_PATH_ITEM_TYPE_ID,
                                                   wfcPRO_E_COMPONENT_INIT_POS));

        wfcElement_ptr element = t->GetElement(wfcElementPath::Create(elemItems));
        pfcTransform3D_ptr trf = element->GetValue()->GetTransformValue();

        /* Invert to get parent_H_child */
        trf->Invert();

        pfcMatrix3D_ptr matrix = trf->GetMatrix();
        pfcPoint3D_ptr origin = trf->GetOrigin();

        for (int i = 0; i < 3; i++) {
            for (int j = 0; j < 3; j++) {
                transform->rotation[i][j] = matrix->get(i, j);
            }
        }
        transform->translation[0] = origin->get(0);
        transform->translation[1] = origin->get(1);
        transform->translation[2] = origin->get(2);

        return CREO_OK;
    } catch (...) {
        SetError("Failed to get transform from element tree");
        return CREO_ERROR_GENERAL;
    }
}

extern "C" CREO_BRIDGE_API CreoError CreoBridge_ElementTreeGetLimits(
    CreoElementTreeHandle tree, double* min_limit, double* max_limit) {
    if (!tree || !min_limit || !max_limit) {
        return CREO_ERROR_INVALID_INPUT;
    }

    try {
        wfcElementTree_ptr t = reinterpret_cast<wfcElementTree_ptr>(tree);

        /* Get max limit */
        wfcElemPathItems_ptr elemItems = wfcElemPathItems::create();
        elemItems->append(wfcElemPathItem::Create(wfcELEM_PATH_ITEM_TYPE_ID,
                                                   wfcPRO_E_COMPONENT_SETS));
        elemItems->append(wfcElemPathItem::Create(wfcELEM_PATH_ITEM_TYPE_ID,
                                                   wfcPRO_E_COMPONENT_SET));
        elemItems->append(wfcElemPathItem::Create(wfcELEM_PATH_ITEM_TYPE_ID,
                                                   wfcPRO_E_COMPONENT_JAS_SETS));
        elemItems->append(wfcElemPathItem::Create(wfcELEM_PATH_ITEM_TYPE_ID,
                                                   wfcPRO_E_COMPONENT_JAS_SET));
        elemItems->append(wfcElemPathItem::Create(wfcELEM_PATH_ITEM_TYPE_ID,
                                                   wfcPRO_E_COMPONENT_JAS_MAX_LIMIT));
        elemItems->append(wfcElemPathItem::Create(wfcELEM_PATH_ITEM_TYPE_ID,
                                                   wfcPRO_E_COMPONENT_JAS_MAX_LIMIT_VAL));

        wfcElement_ptr element = t->GetElement(wfcElementPath::Create(elemItems));
        *max_limit = element->GetValue()->GetDoubleValue();

        /* Get min limit */
        elemItems->clear();
        elemItems->append(wfcElemPathItem::Create(wfcELEM_PATH_ITEM_TYPE_ID,
                                                   wfcPRO_E_COMPONENT_SETS));
        elemItems->append(wfcElemPathItem::Create(wfcELEM_PATH_ITEM_TYPE_ID,
                                                   wfcPRO_E_COMPONENT_SET));
        elemItems->append(wfcElemPathItem::Create(wfcELEM_PATH_ITEM_TYPE_ID,
                                                   wfcPRO_E_COMPONENT_JAS_SETS));
        elemItems->append(wfcElemPathItem::Create(wfcELEM_PATH_ITEM_TYPE_ID,
                                                   wfcPRO_E_COMPONENT_JAS_SET));
        elemItems->append(wfcElemPathItem::Create(wfcELEM_PATH_ITEM_TYPE_ID,
                                                   wfcPRO_E_COMPONENT_JAS_MIN_LIMIT));
        elemItems->append(wfcElemPathItem::Create(wfcELEM_PATH_ITEM_TYPE_ID,
                                                   wfcPRO_E_COMPONENT_JAS_MIN_LIMIT_VAL));

        element = t->GetElement(wfcElementPath::Create(elemItems));
        *min_limit = element->GetValue()->GetDoubleValue();

        return CREO_OK;
    } catch (...) {
        /* Limits may not be defined for all joints */
        *min_limit = -360.0;
        *max_limit = 360.0;
        return CREO_OK;
    }
}

extern "C" CREO_BRIDGE_API CreoError CreoBridge_ElementTreeGetJointInfo(
    CreoFeatureHandle feat, CreoJointInfo* info) {
    if (!feat || !info) {
        return CREO_ERROR_INVALID_INPUT;
    }

    memset(info, 0, sizeof(CreoJointInfo));

    try {
        CreoElementTreeHandle tree = nullptr;
        CreoError err = CreoBridge_FeatureGetElementTree(feat, &tree);
        if (err != CREO_OK) {
            return err;
        }

        /* Get constraint type */
        err = CreoBridge_ElementTreeGetConstraintType(tree, &info->joint_type);
        if (err != CREO_OK) {
            return err;
        }

        /* Get parent and child names */
        CreoBridge_ElementTreeGetParentName(tree, info->parent_link_name, 256);
        CreoBridge_ElementTreeGetChildName(tree, info->child_link_name, 256);

        /* Get limits */
        CreoBridge_ElementTreeGetLimits(tree, &info->min_limit, &info->max_limit);

        /* Datum name requires additional context - set to empty for now */
        info->datum_name[0] = '\0';

        return CREO_OK;
    } catch (...) {
        SetError("Failed to extract joint info");
        return CREO_ERROR_GENERAL;
    }
}

/* ============================================================================
 * Solid Functions
 * ============================================================================ */

extern "C" CREO_BRIDGE_API CreoSolidHandle CreoBridge_ModelAsSolid(
    CreoModelHandle model) {
    try {
        pfcModel_ptr m = reinterpret_cast<pfcModel_ptr>(model);
        pfcSolid_ptr s = pfcSolid::cast(m);
        return reinterpret_cast<CreoSolidHandle>(s);
    } catch (...) {
        return nullptr;
    }
}

extern "C" CREO_BRIDGE_API CreoError CreoBridge_SolidGetMassProperty(
    CreoSolidHandle solid, CreoMassProperty* props) {
    if (!solid || !props) {
        return CREO_ERROR_INVALID_INPUT;
    }

    try {
        pfcSolid_ptr s = reinterpret_cast<pfcSolid_ptr>(solid);
        pfcMassProperty_ptr mp = s->GetMassProperty();

        props->mass = mp->GetMass();
        props->volume = mp->GetVolume();

        pfcPoint3D_ptr com = mp->GetGravityCenter();
        props->com_x = com->get(0);
        props->com_y = com->get(1);
        props->com_z = com->get(2);

        pfcMatrix3D_ptr inertia = mp->GetCenterGravityInertiaTensor();
        props->inertia_xx = inertia->get(0, 0);
        props->inertia_xy = inertia->get(0, 1);
        props->inertia_xz = inertia->get(0, 2);
        props->inertia_yx = inertia->get(1, 0);
        props->inertia_yy = inertia->get(1, 1);
        props->inertia_yz = inertia->get(1, 2);
        props->inertia_zx = inertia->get(2, 0);
        props->inertia_zy = inertia->get(2, 1);
        props->inertia_zz = inertia->get(2, 2);

        return CREO_OK;
    } catch (...) {
        SetError("Failed to get mass property");
        return CREO_ERROR_GENERAL;
    }
}

extern "C" CREO_BRIDGE_API int CreoBridge_SolidIsSkeleton(CreoSolidHandle solid) {
    try {
        pfcSolid_ptr s = reinterpret_cast<pfcSolid_ptr>(solid);
        return s->GetIsSkeleton() ? 1 : 0;
    } catch (...) {
        return 0;
    }
}

/* ============================================================================
 * Datum Functions
 * ============================================================================ */

extern "C" CREO_BRIDGE_API CreoError CreoBridge_ModelGetAxisCount(
    CreoModelHandle model, int* count) {
    if (!model || !count) {
        return CREO_ERROR_INVALID_INPUT;
    }

    try {
        pfcModel_ptr m = reinterpret_cast<pfcModel_ptr>(model);
        pfcModelItems_ptr axes = m->ListItems(pfcModelItemType::pfcITEM_AXIS);
        *count = axes->getarraysize();
        return CREO_OK;
    } catch (...) {
        SetError("Failed to get axis count");
        return CREO_ERROR_GENERAL;
    }
}

extern "C" CREO_BRIDGE_API CreoError CreoBridge_ModelGetAxis(
    CreoModelHandle model, int index, CreoAxisHandle* axis) {
    if (!model || !axis) {
        return CREO_ERROR_INVALID_INPUT;
    }

    try {
        pfcModel_ptr m = reinterpret_cast<pfcModel_ptr>(model);
        pfcModelItems_ptr axes = m->ListItems(pfcModelItemType::pfcITEM_AXIS);
        if (index < 0 || index >= axes->getarraysize()) {
            return CREO_ERROR_NOT_FOUND;
        }
        *axis = reinterpret_cast<CreoAxisHandle>(axes->get(index));
        return CREO_OK;
    } catch (...) {
        SetError("Failed to get axis");
        return CREO_ERROR_GENERAL;
    }
}

extern "C" CREO_BRIDGE_API CreoError CreoBridge_AxisGetName(
    CreoAxisHandle axis, char* name, int max_len) {
    if (!axis || !name || max_len <= 0) {
        return CREO_ERROR_INVALID_INPUT;
    }

    try {
        pfcAxis_ptr a = reinterpret_cast<pfcAxis_ptr>(axis);
        std::string s(a->GetName());
        strncpy(name, s.c_str(), max_len - 1);
        name[max_len - 1] = '\0';
        return CREO_OK;
    } catch (...) {
        SetError("Failed to get axis name");
        return CREO_ERROR_GENERAL;
    }
}

extern "C" CREO_BRIDGE_API CreoError CreoBridge_AxisGetData(
    CreoAxisHandle axis, CreoAxisData* data) {
    if (!axis || !data) {
        return CREO_ERROR_INVALID_INPUT;
    }

    try {
        wfcWAxis_ptr waxis = wfcWAxis::cast(reinterpret_cast<pfcAxis_ptr>(axis));
        pfcCurveDescriptor_ptr curve = waxis->GetAxisData();
        pfcLineDescriptor_ptr line = pfcLineDescriptor::cast(curve);

        pfcPoint3D_ptr p1 = line->GetEnd1();
        pfcPoint3D_ptr p2 = line->GetEnd2();

        data->origin[0] = (p1->get(0) + p2->get(0)) / 2.0;
        data->origin[1] = (p1->get(1) + p2->get(1)) / 2.0;
        data->origin[2] = (p1->get(2) + p2->get(2)) / 2.0;

        double dx = p2->get(0) - p1->get(0);
        double dy = p2->get(1) - p1->get(1);
        double dz = p2->get(2) - p1->get(2);
        double len = sqrt(dx*dx + dy*dy + dz*dz);

        data->direction[0] = dx / len;
        data->direction[1] = dy / len;
        data->direction[2] = dz / len;
        data->length = len;

        return CREO_OK;
    } catch (...) {
        SetError("Failed to get axis data");
        return CREO_ERROR_GENERAL;
    }
}

extern "C" CREO_BRIDGE_API CreoError CreoBridge_ModelGetCsysCount(
    CreoModelHandle model, int* count) {
    if (!model || !count) {
        return CREO_ERROR_INVALID_INPUT;
    }

    try {
        pfcModel_ptr m = reinterpret_cast<pfcModel_ptr>(model);
        pfcModelItems_ptr csyss = m->ListItems(pfcModelItemType::pfcITEM_COORD_SYS);
        *count = csyss->getarraysize();
        return CREO_OK;
    } catch (...) {
        SetError("Failed to get csys count");
        return CREO_ERROR_GENERAL;
    }
}

extern "C" CREO_BRIDGE_API CreoError CreoBridge_ModelGetCsys(
    CreoModelHandle model, int index, CreoCsysHandle* csys) {
    if (!model || !csys) {
        return CREO_ERROR_INVALID_INPUT;
    }

    try {
        pfcModel_ptr m = reinterpret_cast<pfcModel_ptr>(model);
        pfcModelItems_ptr csyss = m->ListItems(pfcModelItemType::pfcITEM_COORD_SYS);
        if (index < 0 || index >= csyss->getarraysize()) {
            return CREO_ERROR_NOT_FOUND;
        }
        *csys = reinterpret_cast<CreoCsysHandle>(csyss->get(index));
        return CREO_OK;
    } catch (...) {
        SetError("Failed to get csys");
        return CREO_ERROR_GENERAL;
    }
}

extern "C" CREO_BRIDGE_API CreoError CreoBridge_CsysGetName(
    CreoCsysHandle csys, char* name, int max_len) {
    if (!csys || !name || max_len <= 0) {
        return CREO_ERROR_INVALID_INPUT;
    }

    try {
        pfcCoordSystem_ptr c = reinterpret_cast<pfcCoordSystem_ptr>(csys);
        std::string s(c->GetName());
        strncpy(name, s.c_str(), max_len - 1);
        name[max_len - 1] = '\0';
        return CREO_OK;
    } catch (...) {
        SetError("Failed to get csys name");
        return CREO_ERROR_GENERAL;
    }
}

extern "C" CREO_BRIDGE_API CreoError CreoBridge_CsysGetTransform(
    CreoCsysHandle csys, CreoTransform* transform) {
    if (!csys || !transform) {
        return CREO_ERROR_INVALID_INPUT;
    }

    try {
        pfcCoordSystem_ptr c = reinterpret_cast<pfcCoordSystem_ptr>(csys);
        pfcTransform3D_ptr trf = c->GetCoordSys();

        pfcMatrix3D_ptr matrix = trf->GetMatrix();
        pfcPoint3D_ptr origin = trf->GetOrigin();

        for (int i = 0; i < 3; i++) {
            for (int j = 0; j < 3; j++) {
                transform->rotation[i][j] = matrix->get(i, j);
            }
        }
        transform->translation[0] = origin->get(0);
        transform->translation[1] = origin->get(1);
        transform->translation[2] = origin->get(2);

        return CREO_OK;
    } catch (...) {
        SetError("Failed to get csys transform");
        return CREO_ERROR_GENERAL;
    }
}

/* ============================================================================
 * Mesh Export Functions
 * ============================================================================ */

extern "C" CREO_BRIDGE_API CreoError CreoBridge_ExportMeshSTLBinary(
    CreoModelHandle model, const char* csys_name,
    const char* output_file, int quality) {
    if (!model || !output_file) {
        return CREO_ERROR_INVALID_INPUT;
    }

    try {
        pfcModel_ptr m = reinterpret_cast<pfcModel_ptr>(model);

        pfcSTLBinaryExportInstructions_ptr instr =
            pfcSTLBinaryExportInstructions::Create(
                csys_name ? ProStringToWstring(csys_name) : L"");
        instr->SetQuality(quality);

        m->Export(ProStringToWstring(output_file),
                  pfcExportInstructions::cast(instr));

        return CREO_OK;
    } catch (...) {
        SetError("Failed to export STL binary mesh");
        return CREO_ERROR_EXPORT_FAILED;
    }
}

extern "C" CREO_BRIDGE_API CreoError CreoBridge_ExportMeshSTLAscii(
    CreoModelHandle model, const char* csys_name,
    const char* output_file, int quality) {
    if (!model || !output_file) {
        return CREO_ERROR_INVALID_INPUT;
    }

    try {
        pfcModel_ptr m = reinterpret_cast<pfcModel_ptr>(model);

        pfcSTLASCIIExportInstructions_ptr instr =
            pfcSTLASCIIExportInstructions::Create(
                csys_name ? ProStringToWstring(csys_name) : L"");
        instr->SetQuality(quality);

        m->Export(ProStringToWstring(output_file),
                  pfcExportInstructions::cast(instr));

        return CREO_OK;
    } catch (...) {
        SetError("Failed to export STL ASCII mesh");
        return CREO_ERROR_EXPORT_FAILED;
    }
}

extern "C" CREO_BRIDGE_API CreoError CreoBridge_ExportMeshSTEP(
    CreoModelHandle model, const char* output_file) {
    if (!model || !output_file) {
        return CREO_ERROR_INVALID_INPUT;
    }

    try {
        pfcModel_ptr m = reinterpret_cast<pfcModel_ptr>(model);
        m->ExportIntf3D(ProStringToWstring(output_file),
                        pfcExportType::pfcEXPORT_STEP);
        return CREO_OK;
    } catch (...) {
        SetError("Failed to export STEP mesh");
        return CREO_ERROR_EXPORT_FAILED;
    }
}

/* ============================================================================
 * Error Handling
 * ============================================================================ */

extern "C" CREO_BRIDGE_API const char* CreoBridge_GetLastError(void) {
    return g_last_error;
}

extern "C" CREO_BRIDGE_API void CreoBridge_ClearError(void) {
    ClearError();
}

extern "C" CREO_BRIDGE_API const char* CreoBridge_GetErrorString(CreoError error) {
    switch (error) {
        case CREO_OK: return "Success";
        case CREO_ERROR_GENERAL: return "General error";
        case CREO_ERROR_NOT_FOUND: return "Not found";
        case CREO_ERROR_INVALID_INPUT: return "Invalid input";
        case CREO_ERROR_NO_SESSION: return "No session";
        case CREO_ERROR_NO_MODEL: return "No model";
        case CREO_ERROR_FEATURE_UNSUPPORTED: return "Feature unsupported";
        case CREO_ERROR_EXPORT_FAILED: return "Export failed";
        default: return "Unknown error";
    }
}

/* ============================================================================
 * Utility Functions
 * ============================================================================ */

extern "C" CREO_BRIDGE_API const char* CreoBridge_GetCreoVersion(void) {
    static char version[64];
    try {
        ProMdl model;
        ProVersion version_info;
        if (ProMdlCurrentGet(&model) == PRO_TOOLKIT_NO_ERROR) {
            ProMdlVersionGet(model, &version_info);
            sprintf(version, "%d.%d.%d.%d",
                    version_info.major, version_info.minor,
                    version_info.version, version_info.release);
            return version;
        }
    } catch (...) {}
    return "Unknown";
}

extern "C" CREO_BRIDGE_API int CreoBridge_IsCreoRunning(void) {
    try {
        pfcSession_ptr session = pfcGetProESession();
        return (session != nullptr) ? 1 : 0;
    } catch (...) {
        return 0;
    }
}
