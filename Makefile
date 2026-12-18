# ROAG: Dart/Flutter/Flame settlement builder served in the browser.
PYTHON ?= python3
FLUTTER_BIN ?= flutter
SETTLEMENT_PORT ?= 0
BASE_PATH ?= /roag/
.PHONY: help settlement settlement-serve settlement-build settlement-test settlement-sdk-check
help:
	@printf '%s\n' 'make settlement        Build and serve ROAG in your browser (Flutter 3.50.0)' \
	 'make settlement-serve  Serve the existing release without rebuilding' \
	 'make settlement-build  Build the browser release' \
	 'make settlement-test   Run tests'
settlement: settlement-build
settlement settlement-serve:
	@test -f apps/settlement/build/site/index.html || { echo 'Build first: make settlement-build'; exit 1; }
	$(PYTHON) -B apps/settlement/tool/serve.py --port "$(SETTLEMENT_PORT)" --base-path $(BASE_PATH) --build-dir apps/settlement/build/site
settlement-sdk-check:
	@command -v "$(FLUTTER_BIN)" >/dev/null 2>&1 || { \
	 printf '%s\n' 'Flutter was not found. Rebuilding requires Flutter 3.50.0.' \
	 'Run an existing build: make settlement-serve' \
	 'Or specify the SDK: make settlement FLUTTER_BIN=/absolute/path/to/flutter/bin/flutter' >&2; exit 1; }
settlement-build: settlement-sdk-check
	cd apps/settlement && "$(FLUTTER_BIN)" pub get --enforce-lockfile
	cd apps/settlement && FLUTTER_BIN="$(FLUTTER_BIN)" bash tool/release.sh $(BASE_PATH)
settlement-test: settlement-sdk-check
	cd apps/settlement && "$(FLUTTER_BIN)" pub get --enforce-lockfile
	cd apps/settlement && "$(FLUTTER_BIN)" test
