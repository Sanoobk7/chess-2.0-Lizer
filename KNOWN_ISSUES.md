# Known issues and limits

- **Not tested on a physical phone.** Frame rate, touch feel, vibration, sound balance and notch layout need a real device.
- **Balance between strong players is unknown.** Simulations used shallow searches. See `Design/Balance_Analysis.md`.
- **Signed with a debug key.** Fine for installing directly. A store release needs your own key, and changing keys means uninstalling first.
- **Some emulators show a blank screen.** With the legacy SwiftShader GL driver, Godot's own 2D shader fails to link (`GL_MAX_FRAGMENT_UNIFORM_VECTORS (261)`), so nothing is drawn. The same APK works with the ANGLE driver (`-gpu swangle_indirect`).
- **Squares are 42dp on 360dp-wide phones**, under Android's 48dp advice, because eight columns must fit the width. Dragging helps.
- **Across-table seating:** the toolbar and most dialogs face Sol. Luna's plate, messages, pieces, promotion picker and pass screen face Luna.
- **Move letters are international** (K Q R B N) in both languages.
- **No clock.** Not requested; a natural next feature.
