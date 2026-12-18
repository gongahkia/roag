# ROAG: a calm Flutter/Flame town builder served in the browser.
PYTHON ?= python3
FLUTTER_BIN ?= flutter
PORT ?= 0
BASE_PATH ?= /roag/
APP := apps/roag
.PHONY: help play serve build test sprites sdk-check
help:
	@printf '%s\n' 'make play     Build and serve ROAG in your browser (Flutter 3.50.0)' \
	 'make serve    Serve the existing release without rebuilding' \
	 'make build    Build the browser release' \
	 'make test     Format check, analyze, sprite check and tests' \
	 'make sprites  Repack the sprite atlas from tool/sprites.json'
play: build serve
serve:
	@test -f $(APP)/build/site/index.html || { echo 'Build first: make build'; exit 1; }
	$(PYTHON) -B $(APP)/tool/serve.py --port "$(PORT)" --base-path $(BASE_PATH) --build-dir $(APP)/build/site
sdk-check:
	@command -v "$(FLUTTER_BIN)" >/dev/null 2>&1 || { \
	 printf '%s\n' 'Flutter was not found. Building requires Flutter 3.50.0.' \
	 'Or specify the SDK: make play FLUTTER_BIN=/absolute/path/to/flutter/bin/flutter' >&2; exit 1; }
build: sdk-check
	cd $(APP) && "$(FLUTTER_BIN)" pub get --enforce-lockfile
	cd $(APP) && FLUTTER_BIN="$(FLUTTER_BIN)" bash tool/release.sh $(BASE_PATH)
test: sdk-check
	cd $(APP) && "$(FLUTTER_BIN)" pub get --enforce-lockfile
	cd $(APP) && $(PYTHON) -B tool/sprites.py --check
	cd $(APP) && dart format --output=none --set-exit-if-changed lib test tool
	cd $(APP) && "$(FLUTTER_BIN)" analyze
	cd $(APP) && "$(FLUTTER_BIN)" test
sprites:
	cd $(APP) && $(PYTHON) -B tool/sprites.py
