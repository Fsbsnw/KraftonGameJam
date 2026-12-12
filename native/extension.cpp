#include "gdextension_interface.h"
#include "knight.hpp"

// Godot 4.8, 64-bit standard precision. The engine owns every Variant.
namespace {
GDExtensionInterfaceGetProcAddress resolve;
GDExtensionClassLibraryPtr library;
#define API(Type, name) reinterpret_cast<GDExtensionInterface##Type>(resolve(name))
constexpr auto bytes = GDEXTENSION_VARIANT_TYPE_PACKED_BYTE_ARRAY;
constexpr auto integer = GDEXTENSION_VARIANT_TYPE_INT;
constexpr auto real = GDEXTENSION_VARIANT_TYPE_FLOAT;
struct Name {
    void *data;
    explicit Name(const char *text) {
        API(StringNameNewWithLatin1Chars, "string_name_new_with_latin1_chars")(this, text, false);
    }
    ~Name() {
        API(VariantGetPtrDestructor,
            "variant_get_ptr_destructor")(GDEXTENSION_VARIANT_TYPE_STRING_NAME)(this);
    }
};

void render(void *, void *, const GDExtensionConstVariantPtr *args, GDExtensionInt count,
            GDExtensionVariantPtr result, GDExtensionCallError *error) {
    auto type = API(VariantGetType, "variant_get_type");
    auto read = API(GetVariantToTypeConstructor, "get_variant_to_type_constructor");
    auto destroy = API(VariantDestroy, "variant_destroy");
    auto fail = [&]() {
        API(VariantNewNil, "variant_new_nil")(result);
        error->error = GDEXTENSION_CALL_ERROR_INVALID_METHOD;
    };
    if (count != 4 || type(args[0]) != integer || type(args[1]) != integer || type(args[2]) != real ||
        type(args[3]) != real)
        return fail();
    int64_t tick, run;
    double swing, rear;
    read(integer)(&tick, const_cast<void *>(args[0]));
    read(integer)(&run, const_cast<void *>(args[1]));
    read(real)(&swing, const_cast<void *>(args[2]));
    read(real)(&rear, const_cast<void *>(args[3]));
    if (!(swing >= 0 && swing <= 1 && rear >= 0 && rear <= 1))
        return fail();

    API(VariantConstruct, "variant_construct")(bytes, result, nullptr, 0, error);
    if (error->error != GDEXTENSION_CALL_OK)
        return;
    Name resize("resize");
    alignas(8) unsigned char size_arg[32], status[32];
    int64_t length = 160 * 96 * 4;
    API(GetVariantFromTypeConstructor, "get_variant_from_type_constructor")(integer)(size_arg, &length);
    const void *argv[] = {size_arg};
    API(VariantCall, "variant_call")(result, &resize, argv, 1, status, error);
    destroy(size_arg);
    int64_t code = -1;
    if (type(status) == integer)
        read(integer)(&code, status);
    destroy(status);
    if (code != 0 || error->error != GDEXTENSION_CALL_OK)
        return;
    auto data = API(GetVariantGetInternalPtrFunc, "variant_get_ptr_internal_getter")(bytes)(result);
    auto pixels = API(PackedByteArrayOperatorIndex, "packed_byte_array_operator_index")(data, 0);
    if (pixels)
        knight::Frame{reinterpret_cast<uint32_t *>(pixels)}.draw(int(tick % 480), run != 0, swing, rear);
}

void init(void *, GDExtensionInitializationLevel level) {
    if (level != GDEXTENSION_INITIALIZATION_SCENE)
        return;
    Name cls("BattleKnightRaster"), parent("RefCounted"), method("render"), empty("");
    GDExtensionClassCreationInfo6 info{};
    info.is_abstract = true;
    info.is_exposed = true;
    info.free_instance_func = [](void *, void *) {};
    API(ClassdbRegisterExtensionClass6, "classdb_register_extension_class6")(library, &cls, &parent, &info);
    GDExtensionPropertyInfo output{};
    output.type = bytes;
    output.name = &empty;
    output.class_name = &empty;
    void *hint = nullptr;
    output.hint_string = &hint;
    GDExtensionClassMethodInfo m{};
    m.name = &method;
    m.method_flags =
        GDEXTENSION_METHOD_FLAG_STATIC | GDEXTENSION_METHOD_FLAG_VARARG | GDEXTENSION_METHOD_FLAG_NORMAL;
    m.call_func = render;
    m.has_return_value = true;
    m.return_value_info = &output;
    API(ClassdbRegisterExtensionClassMethod, "classdb_register_extension_class_method")(library, &cls, &m);
}
void shutdown(void *, GDExtensionInitializationLevel level) {
    if (level != GDEXTENSION_INITIALIZATION_SCENE)
        return;
    Name cls("BattleKnightRaster");
    API(ClassdbUnregisterExtensionClass, "classdb_unregister_extension_class")(library, &cls);
}
} // namespace

extern "C" __declspec(dllexport) GDExtensionBool battle_init(GDExtensionInterfaceGetProcAddress get,
                                                             GDExtensionClassLibraryPtr lib,
                                                             GDExtensionInitialization *out) {
    resolve = get;
    library = lib;
    out->minimum_initialization_level = GDEXTENSION_INITIALIZATION_SCENE;
    out->initialize = init;
    out->deinitialize = shutdown;
    return true;
}
