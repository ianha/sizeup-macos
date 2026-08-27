.PHONY: all build test run clean install package

all: build

build:
	@chmod +x scripts/build_app.sh
	@./scripts/build_app.sh

test:
	@swift test

run: build
	@open build/SizeUp.app

install: build
	@echo "Installing SizeUp.app to /Applications..."
	@rm -rf /Applications/SizeUp.app
	@cp -R build/SizeUp.app /Applications/
	@echo "Installed SizeUp.app to /Applications"

clean:
	@rm -rf .build build AppIcon.iconset
