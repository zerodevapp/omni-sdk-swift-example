APP = GasSponsorshipDemo.app
IOS_APP = .build/xcode/Build/Products/Debug-iphonesimulator/GasSponsorshipDemo.app
SIMULATOR ?= iPhone 17 Pro
BUNDLE_ID = com.zerodev.gas-sponsorship-demo

# Load .env if it exists
ifneq (,$(wildcard .env))
include .env
export
endif

.PHONY: build run run-ios clean

build:
	swift build

# Build and launch as a standalone macOS .app
run: build
	@mkdir -p $(APP)/Contents/MacOS $(APP)/Contents/Frameworks
	@cp .build/debug/GasSponsorshipDemo $(APP)/Contents/MacOS/
	@cp -R .build/debug/PrivySDK.framework $(APP)/Contents/Frameworks/ 2>/dev/null; true
	@install_name_tool -add_rpath @executable_path/../Frameworks $(APP)/Contents/MacOS/GasSponsorshipDemo 2>/dev/null; true
	@plutil -create xml1 $(APP)/Contents/Info.plist 2>/dev/null; true
	@plutil -insert CFBundleExecutable -string GasSponsorshipDemo $(APP)/Contents/Info.plist 2>/dev/null; true
	@plutil -insert CFBundleIdentifier -string $(BUNDLE_ID) $(APP)/Contents/Info.plist 2>/dev/null; true
	@plutil -insert CFBundleName -string "Gasless Wallet" $(APP)/Contents/Info.plist 2>/dev/null; true
	@plutil -insert CFBundlePackageType -string APPL $(APP)/Contents/Info.plist 2>/dev/null; true
	@codesign --force --deep --sign - $(APP) 2>/dev/null
	@open $(APP)

# Build, bundle, install, and launch on iOS Simulator
run-ios:
	xcodebuild build \
		-scheme GasSponsorshipDemo \
		-destination 'platform=iOS Simulator,name=$(SIMULATOR)' \
		-derivedDataPath .build/xcode \
		-skipPackagePluginValidation
	@mkdir -p $(IOS_APP)/Frameworks
	@cp .build/xcode/Build/Products/Debug-iphonesimulator/GasSponsorshipDemo $(IOS_APP)/ 2>/dev/null; true
	@cp -R .build/xcode/Build/Products/Debug-iphonesimulator/PrivySDK.framework $(IOS_APP)/Frameworks/ 2>/dev/null; true
	@codesign --remove-signature $(IOS_APP)/GasSponsorshipDemo 2>/dev/null; true
	@install_name_tool -add_rpath @executable_path/Frameworks $(IOS_APP)/GasSponsorshipDemo 2>/dev/null; true
	@/usr/libexec/PlistBuddy \
		-c "Add :CFBundleExecutable string GasSponsorshipDemo" \
		-c "Add :CFBundleIdentifier string $(BUNDLE_ID)" \
		-c "Add :CFBundleName string 'Gasless Wallet'" \
		-c "Add :CFBundlePackageType string APPL" \
		-c "Add :CFBundleVersion string 1.0" \
		-c "Add :MinimumOSVersion string 17.0" \
		$(IOS_APP)/Info.plist 2>/dev/null; true
	@codesign --force --deep --sign - $(IOS_APP) 2>/dev/null
	@xcrun simctl terminate booted $(BUNDLE_ID) 2>/dev/null; true
	@xcrun simctl install booted $(IOS_APP)
	@xcrun simctl launch booted $(BUNDLE_ID)

clean:
	swift package clean
	rm -r $(APP) .build/xcode 2>/dev/null; true
