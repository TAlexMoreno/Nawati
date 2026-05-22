#include "whisper.h"
#include <string>
#include <mutex>
#include <thread>

std::mutex g_log_mutex;
std::string g_last_whisper_error;
std::string g_last_transcription_result;
bool g_debug_mode = false;

// --- INICIO DE MANEJO DE LOGS MULTIPLATAFORMA ---
#ifdef __ANDROID__
// Si el compilador es el NDK de Android, usamos sus logs nativos
#include <android/log.h>
#define LOGI(...)                                                             \
    do                                                                        \
    {                                                                         \
        if (g_debug_mode)                                                     \
            __android_log_print(ANDROID_LOG_INFO, "WhisperCPP", __VA_ARGS__); \
    } while (0)
#else
// Si es Visual Studio, iOS, o Windows, usamos el estándar de C
#include <stdio.h>
#define LOGI(...)                   \
    do                              \
    {                               \
        if (g_debug_mode)           \
        {                           \
            printf("WhisperCPP: "); \
            printf(__VA_ARGS__);    \
            printf("\n");           \
        }                           \
    } while (0)
#endif
// --- FIN DE MANEJO DE LOGS ---

void whisper_log_callback(ggml_log_level level, const char *text, void *user_data)
{
    if (level >= GGML_LOG_LEVEL_ERROR && text != nullptr)
    {
        std::lock_guard<std::mutex> lock(g_log_mutex);
        g_last_whisper_error += text;
    }
}
const char *get_last_whisper_error()
{
    std::lock_guard<std::mutex> lock(g_log_mutex);
    return g_last_whisper_error.empty() ? "Unknown whisper error" : g_last_whisper_error.c_str();
}

void clear_last_whisper_error()
{
    std::lock_guard<std::mutex> lock(g_log_mutex);
    g_last_whisper_error.clear();
}

extern "C"
{
    __attribute__((visibility("default"))) __attribute__((used)) struct whisper_context *nawati_whisper_init(const char *model_path, bool debug_mode)
    {
        g_debug_mode = debug_mode;
        LOGI("Iniciando carga de modelo: %s", model_path);
        struct whisper_context_params cparams = whisper_context_default_params();
        return whisper_init_from_file_with_params(model_path, cparams);
    }

    __attribute__((visibility("default"))) __attribute__((used))
    const char *
    nawati_whisper_transcribe(
        struct whisper_context *ctx,
        const float *pcmf32,
        int pcmf32_len)
    {
        if (ctx == nullptr)
            return "ERROR: Context nulo";

        LOGI("Procesando %d samples de audio", pcmf32_len);

        whisper_full_params params = whisper_full_default_params(WHISPER_SAMPLING_GREEDY);
        params.language = "es";
        params.no_timestamps = true;

        int max_threads = std::thread::hardware_concurrency();
        params.n_threads = max_threads > 6 ? 6 : max_threads;

        LOGI("Usando %d de %d threads para la transcripción", params.n_threads, max_threads);

        // Banderas para que deje de alucinar
        params.no_context = true;     // Evita el bucle de repetir la misma palabra
        params.single_segment = true; // Fuerza a resumir en un solo bloque
        params.print_special = false; // Evita tokens ocultos
        params.audio_ctx = 512;

        whisper_log_set(whisper_log_callback, nullptr);
        clear_last_whisper_error();

        int ret = whisper_full(ctx, params, pcmf32, pcmf32_len);
        if (ret != 0)
        {
            g_last_transcription_result = get_last_whisper_error();
            LOGI("whisper_full returned error code %d and error message: %s", ret, g_last_transcription_result.c_str());
            return g_last_transcription_result.c_str();
        }

        int n_segments = whisper_full_n_segments(ctx);
        g_last_transcription_result.clear();
        for (int i = 0; i < n_segments; ++i)
        {
            g_last_transcription_result += whisper_full_get_segment_text(ctx, i);
        }

        LOGI("Texto generado: %s", g_last_transcription_result.c_str());

        return g_last_transcription_result.c_str();
    }

    __attribute__((visibility("default"))) __attribute__((used)) void nawati_whisper_free(struct whisper_context *ctx)
    {
        if (ctx != nullptr)
        {
            whisper_free(ctx);
            ctx = nullptr; // Asegura que el puntero quede nulo en C++
        }
    }
}