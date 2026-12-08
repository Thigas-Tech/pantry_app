# Pesquisa — Flutter E2E no emulador Android via Nix (NixOS 26.05)

Fonte: agente emulator-researcher.

## Frameworks
- Patrol (recomendado; herda integration_test, finders nativos) — https://patrol.leancode.co/ | pub: patrol | CI exemplo: https://github.com/leancodepl/patrol/blob/master/.github/workflows/test-android-emulator.yaml
- integration_test oficial (flutter_driver DEPRECATED desde mar/2026) — https://docs.flutter.dev/testing/integration-tests
- Maestro (YAML caixa-preta) — https://maestro.dev/
- Screenshots: integration_test_driver_extended (integrationDriver onScreenshot)

## Emulador headless via Nix
- nixpkgs androidenv docs — https://github.com/NixOS/nixpkgs/blob/master/doc/languages-frameworks/android.section.md
- system-images no nixpkgs: androidenv.androidPkgs.all.system-images.v34.google_apis.x86_64
- Nix no GH Actions: https://nix.dev/guides/recipes/continuous-integration-github-actions.html ; cache: cache-nix-action
- KVM em runners: GH habilitou virtualizacao acelerada (2024) em runners maiores; senao usar swiftshader_indirect
- android-emulator-runner (alternativa) — https://github.com/ReactiveCircus/android-emulator-runner

## Comandos prontos
```bash
export ANDROID_AVD_HOME=$HOME/.android/avd   # gravavel (nix store read-only!)
avdmanager create avd -n ci_pixel -k "system-images;android-34;google_apis;x86_64" -d pixel_6 --force
emulator -avd ci_pixel -no-window -no-audio -no-boot-anim -gpu swiftshader_indirect -no-snapshot-save -port 5554 &
adb wait-for-device
adb shell 'while [ "$(getprop sys.boot_completed)" != "1" ]; do sleep 2; done'
adb shell settings put global window_animation_scale 0
adb shell settings put global transition_animation_scale 0
adb shell settings put global animator_duration_scale 0
flutter test integration_test -d emulator-5554
```

## Workarounds
- Licencas SDK no nix: android_sdk.accept_license = true (ja no flake), NAO sdkmanager --licenses
- Sem /dev/kvm: -gpu swiftshader_indirect (lento) ou runners com KVM
- Boot: aguardar sys.boot_completed, desligar animacoes, -no-boot-anim
- ANDROID_HOME no nixpkgs androidsdk: verificar layout real ($out raiz vs libexec/android-sdk)

## Best practices integration_test
- integration_test/app_test.dart com IntegrationTestWidgetsFlutterBinding.ensureInitialized()
- Recomendacao: Patrol com patrol test -d emulator-5554, screenshots como artifact (if: always())
