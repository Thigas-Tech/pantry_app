{
  description = "Pantry App — Flutter offline-first pantry manager (Android-only). NixOS 26.05 dev shell with Flutter, Android SDK (emulator + system images + NDK), and CI/CD via GitHub Actions.";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

  outputs =
    { self, nixpkgs }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems =
        f:
        nixpkgs.lib.genAttrs systems (
          system:
          f (import nixpkgs {
            inherit system;
            config = {
              # This flake exists solely to build/dev the Pantry App, which
              # needs the (unfree) Android SDK and its downloaded components.
              # The SDK license itself is accepted explicitly below.
              allowUnfree = true;
              android_sdk.accept_license = true;
            };
          })
        );
      # Light Android SDK for CI runners (small disk): no emulator and no
      # system images, just what Gradle needs to build the APK.
      mkAndroidsdkCi =
        pkgs:
        (pkgs.androidenv.composeAndroidPackages {
          platformVersions = [ "36" ];
          buildToolsVersions = [
            "35.0.0"
            "37.0.0"
          ];
          includeEmulator = false;
          includeSystemImages = false;
          includeNDK = true;
          ndkVersions = [
            "29.0.14206865"
            # pinned by the jni plugin (pulled in by package:image)
            "28.2.13676358"
          ];
          includeCmake = true;
          cmakeVersions = [ "3.22.1" ];
        }).androidsdk;
      # Android SDK for the weekly emulator e2e: emulator plus a single
      # x86_64 google_apis image to keep the runner disk small.
      mkAndroidsdkEmu =
        pkgs:
        (pkgs.androidenv.composeAndroidPackages {
          platformVersions = [ "33" ];
          buildToolsVersions = [
            "35.0.0"
            "37.0.0"
          ];
          includeEmulator = true;
          includeSystemImages = true;
          systemImageTypes = [ "google_apis" ];
          abiVersions = [ "x86_64" ];
          includeNDK = true;
          ndkVersions = [
            "29.0.14206865"
            # pinned by the jni plugin (pulled in by package:image)
            "28.2.13676358"
          ];
          includeCmake = true;
          cmakeVersions = [ "3.22.1" ];
        }).androidsdk;
      mkDevShell =
        pkgs: androidsdk:
        pkgs.mkShell {
          packages = with pkgs; [
            # Flutter ships its own bundled Dart SDK (bin/dart included).
            flutter
            # JDK 17+ is required by the Android Gradle Plugin.
            jdk21
            # Composed Android SDK passed in by the caller.
            androidsdk
            # adb / fastboot / avdmanager helpers outside the SDK tree.
            android-tools
            git
            curl
            unzip
            zip
            xz
            which
            pkg-config
            # protoc compiler used by tool/gen_protos.sh to regenerate the
            # protobuf Dart classes from protos/*.proto.
            protobuf
          ];

          env = {
            # nixpkgs layout: bin/ has the tools, libexec/android-sdk is the
            # actual SDK root (platforms, build-tools, ndk, system-images).
            # The shellHook points these at writable overlays under
            # $HOME/.cache/pantry-app (license hashes / gradle writes).
            ANDROID_HOME = "${androidsdk}/libexec/android-sdk";
            ANDROID_SDK_ROOT = "${androidsdk}/libexec/android-sdk";
            JAVA_HOME = "${pkgs.jdk21}";
            FLUTTER_ROOT = "${pkgs.flutter}";
          };

          shellHook = ''
            flutter config --enable-android >/dev/null 2>&1 || true
            # Gradle's includeBuild needs a writable copy of the Flutter SDK's
            # gradle included build (the /nix/store original is read-only).
            # Everything else stays a symlink to save space.
            sdkCache="$HOME/.cache/pantry-app/flutter-sdk"
            if [ ! -f "$sdkCache/.complete" ]; then
              mkdir -p "$sdkCache/packages/flutter_tools"
              for item in "${pkgs.flutter}"/*; do
                ln -sfn "$item" "$sdkCache/$(basename "$item")"
              done
              rm -f "$sdkCache/packages"
              for item in "${pkgs.flutter}/packages"/*; do
                ln -sfn "$item" "$sdkCache/packages/$(basename "$item")"
              done
              for item in "${pkgs.flutter}/packages/flutter_tools"/*; do
                ln -sfn "$item" "$sdkCache/packages/flutter_tools/$(basename "$item")"
              done
              rm -f "$sdkCache/packages/flutter_tools/gradle"
              cp -rL "${pkgs.flutter}/packages/flutter_tools/gradle" \
                "$sdkCache/packages/flutter_tools/gradle"
              # Gradle also configures the SDK's integration_test plugin.
              rm -f "$sdkCache/packages/integration_test"
              cp -rL "${pkgs.flutter}/packages/integration_test" \
                "$sdkCache/packages/integration_test"
              chmod -R u+w "$sdkCache/packages/flutter_tools/gradle" \
                "$sdkCache/packages/integration_test"
              touch "$sdkCache/.complete"
            fi
            export PANTRY_FLUTTER_SDK="$sdkCache"
            # The nixpkgs flutter wrapper respects a preset FLUTTER_ROOT, so
            # point it at the writable SDK overlay (Gradle must write into
            # packages/flutter_tools/gradle and packages/integration_test,
            # which are read-only in the /nix/store original).
            export FLUTTER_ROOT="$sdkCache"

            # Same for the Android SDK: AGP checks license acceptance by
            # reading $ANDROID_HOME/licenses, which is read-only in the store.
            # Build a writable overlay with pre-accepted license hashes.
            androidCache="$HOME/.cache/pantry-app/android-sdk"
            if [ ! -f "$androidCache/.complete" ]; then
              mkdir -p "$androidCache/licenses"
              for item in "$ANDROID_SDK_ROOT"/*; do
                ln -sfn "$item" "$androidCache/$(basename "$item")"
              done
              # sdkmanager resolves the SDK root from its own real path, so
              # cmdline-tools must be a real copy, not a symlink. Component
              # dirs (build-tools, platforms, system-images) must be real
              # directories with per-version symlinks so sdkmanager can
              # install additional versions into them.
              rm -f "$androidCache/cmdline-tools"
              cp -rL "$ANDROID_SDK_ROOT/cmdline-tools" "$androidCache/cmdline-tools"
              chmod -R u+w "$androidCache/cmdline-tools"
              for comp in build-tools platforms system-images cmake ndk; do
                rm -f "$androidCache/$comp"
                mkdir -p "$androidCache/$comp"
                for item in "$ANDROID_SDK_ROOT/$comp"/*; do
                  ln -sfn "$item" "$androidCache/$comp/$(basename "$item")"
                done
              done
              rm -f "$androidCache/licenses"
              mkdir -p "$androidCache/licenses"
              printf '24333f8a63b6825ea9c5514f83c2829b004d1fee\nd56f5187479451eabf01fb78af6dfcb131a6481e\n8933bad161af4178b1185d1a37fbf41ea5269c55' \
                > "$androidCache/licenses/android-sdk-license"
              printf 'd56f5187479451eabf01fb78af6dfcb131a6481e' \
                > "$androidCache/licenses/android-sdk-preview-license"
              touch "$androidCache/.complete"
            fi
            export ANDROID_HOME="$androidCache"
            export ANDROID_SDK_ROOT="$androidCache"
            # The flutter tool locates the Android SDK via `which sdkmanager`,
            # so the overlay's cmdline-tools must come first on PATH for
            # local.properties sdk.dir to point at the writable overlay.
            for ct in "$androidCache"/cmdline-tools/*/bin; do
              export PATH="$ct:$PATH"
            done
            # flutter config takes precedence over env vars when locating the
            # Android SDK; pin it to the writable overlay.
            flutter config --android-sdk "$androidCache" >/dev/null 2>&1 || true
            # Some pub plugins pin build-tools 35.0.0 while the Nix SDK only
            # ships 37.0.0; install the pinned one into the writable overlay.
            if [ ! -d "$androidCache/build-tools/35.0.0" ] || [ ! -d "$androidCache/cmake/3.22.1" ]; then
              yes | "$androidCache"/cmdline-tools/*/bin/sdkmanager \
                --sdk_root="$androidCache" \
                "build-tools;35.0.0" "cmake;3.22.1" >/dev/null 2>&1 || true
            fi
            echo "Pantry App dev shell (NixOS 26.05)"
            echo "  flutter:  $(flutter --version | head -1)"
            echo "  dart:     $(dart --version 2>&1)"
            echo "  java:     $(java -version 2>&1 | head -1)"
            echo "  adb:      $(adb version 2>/dev/null | head -1)"
            echo "  emulator: $(emulator -version 2>/dev/null | head -1 || echo 'emulator present in '"$ANDROID_HOME"'/emulator')"
            echo "  AVD images:"
            ls "$ANDROID_SDK_ROOT/system-images" 2>/dev/null | sed 's/^/    /'
            echo "Use 'flutter pub get' then 'flutter run' / 'flutter test'."
          '';
        };
    in
    {
      devShells = forAllSystems (pkgs: {
        # Full SDK (emulator + all needed system images) for local dev.
        default = mkDevShell pkgs pkgs.androidsdk;
        # Light SDK for CI build/test jobs (no emulator, no system images).
        ci = mkDevShell pkgs (mkAndroidsdkCi pkgs);
        # SDK for the weekly emulator e2e job (one x86_64 image only).
        e2e = mkDevShell pkgs (mkAndroidsdkEmu pkgs);
      });

      # Exposed as packages so CI can substitute them directly and cache them:
      #   nix build .#flutter
      #   nix build .#androidSdk
      packages = forAllSystems (pkgs: {
        flutter = pkgs.flutter;
        androidSdk = pkgs.androidsdk;
        jdk = pkgs.jdk21;
      });
    };
}
