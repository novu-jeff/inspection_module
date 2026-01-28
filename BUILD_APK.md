# Building APK - Inspection Module

## Build Command

Run the following command in the project root directory:

```bash
cd "/Users/mac/Documents/Novulutions/Products/Mobile App/novusurge_inspection"
flutter build apk --release
```

## APK Location

After building, the APK will be located at:

**Relative path from project root:**
```
build/app/outputs/flutter-apk/inspection_module-<version>-release.apk
```

**Full absolute path:**
```
/Users/mac/Documents/Novulutions/Products/Mobile App/novusurge_inspection/build/app/outputs/flutter-apk/inspection_module-<version>-release.apk
```

For example, if your version is 1.0.0:
```
build/app/outputs/flutter-apk/inspection_module-1.0.0-release.apk
```

## Steps to Build

1. Open terminal
2. Navigate to project directory:
   ```bash
   cd "/Users/mac/Documents/Novulutions/Products/Mobile App/novusurge_inspection"
   ```
3. Run build command:
   ```bash
   flutter build apk --release
   ```
4. Wait for build to complete (this may take a few minutes)
5. Navigate to the output folder:
   ```bash
   cd build/app/outputs/flutter-apk/
   ```
6. Find the APK file named: `inspection_module-<version>-release.apk`

## Quick Access

You can also open the folder directly:
```bash
open build/app/outputs/flutter-apk/
```

Or use Finder:
1. Navigate to: `/Users/mac/Documents/Novulutions/Products/Mobile App/novusurge_inspection/build/app/outputs/flutter-apk/`
2. Look for the file starting with `inspection_module-`

## Notes

- The APK will be signed with debug keys (for testing)
- For production, you'll need to configure proper signing in `android/app/build.gradle.kts`
- The APK name format: `inspection_module-<version>-<buildType>.apk`
- Build time depends on your machine, typically 2-5 minutes
