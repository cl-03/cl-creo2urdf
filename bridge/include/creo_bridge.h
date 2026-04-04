/*
 * Creo Toolkit C Bridge Header
 *
 * This header defines the C interface to Creo Toolkit for cl-creo2urdf.
 * The actual implementation wraps the C++ Creo Toolkit API.
 */

#ifndef CREO_BRIDGE_H
#define CREO_BRIDGE_H

#ifdef _WIN32
    #ifdef CREO_BRIDGE_EXPORTS
        #define CREO_BRIDGE_API __declspec(dllexport)
    #else
        #define CREO_BRIDGE_API __declspec(dllimport)
    #endif
#else
    #define CREO_BRIDGE_API
#endif

#ifdef __cplusplus
extern "C" {
#endif

#include <stdint.h>

/* ============================================================================
 * Type Definitions
 * ============================================================================ */

/* Opaque handles for Creo objects */
typedef void* CreoHandle;
typedef void* CreoModelHandle;
typedef void* CreoAssemblyHandle;
typedef void* CreoFeatureHandle;
typedef void* CreoComponentHandle;
typedef void* CreoSolidHandle;
typedef void* CreoAxisHandle;
typedef void* CreoCsysHandle;
typedef void* CreoTransformHandle;
typedef void* CreoMassPropertyHandle;
typedef void* CreoElementTreeHandle;

/* Error codes */
typedef enum {
    CREO_OK = 0,
    CREO_ERROR_GENERAL = -1,
    CREO_ERROR_NOT_FOUND = -2,
    CREO_ERROR_INVALID_INPUT = -3,
    CREO_ERROR_NO_SESSION = -4,
    CREO_ERROR_NO_MODEL = -5,
    CREO_ERROR_FEATURE_UNSUPPORTED = -6,
    CREO_ERROR_EXPORT_FAILED = -7
} CreoError;

/* Feature types */
typedef enum {
    CREO_FEAT_UNKNOWN = 0,
    CREO_FEAT_COMPONENT = 200,
    CREO_FEAT_AXIS = 7,
    CREO_FEAT_CSYS = 8
} CreoFeatureType;

/* Model types */
typedef enum {
    CREO_MDL_PART = 1,
    CREO_MDL_ASSEMBLY = 2
} CreoModelType;

/* Joint/Constraint types */
typedef enum {
    CREO_JOINT_NONE = -1,
    CREO_JOINT_REVOLUTE = 21,      /* Pin joint */
    CREO_JOINT_PRISMATIC = 12,     /* Slider joint */
    CREO_JOINT_SPHERICAL = 14,     /* Ball joint */
    CREO_JOINT_FIXED = 5,          /* Fixed/Weld */
    CREO_JOINT_CYLINDRICAL = 7,    /* Cylindrical */
    CREO_JOINT_PLANAR = 25         /* Planar */
} CreoJointType;

/* Mass property structure */
typedef struct {
    double mass;
    double volume;
    double com_x, com_y, com_z;
    double inertia_xx, inertia_xy, inertia_xz;
    double inertia_yx, inertia_yy, inertia_yz;
    double inertia_zx, inertia_zy, inertia_zz;
} CreoMassProperty;

/* Transform structure (4x4 homogeneous matrix) */
typedef struct {
    double rotation[3][3];
    double translation[3];
} CreoTransform;

/* Axis data structure */
typedef struct {
    double origin[3];
    double direction[3];
    double length;
} CreoAxisData;

/* Joint information structure */
typedef struct {
    char datum_name[256];
    char parent_link_name[256];
    char child_link_name[256];
    CreoJointType joint_type;
    double min_limit;
    double max_limit;
    double damping;
    double friction;
} CreoJointInfo;

/* Export options structure */
typedef struct {
    char yaml_file[512];
    char csv_file[512];
    char output_dir[512];
    char robot_name[128];
    int mesh_format;           /* 0=STL_BINARY, 1=STL_ASCII, 2=STEP */
    int mesh_quality;          /* 1-10 */
    double scale[3];
    int export_meshes;
    int warnings_are_fatal;
    int numerical_precision;
} CreoExportOptions;

/* ============================================================================
 * Initialization Functions
 * ============================================================================ */

/* Initialize Creo Toolkit bridge. Must be called before any other function. */
CREO_BRIDGE_API CreoError CreoBridge_Initialize(void);

/* Shutdown Creo Toolkit bridge. Must be called when done. */
CREO_BRIDGE_API CreoError CreoBridge_Shutdown(void);

/* Check if bridge is initialized */
CREO_BRIDGE_API int CreoBridge_IsInitialized(void);

/* ============================================================================
 * Session Functions
 * ============================================================================ */

/* Get the current Creo session */
CREO_BRIDGE_API CreoHandle CreoBridge_GetSession(void);

/* Get the current active model */
CREO_BRIDGE_API CreoModelHandle CreoBridge_GetCurrentModel(void);

/* Retrieve a model by file name */
CREO_BRIDGE_API CreoError CreoBridge_RetrieveModel(const char* filename,
                                                    CreoModelHandle* model);

/* ============================================================================
 * Model Functions
 * ============================================================================ */

/* Get model type (part or assembly) */
CREO_BRIDGE_API CreoError CreoBridge_ModelGetType(CreoModelHandle model,
                                                   CreoModelType* type);

/* Get model name */
CREO_BRIDGE_API CreoError CreoBridge_ModelGetName(CreoModelHandle model,
                                                   char* name, int max_len);

/* Get model full name with extension */
CREO_BRIDGE_API CreoError CreoBridge_ModelGetFullName(CreoModelHandle model,
                                                       char* name, int max_len);

/* Check if model is an assembly */
CREO_BRIDGE_API int CreoBridge_ModelIsAssembly(CreoModelHandle model);

/* Check if model is a part */
CREO_BRIDGE_API int CreoBridge_ModelIsPart(CreoModelHandle model);

/* ============================================================================
 * Assembly Functions
 * ============================================================================ */

/* Get number of components in assembly */
CREO_BRIDGE_API CreoError CreoBridge_AssemblyGetComponentCount(
    CreoAssemblyHandle asm_handle, int* count);

/* Get component at index */
CREO_BRIDGE_API CreoError CreoBridge_AssemblyGetComponent(
    CreoAssemblyHandle asm_handle, int index, CreoComponentHandle* comp);

/* Get component's model */
CREO_BRIDGE_API CreoError CreoBridge_ComponentGetModel(
    CreoComponentHandle comp, CreoModelHandle* model);

/* Get component transform */
CREO_BRIDGE_API CreoError CreoBridge_ComponentGetTransform(
    CreoComponentHandle comp, CreoTransform* transform);

/* ============================================================================
 * Feature Functions
 * ============================================================================ */

/* Get number of features in model */
CREO_BRIDGE_API CreoError CreoBridge_ModelGetFeatureCount(
    CreoModelHandle model, int* count);

/* Get feature at index */
CREO_BRIDGE_API CreoError CreoBridge_ModelGetFeature(
    CreoModelHandle model, int index, CreoFeatureHandle* feat);

/* Get feature type */
CREO_BRIDGE_API CreoError CreoBridge_FeatureGetType(
    CreoFeatureHandle feat, CreoFeatureType* type);

/* Get feature name */
CREO_BRIDGE_API CreoError CreoBridge_FeatureGetName(
    CreoFeatureHandle feat, char* name, int max_len);

/* Get feature ID */
CREO_BRIDGE_API CreoError CreoBridge_FeatureGetId(
    CreoFeatureHandle feat, int* id);

/* ============================================================================
 * ElementTree Functions
 * ============================================================================ */

/* Get element tree from a component feature */
CREO_BRIDGE_API CreoError CreoBridge_FeatureGetElementTree(
    CreoFeatureHandle feat, CreoElementTreeHandle* tree);

/* Free element tree */
CREO_BRIDGE_API CreoError CreoBridge_ElementTreeFree(
    CreoElementTreeHandle tree);

/* Get constraint type from element tree */
CREO_BRIDGE_API CreoError CreoBridge_ElementTreeGetConstraintType(
    CreoElementTreeHandle tree, CreoJointType* type);

/* Get parent link name from element tree */
CREO_BRIDGE_API CreoError CreoBridge_ElementTreeGetParentName(
    CreoElementTreeHandle tree, char* name, int max_len);

/* Get child link name from element tree */
CREO_BRIDGE_API CreoError CreoBridge_ElementTreeGetChildName(
    CreoElementTreeHandle tree, char* name, int max_len);

/* Get datum name from element tree */
CREO_BRIDGE_API CreoError CreoBridge_ElementTreeGetDatumName(
    CreoElementTreeHandle tree, char* name, int max_len);

/* Get transform from element tree */
CREO_BRIDGE_API CreoError CreoBridge_ElementTreeGetTransform(
    CreoElementTreeHandle tree, CreoTransform* transform);

/* Get joint limits from element tree */
CREO_BRIDGE_API CreoError CreoBridge_ElementTreeGetLimits(
    CreoElementTreeHandle tree, double* min_limit, double* max_limit);

/* Extract joint info from element tree */
CREO_BRIDGE_API CreoError CreoBridge_ElementTreeGetJointInfo(
    CreoFeatureHandle feat, CreoJointInfo* info);

/* ============================================================================
 * Solid Functions
 * ============================================================================ */

/* Cast model to solid */
CREO_BRIDGE_API CreoSolidHandle CreoBridge_ModelAsSolid(CreoModelHandle model);

/* Get mass properties of a solid */
CREO_BRIDGE_API CreoError CreoBridge_SolidGetMassProperty(
    CreoSolidHandle solid, CreoMassProperty* props);

/* Check if solid is a skeleton */
CREO_BRIDGE_API int CreoBridge_SolidIsSkeleton(CreoSolidHandle solid);

/* ============================================================================
 * Datum Functions
 * ============================================================================ */

/* Get number of axes in model */
CREO_BRIDGE_API CreoError CreoBridge_ModelGetAxisCount(
    CreoModelHandle model, int* count);

/* Get axis at index */
CREO_BRIDGE_API CreoError CreoBridge_ModelGetAxis(
    CreoModelHandle model, int index, CreoAxisHandle* axis);

/* Get axis name */
CREO_BRIDGE_API CreoError CreoBridge_AxisGetName(
    CreoAxisHandle axis, char* name, int max_len);

/* Get axis data (origin, direction) */
CREO_BRIDGE_API CreoError CreoBridge_AxisGetData(
    CreoAxisHandle axis, CreoAxisData* data);

/* Get number of coordinate systems in model */
CREO_BRIDGE_API CreoError CreoBridge_ModelGetCsysCount(
    CreoModelHandle model, int* count);

/* Get csys at index */
CREO_BRIDGE_API CreoError CreoBridge_ModelGetCsys(
    CreoModelHandle model, int index, CreoCsysHandle* csys);

/* Get csys name */
CREO_BRIDGE_API CreoError CreoBridge_CsysGetName(
    CreoCsysHandle csys, char* name, int max_len);

/* Get csys transform */
CREO_BRIDGE_API CreoError CreoBridge_CsysGetTransform(
    CreoCsysHandle csys, CreoTransform* transform);

/* ============================================================================
 * Mesh Export Functions
 * ============================================================================ */

/* Export mesh to STL binary format */
CREO_BRIDGE_API CreoError CreoBridge_ExportMeshSTLBinary(
    CreoModelHandle model, const char* csys_name,
    const char* output_file, int quality);

/* Export mesh to STL ASCII format */
CREO_BRIDGE_API CreoError CreoBridge_ExportMeshSTLAscii(
    CreoModelHandle model, const char* csys_name,
    const char* output_file, int quality);

/* Export mesh to STEP format */
CREO_BRIDGE_API CreoError CreoBridge_ExportMeshSTEP(
    CreoModelHandle model, const char* output_file);

/* ============================================================================
 * Error Handling
 * ============================================================================ */

/* Get last error message */
CREO_BRIDGE_API const char* CreoBridge_GetLastError(void);

/* Clear last error */
CREO_BRIDGE_API void CreoBridge_ClearError(void);

/* Get error string for error code */
CREO_BRIDGE_API const char* CreoBridge_GetErrorString(CreoError error);

/* ============================================================================
 * Utility Functions
 * ============================================================================ */

/* Get Creo version string */
CREO_BRIDGE_API const char* CreoBridge_GetCreoVersion(void);

/* Check if Creo is running */
CREO_BRIDGE_API int CreoBridge_IsCreoRunning(void);

#ifdef __cplusplus
}
#endif

#endif /* CREO_BRIDGE_H */
