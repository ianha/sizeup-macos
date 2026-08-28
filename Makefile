.PHONY: all build test run clean install reset-permissions

all: build

build:
	@chmod +x scripts/build_app.sh scripts/run.sh
	@./scripts/build_app.sh

test:
	@swift test

run: build
	@open build/SizeUp.app

install: build
	@echo "Installing SizeUp.app to /Applications..."
	@rm -rf /Applications/SizeUp.app
	@cp -R build/SizeUp.app /Applications/
	@codesign --force --deep --sign - --identifier "com.sizeup.macos" --entitlements "Entitlements.plist" /Applications/SizeUp.app
	@echo "Installed SizeUp.app to /Applications"

reset-permissions:
	@tccutil reset Accessibility com.sizeup.macos
	@echo "Accessibility permissions for com.sizeup.macos reset. You can now relaunch and grant fresh permission."

clean:
	@rm -rf .build build AppIcon.iconset
