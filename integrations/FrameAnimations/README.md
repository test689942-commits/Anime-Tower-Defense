# Lobby frame animations

The source `FrameAnimations.client.lua` is a LocalScript intended for `StarterGui.Frames`. Existing Studio scripts are not changed by this repository.

Only UIGradients beneath a UIStroke or an object named `Glow` rotate. Other gradients and buttons are untouched. Descendants added later are detected and hidden UI is skipped. Change `DEGREES_PER_SECOND` to adjust speed. Other scripts animating the same gradients could conflict. Test in Studio using your actual UI.
