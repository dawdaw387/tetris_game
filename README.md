# Тетрис (Dart + Flutter)

Три уровня, пауза, тень фигуры, сохранение прогресса и рекорда.

## Как получить APK

### Вариант 1 — на своём компьютере (нужен Flutter SDK + Android Studio)
```
flutter create --platforms=android --project-name tetris_game --org com.student .
rm test/widget_test.dart      # (Windows: del test\widget_test.dart)
flutter pub get
flutter test
flutter build apk --release
```
Готовый файл: `build/app/outputs/flutter-apk/app-release.apk`

### Вариант 2 — без установки Flutter (GitHub Actions)
1. Создайте репозиторий на github.com и загрузите в него все файлы проекта.
2. Откройте вкладку **Actions** → workflow **Build APK** → дождитесь зелёной галочки.
3. Внутри запуска скачайте артефакт **tetris-apk** (внутри — app-release.apk).
