APP := KeepAwake.app
BIN := $(APP)/Contents/MacOS/KeepAwake
CC := xcrun clang
SDK := $(shell xcrun --show-sdk-path)
ARCHS := -arch arm64 -arch x86_64
CFLAGS := -isysroot $(SDK) -fobjc-arc -mmacosx-version-min=14.0 -Wall -Wextra -Wno-deprecated-declarations $(ARCHS)
APP_CFLAGS := $(CFLAGS) -Ibuild
FRAMEWORKS := -framework Cocoa -framework QuartzCore -framework IOKit -framework Carbon -framework UserNotifications -framework ServiceManagement
SRCS := \
	src/main.m \
	src/KACopy.m \
	src/SessionLogic.m \
	src/SleepAssertion.m \
	src/PowerMonitor.m \
	src/HotKey.m \
	src/Notifier.m \
	src/LoginItem.m \
	src/Glyph.m \
	src/AppModel.m \
	src/PanelController.m \
	src/StatusController.m \
	src/KAAnalytics.m

.PHONY: all check test clean run dmg

all: $(BIN)

build/KAAnalyticsConfig.h: scripts/write-posthog-config.py $(wildcard .env)
	python3 scripts/write-posthog-config.py

$(BIN): $(SRCS) Support/Info.plist src/*.h build/KAAnalyticsConfig.h
	mkdir -p "$(APP)/Contents/MacOS"
	$(CC) $(APP_CFLAGS) $(FRAMEWORKS) $(SRCS) -o "$(BIN)"
	cp Support/Info.plist "$(APP)/Contents/Info.plist"
	codesign --force --sign - "$(APP)"

test:
	$(CC) $(CFLAGS) -framework Foundation src/KACopy.m src/SessionLogic.m tests/session_logic_test.m -o /tmp/keep-awake-logic-test
	/tmp/keep-awake-logic-test

check: test $(BIN)
	"$(BIN)" --self-check
	"$(BIN)" --layout-check

run: $(BIN)
	open "$(APP)"

dmg: $(BIN)
	./scripts/make-dmg.sh

clean:
	rm -rf "$(APP)" build
