APP := build/Jarvis.app
ID := com.fariraimasocha.jarvis

# Opening the app while the old copy is still closing fails.
QUIT := pkill -x Jarvis && while pgrep -qx Jarvis; do sleep 0.2; done && sleep 1 || true

.PHONY: app run test install
app:
	swift build -c release --arch arm64
	rm -rf $(APP)
	mkdir -p $(APP)/Contents/MacOS $(APP)/Contents/Frameworks $(APP)/Contents/Resources
	cp .build/arm64-apple-macosx/release/Jarvis $(APP)/Contents/MacOS/
	cp -R .build/arm64-apple-macosx/release/whisper.framework $(APP)/Contents/Frameworks/
	cp Resources/Info.plist $(APP)/Contents/
	cp -R Resources/Fonts Resources/AppIcon.icns $(APP)/Contents/Resources/
	install_name_tool -add_rpath @executable_path/../Frameworks $(APP)/Contents/MacOS/Jarvis
	codesign --force --sign - $(APP)/Contents/Frameworks/whisper.framework
	# Personal build without a certificate: matching on the identifier alone lets macOS keep the
	# Accessibility permission across rebuilds. Sign with a Developer ID before sharing the app.
	codesign --force --sign - --identifier $(ID) -r='designated => identifier "$(ID)"' $(APP)

run: app
	$(QUIT)
	open $(APP)

install: app
	$(QUIT)
	rm -rf /Applications/Jarvis.app
	cp -R $(APP) /Applications/
	open /Applications/Jarvis.app

test:
	swift test
