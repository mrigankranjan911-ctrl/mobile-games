// Rainmaker photo picker: lets the player choose their own portrait from the phone.
// Lua: photopicker.available() -> bool; photopicker.pick(dest_path) -> bool;
//      photopicker.poll() -> "idle" | "picking" | "done" | "failed"
#define LIB_NAME "PhotoPicker"
#define MODULE_NAME "photopicker"

#include <dmsdk/sdk.h>
#include <assert.h>

#if defined(DM_PLATFORM_ANDROID)
#include <dmsdk/dlib/android.h>

static jclass PickerClass(JNIEnv* env)
{
    jclass cls = dmAndroid::LoadClass(env, "com.mrigank.photopicker.PhotoPicker");
    if (env->ExceptionCheck()) { env->ExceptionClear(); return 0; }
    return cls;
}

static int Available(lua_State* L)
{
    lua_pushboolean(L, 1);
    return 1;
}

static int Pick(lua_State* L)
{
    const char* dest = luaL_checkstring(L, 1);
    dmAndroid::ThreadAttacher attacher;
    JNIEnv* env = attacher.GetEnv();
    jclass cls = PickerClass(env);
    if (!cls) { lua_pushboolean(L, 0); return 1; }
    jmethodID pick = env->GetStaticMethodID(cls, "pick", "(Landroid/app/Activity;Ljava/lang/String;)V");
    if (env->ExceptionCheck() || !pick) { env->ExceptionClear(); lua_pushboolean(L, 0); return 1; }
    jstring jdest = env->NewStringUTF(dest);
    env->CallStaticVoidMethod(cls, pick, dmGraphics::GetNativeAndroidActivity(), jdest);
    env->DeleteLocalRef(jdest);
    bool failed = env->ExceptionCheck();
    if (failed) env->ExceptionClear();
    lua_pushboolean(L, failed ? 0 : 1);
    return 1;
}

static int Poll(lua_State* L)
{
    dmAndroid::ThreadAttacher attacher;
    JNIEnv* env = attacher.GetEnv();
    int state = 3;
    jclass cls = PickerClass(env);
    if (cls)
    {
        jmethodID poll = env->GetStaticMethodID(cls, "poll", "()I");
        if (env->ExceptionCheck() || !poll) env->ExceptionClear();
        else
        {
            state = env->CallStaticIntMethod(cls, poll);
            if (env->ExceptionCheck()) { env->ExceptionClear(); state = 3; }
        }
    }
    static const char* names[] = { "idle", "picking", "done", "failed" };
    lua_pushstring(L, names[(state >= 0 && state <= 3) ? state : 3]);
    return 1;
}

#else

static int Available(lua_State* L) { lua_pushboolean(L, 0); return 1; }
static int Pick(lua_State* L) { lua_pushboolean(L, 0); return 1; }
static int Poll(lua_State* L) { lua_pushstring(L, "idle"); return 1; }

#endif

static const luaL_reg Module_methods[] =
{
    { "available", Available },
    { "pick", Pick },
    { "poll", Poll },
    { 0, 0 }
};

static void LuaInit(lua_State* L)
{
    int top = lua_gettop(L);
    luaL_register(L, MODULE_NAME, Module_methods);
    lua_pop(L, 1);
    assert(top == lua_gettop(L));
}

static dmExtension::Result AppInitializePhotoPicker(dmExtension::AppParams* params) { return dmExtension::RESULT_OK; }
static dmExtension::Result InitializePhotoPicker(dmExtension::Params* params)
{
    LuaInit(params->m_L);
    return dmExtension::RESULT_OK;
}
static dmExtension::Result AppFinalizePhotoPicker(dmExtension::AppParams* params) { return dmExtension::RESULT_OK; }
static dmExtension::Result FinalizePhotoPicker(dmExtension::Params* params) { return dmExtension::RESULT_OK; }

DM_DECLARE_EXTENSION(PhotoPicker, LIB_NAME, AppInitializePhotoPicker, AppFinalizePhotoPicker, InitializePhotoPicker, 0, 0, FinalizePhotoPicker)
