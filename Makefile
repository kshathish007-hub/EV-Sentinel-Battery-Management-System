CXX      ?= g++
CXXFLAGS := -std=c++17 -O2 -Wall -Wextra -Wpedantic -Iinclude -Ithird_party
LDFLAGS  := -pthread

BUILD_DIR := build

CORE_SRCS := \
	src/common/logger.cpp \
	src/common/ipc_posix.cpp \
	src/hal/hal_mock.cpp \
	src/hal/hal_sim.cpp \
	src/hal/hal_qnx.cpp \
	src/hal/hal_factory.cpp \
	src/supervisor/detect.cpp \
	src/supervisor/fsm.cpp

CORE_OBJS := $(patsubst src/%.cpp,$(BUILD_DIR)/obj/%.o,$(CORE_SRCS))

BINS := \
	$(BUILD_DIR)/ev_sentinel \
	$(BUILD_DIR)/main_bms \
	$(BUILD_DIR)/faultctl \
	$(BUILD_DIR)/dashboard \
	$(BUILD_DIR)/i2cscan \
	$(BUILD_DIR)/test_detect \
	$(BUILD_DIR)/test_fsm \
	$(BUILD_DIR)/test_noalloc

.PHONY: all test demo-mock clean qnx

all: $(BINS)

$(BUILD_DIR)/obj/%.o: src/%.cpp
	@mkdir -p $(dir $@)
	$(CXX) $(CXXFLAGS) -c $< -o $@

$(BUILD_DIR)/ev_sentinel: src/supervisor/main.cpp $(CORE_OBJS)
	@mkdir -p $(BUILD_DIR)
	$(CXX) $(CXXFLAGS) $< $(CORE_OBJS) -o $@ $(LDFLAGS)

$(BUILD_DIR)/main_bms: src/main_bms/main.cpp $(CORE_OBJS)
	@mkdir -p $(BUILD_DIR)
	$(CXX) $(CXXFLAGS) $< $(CORE_OBJS) -o $@ $(LDFLAGS)

$(BUILD_DIR)/faultctl: src/faultctl/main.cpp $(CORE_OBJS)
	@mkdir -p $(BUILD_DIR)
	$(CXX) $(CXXFLAGS) $< $(CORE_OBJS) -o $@ $(LDFLAGS)

$(BUILD_DIR)/dashboard: src/dashboard/main.cpp $(CORE_OBJS)
	@mkdir -p $(BUILD_DIR)
	$(CXX) $(CXXFLAGS) $< $(CORE_OBJS) -o $@ $(LDFLAGS)

$(BUILD_DIR)/i2cscan: src/tools/i2cscan.cpp
	@mkdir -p $(BUILD_DIR)
	$(CXX) $(CXXFLAGS) $< -o $@

$(BUILD_DIR)/test_detect: tests/test_detect.cpp $(CORE_OBJS)
	@mkdir -p $(BUILD_DIR)
	$(CXX) $(CXXFLAGS) $< $(CORE_OBJS) -o $@ $(LDFLAGS)

$(BUILD_DIR)/test_fsm: tests/test_fsm.cpp $(CORE_OBJS)
	@mkdir -p $(BUILD_DIR)
	$(CXX) $(CXXFLAGS) $< $(CORE_OBJS) -o $@ $(LDFLAGS)

$(BUILD_DIR)/test_noalloc: tests/test_noalloc.cpp $(CORE_OBJS)
	@mkdir -p $(BUILD_DIR)
	$(CXX) $(CXXFLAGS) $< $(CORE_OBJS) -o $@ $(LDFLAGS)

test: $(BUILD_DIR)/test_detect $(BUILD_DIR)/test_fsm $(BUILD_DIR)/test_noalloc
	./$(BUILD_DIR)/test_detect
	./$(BUILD_DIR)/test_fsm
	./$(BUILD_DIR)/test_noalloc

demo-mock: all
	@bash scripts/demo_mock.sh

qnx:
	@mkdir -p build-qnx
	cmake -B build-qnx -DCMAKE_TOOLCHAIN_FILE=cmake/qnx.toolchain.cmake
	cmake --build build-qnx -j4

clean:
	rm -rf $(BUILD_DIR) build-qnx /tmp/ev_sentinel*.sock /tmp/evs_cli_*.sock /tmp/evsentinel.csv
