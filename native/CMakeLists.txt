cmake_minimum_required(VERSION 3.4.1)

# Forzar optimización extrema
set(CMAKE_BUILD_TYPE Release)
set(CMAKE_C_FLAGS "${CMAKE_C_FLAGS} -O3 -flto -DNDEBUG")
set(CMAKE_CXX_FLAGS "${CMAKE_CXX_FLAGS} -O3 -flto -DNDEBUG")

# Habilitar instrucciones ARM NEON (crucial para matrices matemáticas)
if(${CMAKE_ANDROID_ARCH_ABI} STREQUAL "arm64-v8a" OR ${CMAKE_ANDROID_ARCH_ABI} STREQUAL "armeabi-v7a")
    set(CMAKE_C_FLAGS "${CMAKE_C_FLAGS} -mfpu=neon")
    set(CMAKE_CXX_FLAGS "${CMAKE_CXX_FLAGS} -mfpu=neon")
endif()


project(nawati_native)
# Agregamos el código fuente de Whisper
add_subdirectory(whisper_cpp)
# Compilamos nuestra propia librería compartida
add_library(nawati_whisper SHARED 
    whisper_bridge.cpp
)
# Enlazamos la librería principal de whisper.cpp a nuestro puente
target_link_libraries(nawati_whisper whisper)

if(ANDROID)
    target_link_libraries(nawati_whisper log)
endif()