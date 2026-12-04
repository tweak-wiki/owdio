# iOS Patrol setup (one time, operator)

Android ships scaffolded. iOS needs a UI-test target, which is a
5-minute Xcode click-path (deliberately not hand-edited into the
project file — it must be generated against your signing team).

## Steps

1. `dart pub global activate patrol_cli` (once per machine).
2. Open `app/ios/Runner.xcworkspace` in Xcode.
3. File → New → Target → **UI Testing Bundle**, name `RunnerUITests`,
   bundle id `wiki.tweak.owdio.RunnerUITests`, targeting iOS 17+.
4. Delete the template's generated `.m`/`.swift` file; add
   `app/patrol/ios/RunnerUITests.m` to the new target (Add Files,
   RunnerUITests membership only).
5. Copy `app/patrol/ios/TestPlan.xctestplan` to `app/ios/`, replacing
   `REPLACE-WITH-RUNNERUITESTS-TARGET-ID` with the new target's id
   (select the target → Identity inspector shows it in the project
   file; or copy it from `project.pbxproj`'s `RunnerUITests` section).
6. Scheme Runner → Edit Scheme → Test → + → add the test plan.
7. In `app/ios/Podfile`, inside `target 'Runner' do`, add:

   ```ruby
   target 'RunnerUITests' do
     inherit! :complete
   end
   ```

8. `cd app/ios && pod install`.
9. Connect an iPhone (Developer Mode on) and run:
   `patrol test --target patrol_test/mic_permission_test.dart`.

Commit the resulting project, Podfile, and test-plan changes (never
commit `ios/Pods/`).
