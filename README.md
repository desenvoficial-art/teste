# Precificação (Flutter)

WebView de `https://minhaloja.americanas.io` em Flutter, com:

- Modo desktop (User-Agent desktop + viewport `width=1280`) e zoom (pinch).
- FAB de scanner de código de barras (EAN/UPC/Code128...) via `mobile_scanner`.
- Ao escanear, preenche `[data-testid="single-tag-input-ean"]` e clica em
  `[data-testid="single-tag-button-search"]` (sem abrir o teclado).
- Login SSO (Americanas + Microsoft) dentro do app; links externos abrem no navegador.
- Pull-to-refresh, downloads (http e blob via bridge JS) e upload de arquivos.
- Status bar com a cor da toolbar, FAB branco com ícone vermelho.

## Requisitos

- Flutter >= 3.41 (Dart >= 3.11)
- JDK 17+
- Android SDK (compileSdk definido pelo Flutter)

## Build (arm64-v8a, release assinado)

```bash
flutter pub get
flutter build apk --release --target-platform android-arm64
```

APK gerado em:

```
build/app/outputs/flutter-apk/app-release.apk
```

## Assinatura

- Keystore: `android/app/release-keystore.jks`
- Configuração: `android/key.properties`
  - alias: `precificacao`
  - senha (store e key): `Pr3c1f1c4cao!2026`

> Guarde o keystore e a senha: são necessários para futuras atualizações.

## Observações

- Downloads são salvos em `Android/data/io.precificacao/files/Downloads`.
- O `applicationId` é `io.precificacao`; desinstale o app antigo antes de instalar
  caso a assinatura seja diferente.
- O Gradle wrapper aponta para Gradle 9.5.0 (AGP 9.3.1 / Kotlin 2.4.20, conforme
  o template do Flutter 3.50). Se seu Flutter for outra versão, rode
  `flutter create --platforms=android .` antes do build para ajustar os templates.
