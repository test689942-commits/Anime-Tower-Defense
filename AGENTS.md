# Roblox scripting style

For custom Roblox Scripts, LocalScripts, and ModuleScripts that you write or edit:

- Use only section-marker comments of the form `--// SectionName \\--`; no other comments.
- Do not leave `print()` calls in finished scripts.
- Use readable, consistently indented code (tabs preferred), descriptive names, short focused functions, and blank lines between logical blocks. Put statements on separate lines and avoid deep nesting.
- Do not apply these rules to Roblox built-ins, third-party scripts, or scripts not written for this project. In particular, leave PlayerModule and its descendants, Animate, CustomShiftLock, WindController, and vendored ProfileStore untouched. When ownership is unclear, ask before changing a script.
- Revisit these rules whenever writing, editing, or reviewing a Roblox script.

# Studio command updates

Keep exactly one Command Bar file. For each task, make it an incremental, Edit-mode-only patch containing only the scripts/modules being changed or newly added and any needed prebuilt UI changes. Validate prerequisites before modifying the place, preserve unrelated instances and their settings, and document any affected script sources that the patch replaces. Do not construct full interfaces during Play. The user explicitly permits cloning the authored inventory Unit card template during Play as needed.
