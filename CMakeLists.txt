cmake_minimum_required(VERSION 3.16)
project(ev_sentinel LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

option(HAL_MOCK "Build for native Linux/macOS with mock/sim HAL" ON)
option(EVS_PROFILE_BENCH "Use bench profile limits (0.1 ohm INA219 / PSU)" OFF)

if(EVS_PROFILE_BENCH)
    add_compile_definitions(EVS_PROFILE_BENCH=1)
endif()

if(CMAKE_SYSTEM_NAME STREQUAL "QNX")
    set(HAL_MOCK OFF CACHE BOOL "Disable mock on QNX" FORCE)
endif()

add_compile_options(-Wall -Wextra -Wpedantic)

include_directories(
    ${CMAKE_CURRENT_SOURCE_DIR}/include
    ${CMAKE_CURRENT_SOURCE_DIR}/third_party
)

set(COMMON_SOURCES
    src/common/logger.cpp
    src/hal/hal_mock.cpp
    src/hal/hal_sim.cpp
    src/hal/hal_qnx.cpp
    src/hal/hal_factory.cpp
)

if(CMAKE_SYSTEM_NAME STREQUAL "QNX")
    list(APPEND COMMON_SOURCES src/common/ipc_qnx.cpp)
else()
    list(APPEND COMMON_SOURCES src/common/ipc_posix.cpp)
endif()

add_library(evs_core STATIC
    ${COMMON_SOURCES}
    src/supervisor/detect.cpp
    src/supervisor/fsm.cpp
)

if(CMAKE_SYSTEM_NAME STREQUAL "QNX")
    target_link_libraries(evs_core PUBLIC slog2 socket)
else()
    target_link_libraries(evs_core PUBLIC pthread)
endif()

# 1. ev_sentinel (supervisor)
add_executable(ev_sentinel src/supervisor/main.cpp)
target_link_libraries(ev_sentinel PRIVATE evs_core)

# 2. main_bms (simulated main BMS app)
add_executable(main_bms src/main_bms/main.cpp)
target_link_libraries(main_bms PRIVATE evs_core)

# 3. faultctl (fault injection CLI)
add_executable(faultctl src/faultctl/main.cpp)
target_link_libraries(faultctl PRIVATE evs_core)

# 4. dashboard (HTTP server + TUI fallback)
add_executable(dashboard src/dashboard/main.cpp)
target_link_libraries(dashboard PRIVATE evs_core)

# 5. i2cscan (QNX/POSIX I2C probe for 0x40 & 0x48)
add_executable(i2cscan src/tools/i2cscan.cpp)

# Unit tests (native)
if(HAL_MOCK)
    enable_testing()
    add_executable(test_detect tests/test_detect.cpp)
    target_link_libraries(test_detect PRIVATE evs_core)
    add_test(NAME test_detect COMMAND test_detect)

    add_executable(test_fsm tests/test_fsm.cpp)
    target_link_libraries(test_fsm PRIVATE evs_core)
    add_test(NAME test_fsm COMMAND test_fsm)

    add_executable(test_noalloc tests/test_noalloc.cpp)
    target_link_libraries(test_noalloc PRIVATE evs_core)
    add_test(NAME test_noalloc COMMAND test_noalloc)
endif()
